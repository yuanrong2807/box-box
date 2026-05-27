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
