# Spiderweb

HTML-based documentation planning system for AI agents. Semantic `data-*` attributes make docs queryable by scripts. Agents read open tasks, scaffold epics/sprints, mark work complete, validate integrity, and detect drift — all through deterministic tooling.

## Quick Start

### I want to add Spiderweb docs to my project

**Use your AI agent** (OpenCode, Claude Code, etc.) — the `spiderweb-bootstrap` skill handles everything:

> *"Bootstrap spiderweb docs into my repo"*

Your agent will clone spiderweb, run `bootstrap.sh`, and walk you through next steps. No manual commands needed.

**Or do it manually** (if you're not using an agent):

```bash
cd ~/repos
git clone https://github.com/dallman2/spiderweb.git
cd my-project
../spiderweb/bootstrap.sh .                  # OpenCode (default)
../spiderweb/bootstrap.sh --agent claude .   # Claude Code
../spiderweb/bootstrap.sh --agent both .     # both
```

Either way, bootstrap creates a complete `Docs/` tree with scripts, templates, styles, and a pre-populated first epic. Then:

```bash
node Docs/scripts/serve.mjs               # browse http://localhost:4040
node Docs/scripts/query-open-tasks.mjs    # see what's open
```

### My project already has Docs/ (already bootstrapped)

```bash
node Docs/scripts/query-open-tasks.mjs   # list all open work
node Docs/scripts/serve.mjs               # browse at http://localhost:4040
node Docs/scripts/validate-docs.mjs       # check doc health
```

### What `bootstrap.sh` actually does

| Step | What happens |
|------|-------------|
| 1 | Creates `Docs/` directory tree (css, scripts, templates, epics, architecture, audits, references, playbooks) |
| 2 | Copies CSS: design tokens, base styles, print styles, schema |
| 3 | Copies all 8 standalone ESM scripts + vitest suites |
| 4 | Copies all 8 HTML boilerplate templates |
| 5 | Copies agent skills and rules for the chosen `--agent` (see below) |
| 6 | Runs `npm install` in `Docs/scripts/` for `linkedom` dependency |
| 7 | Auto-detects project name from `package.json` (or directory name) |
| 8 | Creates first epic (`baseline`) with a pre-populated Sprint 0 (architecture, audit, planning tasks) |
| 9 | Generates index pages at root, epic, and phase levels |
| 10 | Adds a Spiderweb section to `AGENTS.md` so agents discover the docs system (and, for Claude Code, a `CLAUDE.md` that imports it) |

| `--agent` | Skills | Instructions |
|---|---|---|
| `opencode` (default) | `.opencode/skills/`, rule in `.opencode/rules/` | Spiderweb section appended to `AGENTS.md`, if it exists |
| `claude` | `.claude/skills/` | Spiderweb section in `AGENTS.md` (created if missing); `CLAUDE.md` imports it with `@AGENTS.md` |
| `both` | `.claude/skills/` only, since OpenCode reads it too; rule in `.opencode/rules/` | As `claude` |

In `claude` and `both` modes the `spiderweb-bootstrap` skill is not copied: once bootstrapped, a repo owns its `Docs/` and does not depend on spiderweb.

## Prerequisites

- **Node.js 20+** and **npm**

## Directory Layout

```
spiderweb/
  bootstrap.sh        One-command Docs/ initializer for any target repo
  AGENTS.md           Full agent instructions (read by any AI tool)
  README.md           You are here
  .opencode/
    skills/           8 OpenCode skill files
    rules/            1 OpenCode rule file
  Docs/
    css/              Design tokens + base styles + print styles + schema
    scripts/          8 standalone ESM scripts
    templates/        8 HTML boilerplate templates
```

After bootstrapping, the target repo gets:

```
my-project/
  Docs/
    css/              design-tokens.css, docs-base.css, docs-print.css, docs-schema.js
    scripts/          8 .mjs scripts + package.json
    templates/        8 HTML boilerplate files
    epics/<epic>/     Epic overviews, backlogs, risk registries, phases, sprints
    architecture/     System architecture docs
    audits/           Audit reports
    references/       External references
     playbooks/       Intent-based e2e test documents
     index.html       Auto-generated root index
  .opencode/ or .claude/   Spiderweb skills and rule (depends on --agent)
  AGENTS.md           Appended with Spiderweb docs section
  CLAUDE.md           Imports AGENTS.md (--agent claude or both)
```

## For Humans

### Browse the docs

```bash
node Docs/scripts/serve.mjs
```

Open `http://localhost:4040`. Navigation is hierarchical: epic → phase → sprint → tasks.

### Customize the look

Replace `Docs/css/design-tokens.css` to change colors, fonts, and spacing. The base styles load from it via `@import`.

```css
:root {
  --primary: #2563eb;
}
```

## For AI Agents

Agents (OpenCode, Claude Code, etc.) read `AGENTS.md` for full instructions, or load spiderweb skills (OpenCode) for targeted workflows:

| Script | What it does |
|--------|-------------|
| `query-open-tasks.mjs` | List all unchecked tasks grouped by epic/phase/sprint |
| `validate-docs.mjs` | Check schema conformance, links, breadcrumbs |
| `generate-index.mjs` | Regenerate all index.html pages |
| `mark-tasks-complete.mjs` | Flip task checkboxes via JSON manifest |
| `check-doc-drift.mjs` | Cross-reference `data-files` against filesystem |
| `populate-data-files.mjs` | Extract file paths from task prose into `data-files` attributes |
| `serve.mjs` | Static file server on localhost:4040 |
| `convert-md-to-html.mjs` | One-time markdown → HTML migration |

## Customizing for Your Repo

1. **Title**: Set `DOCS_TITLE=MyProject` env var, or create `.spiderweb.json` with `{"title": "My Project Docs"}`
2. **Colors**: Replace `Docs/css/design-tokens.css`
3. **Repo root**: The `check-doc-drift.mjs` script auto-detects via `.git/` — or pass `--repo-root` explicitly
4. **Package manager**: Scripts validate `npm`, `yarn`, `bun`, and `pnpm` commands in verification sections
