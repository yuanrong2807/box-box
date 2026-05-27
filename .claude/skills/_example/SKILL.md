---
name: example-skill
description: A placeholder skill showing the expected layout. Delete or replace with real skills. Use when demonstrating the skill structure to new users.
---

# Example Skill

This is a placeholder so the `.claude/skills/` directory has at least one
entry. Replace or delete when you add real skills.

A skill is a folder containing a `SKILL.md` file with YAML frontmatter at the
top. The `description` field is what Claude reads to decide whether to load
the skill, so make it specific about *when* to use the skill, not just what
it does.

## Layout

```
.claude/skills/<skill-name>/
├── SKILL.md           # required — frontmatter + instructions
├── reference.md       # optional — extra docs Claude can read on demand
└── scripts/           # optional — helper scripts the skill invokes
```

## Tips

- Keep `SKILL.md` focused. Put long reference material in separate files and
  reference them from `SKILL.md`.
- The `description` should describe trigger conditions, not just capability.
  "Use when reviewing a PR" beats "Reviews PRs."
- Test by asking Claude something the skill should trigger on and watching
  whether it loads.
