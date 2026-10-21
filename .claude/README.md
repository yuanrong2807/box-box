# .claude/

Shared Claude Code resources available across **all** per-repo workspaces.

```
.claude/
├── skills/         # Skills (folders with SKILL.md inside)
└── agents/         # Subagent definitions
```

## How they're shared

When `ws <repo>` builds a workspace, it symlinks this directory into
`workspaces/<repo>/.claude/`. Every workspace sees the same skills and
agents. Update a skill here once — every workspace picks it up.

## What belongs here vs. inside a repo

- **Here:** general-purpose skills useful across multiple repos (code review,
  test writing, conventional commits, etc.).
- **Inside a specific repo:** skills only meaningful in that repo's context
  (e.g., a skill that knows the migration pattern for a specific service).
  Put those in `projects/<repo>/.claude/skills/`.

## Adding a skill

```bash
mkdir -p .claude/skills/my-skill
cat > .claude/skills/my-skill/SKILL.md <<'EOF'
---
name: my-skill
description: When to use this skill (be specific about triggers).
---

# my-skill

Detailed instructions Claude follows when this skill is loaded.
EOF
git add .claude/skills/my-skill
git commit -m "Add my-skill"
```

Next time anyone runs `ws <repo>` (or `ws refresh` in an existing workspace),
the skill is available.

## Vendored skills (from upstream repos)

Skills copied in from someone else's repo are **not** authored here. They live in
`.agents/skills/<name>/` (the source of truth) and are mirrored into
`.claude/skills/<name>/` so `ws` picks them up. Locally the mirror is a symlink;
in git both paths carry the same content.

`skills-lock.json` records where each one came from and a `computedHash` of its
`SKILL.md`, so upstream drift is detectable. The hash is sha256 of the file with
CRLF normalised to LF, which keeps it stable across Windows and Linux checkouts
(this repo has `core.autocrlf=true`).

Verify the tree after adding or refreshing a skill:

```bash
scripts/check-skills.sh
```

It checks that every locked skill exists, that its frontmatter `name` matches its
directory, that its content still matches `computedHash`, that the
`.claude/skills/` mirror agrees, and that every skill referenced via the Skill
tool (`Skill tool with "x"`) is actually installed — a skill whose dependency is
missing is a broken skill.

To refresh a vendored skill, re-copy it from upstream and update its
`computedHash` in `skills-lock.json`, then re-run the check.
