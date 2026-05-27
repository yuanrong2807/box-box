#!/usr/bin/env bash
#
# setup-workspace.sh — assemble a per-repo workspace using symlinks.
#
# Usage: setup-workspace.sh <repo-name>
#
# Creates workspaces/<repo>/ containing:
#   src/    -> projects/<repo>      (application source)
#   docs/   -> docs/<repo>          (business context)
#   .claude/skills/  -> .claude/skills    (shared)
#   .claude/agents/  -> .claude/agents    (shared)
#   CLAUDE.md                        (composed workspace guide)
#
# Safe to re-run: tears down and rebuilds the workspace.

set -euo pipefail

REPO="${1:?Usage: setup-workspace.sh <repo-name>}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WS="$ROOT/workspaces/$REPO"

# Validate the repo and its docs both exist
if [[ ! -d "$ROOT/projects/$REPO" ]]; then
  echo "Error: no project at projects/$REPO" >&2
  exit 1
fi
if [[ ! -d "$ROOT/docs/$REPO" ]]; then
  echo "Error: no docs at docs/$REPO" >&2
  echo "Create the docs folder first: mkdir -p docs/$REPO" >&2
  exit 1
fi

# Warn (don't fail) if the submodule isn't initialized
if [[ -z "$(ls -A "$ROOT/projects/$REPO" 2>/dev/null)" ]]; then
  echo "Warning: projects/$REPO is empty. Run 'ws sync' to initialize submodules." >&2
fi

# Tear down and rebuild — symlinks only, no risk to real files
rm -rf "$WS"
mkdir -p "$WS/.claude"

# Use absolute paths so the symlinks resolve from any cwd
ln -s "$ROOT/projects/$REPO"  "$WS/src"
ln -s "$ROOT/docs/$REPO"      "$WS/docs"
ln -s "$ROOT/.claude/skills"  "$WS/.claude/skills"
ln -s "$ROOT/.claude/agents"  "$WS/.claude/agents"

# Compose a workspace-level CLAUDE.md
cat > "$WS/CLAUDE.md" <<EOF
# Workspace: $REPO

This is an assembled workspace for **$REPO**. Layout:

- \`src/\` — application source code (symlink to \`projects/$REPO\`)
- \`docs/\` — business context and domain knowledge for this application
- \`.claude/skills/\` — shared skills available across all workspaces
- \`.claude/agents/\` — shared subagents

## Before making changes

Read \`docs/CLAUDE.md\` first if it exists — it contains business rules and
domain context you need to make correct changes to this codebase.

## Git workflow

Edits to files under \`src/\` write through to the submodule at
\`projects/$REPO\`. Commit from there:

\`\`\`
cd ../../projects/$REPO
git status
git add . && git commit
\`\`\`
EOF

echo "Workspace ready: $WS"
