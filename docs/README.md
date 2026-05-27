# docs/

Business context for each repo in `projects/`. Every subfolder name here must
match a repo name in `projects/` exactly.

## Convention

```
docs/
├── _template/      # Template — copy when adding a new repo
│   └── CLAUDE.md
├── repo-a/
│   ├── CLAUDE.md   # Entry point — Claude reads this first
│   ├── domain-model.md
│   └── ...
└── repo-b/
    └── CLAUDE.md
```

Each repo's docs folder should contain at minimum a `CLAUDE.md`. Add other
markdown files as needed for deeper topics (domain models, architecture
decisions, runbooks).

## Why docs live here and not in the repo

Business context evolves on a different cadence than code. Keeping it in the
parent workspace repo means you can update domain knowledge without touching
the application repo's history. It also keeps the application repo focused on
code that ships.
