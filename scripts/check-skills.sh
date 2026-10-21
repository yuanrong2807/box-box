#!/usr/bin/env bash
# Verifies the vendored skills tree is internally consistent.
#
#   1. every skill in skills-lock.json has .agents/skills/<name>/SKILL.md
#   2. its frontmatter `name:` matches its directory name
#   3. its computedHash matches the content (drift detection)
#   4. .claude/skills/<name> exposes the same SKILL.md (symlink or copy)
#   5. every `Skill tool with "X"` reference resolves to an installed skill
#
# Usage: scripts/check-skills.sh
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

LOCK="skills-lock.json"
fails=0
fail() { printf '  FAIL  %s\n' "$1"; fails=$((fails + 1)); }

# sha256 of a SKILL.md with CRLF normalised to LF (see hashAlgorithm in the lock).
skill_hash() { tr -d '\r' < "$1" | sha256sum | cut -d' ' -f1; }

# Skill names from the lock file (keys of .skills), without needing jq.
skills=$(sed -n '/"skills"[[:space:]]*:/,$p' "$LOCK" \
  | grep -oE '^[[:space:]]{4}"[^"]+"[[:space:]]*:' \
  | sed -E 's/^[[:space:]]*"([^"]+)".*/\1/')

if [ -z "$skills" ]; then
  echo "FAIL: no skills parsed from $LOCK"
  exit 1
fi

echo "Checking $(echo "$skills" | wc -l | tr -d ' ') skills from $LOCK"

for name in $skills; do
  echo "- $name"
  src=".agents/skills/$name/SKILL.md"

  if [ ! -f "$src" ]; then
    fail "missing $src"
    continue
  fi

  # 2. frontmatter name matches the directory
  declared=$(sed -n '/^---[[:space:]]*$/,/^---[[:space:]]*$/p' "$src" \
    | grep -m1 -E '^name:' | sed -E 's/^name:[[:space:]]*//; s/^"(.*)"$/\1/; s/[[:space:]]*$//')
  if [ "$declared" != "$name" ]; then
    fail "$src declares name '$declared', expected '$name'"
  fi

  # 3. computedHash must match the content
  expected=$(sed -n "/\"$name\"[[:space:]]*:/,/}/p" "$LOCK" \
    | grep -m1 -oE '[0-9a-f]{64}')
  actual=$(skill_hash "$src")
  if [ -z "$expected" ]; then
    fail "$name has no computedHash in $LOCK"
  elif [ "$expected" != "$actual" ]; then
    fail "$name content drifted: lock says $expected, actual $actual"
  fi

  # 4. the .claude/skills view must expose identical content
  view=".claude/skills/$name/SKILL.md"
  if [ ! -f "$view" ]; then
    fail "missing $view (symlink .claude/skills/$name -> ../../.agents/skills/$name)"
  elif ! cmp -s "$src" "$view"; then
    fail "$view differs from $src"
  fi
done

# 5. nothing on disk escapes the lock: an unlocked skill has no recorded
# provenance and no drift detection, so it is silently unverified.
echo "Checking for unlocked skills"
for d in .agents/skills/*/; do
  name=$(basename "$d")
  if ! printf '%s\n' "$skills" | grep -qxF "$name"; then
    fail "$name is in .agents/skills but not in $LOCK"
  fi
done

# 6. no foreign-runtime descriptors. Upstream ships agents/openai.yaml next to
# each SKILL.md for OpenAI/Codex; Claude Code reads SKILL.md frontmatter only and
# never looks at them. They carry nothing SKILL.md doesn't already say
# (allow_implicit_invocation mirrors disable-model-invocation), so they are dead
# weight here. Refreshing a skill means re-copying from upstream, which drags
# them back in silently, hence this check.
echo "Checking for foreign-runtime descriptors"
strays=$(find .agents/skills -name 'openai.yaml' 2>/dev/null)
if [ -n "$strays" ]; then
  while read -r s; do fail "$s is an OpenAI/Codex descriptor; Claude Code ignores it"; done <<< "$strays"
fi

# 7. no dangling cross-skill dependencies
echo "Checking cross-skill dependencies"
# Skills name their dependencies on any line mentioning the Skill tool, and the
# phrasing varies ('with "x"', 'twice, for "x" and "y"'), so match the line and
# then take every quoted or backticked skill-shaped token on it rather than
# assuming one fixed sentence shape.
deps=$(grep -rh 'Skill tool' .agents/skills --include='*.md' 2>/dev/null \
  | grep -oE '[`"][a-z][a-z0-9-]*[`"]' | tr -d '`"' | sort -u)
for dep in $deps; do
  if [ ! -f ".agents/skills/$dep/SKILL.md" ]; then
    fail "skill '$dep' is referenced via the Skill tool but is not installed"
  else
    echo "- $dep (ok)"
  fi
done

echo
if [ "$fails" -ne 0 ]; then
  echo "$fails check(s) failed"
  exit 1
fi
echo "All skill checks passed"
