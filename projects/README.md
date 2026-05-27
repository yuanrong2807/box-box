# projects/

Git submodules — one per application repo. Every subfolder here must have a
matching folder in `docs/` with the same name.

## Adding a new repo

```bash
git submodule add git@github.com:org/repo-c.git projects/repo-c
mkdir -p docs/repo-c
cp docs/_template/CLAUDE.md docs/repo-c/CLAUDE.md
# Edit docs/repo-c/CLAUDE.md with business context
git add .gitmodules projects/repo-c docs/repo-c
git commit -m "Add repo-c"
```

## Updating to latest

```bash
ws sync          # pulls parent repo + updates all submodules to remote tips
```

Or for a single repo:

```bash
git submodule update --remote projects/repo-a
git add projects/repo-a
git commit -m "Bump repo-a"
```

## Working inside a repo

Don't `cd` here directly to start coding. Use `ws <repo>` instead — it sets
up an isolated workspace with the right docs and shared skills.

Edits made through the workspace (`workspaces/repo-a/src/...`) write through
to the real submodule files here. To commit them, `cd` into the submodule:

```bash
cd projects/repo-a
git status
git add . && git commit
git push
```

Then bump the submodule pointer in the parent workspace repo:

```bash
cd ../..
git add projects/repo-a
git commit -m "Bump repo-a to <sha>"
```
