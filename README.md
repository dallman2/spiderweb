# Spiderweb

HTML-based documentation planning system for AI agents.

## What It Does

Spiderweb replaces markdown docs with semantically meaningful HTML that both humans and AI agents can work with. Agents query open tasks, scaffold new epics/sprints, mark work complete, validate doc integrity, and detect drift between docs and code — all via deterministic scripts.

## Prerequisites

- **Node.js 20+** (for the scripts)
- **npm** (for `linkedom` and `markdown-it` dependencies in `Docs/scripts/`)

## Installation

Clone spiderweb as a peer to the repo you want to add docs to:

```bash
cd ~/repos
git clone https://github.com/dallman2/spiderweb.git
cd my-project
```

## Usage

### Bootstrap Docs Into a Repo

From the target repo's root:

```bash
../spiderweb/bootstrap.sh .
```

This creates a full `Docs/` tree with CSS, scripts, templates, and a first epic with a sprint ready to populate.

### Browse Docs

```bash
node Docs/scripts/serve.mjs
```

Open `http://localhost:4040` in your browser. Navigate the hierarchy.

### Customize the Look

The design tokens are in `Docs/css/design-tokens.css`. Replace this file to change colors, fonts, and spacing. The base styles in `docs-base.css` load from it via `@import` and never need editing.

```css
/* Example: override just the primary color */
:root {
  --primary: #2563eb;
}
```

### How Agents Use It

Agents (OpenCode, Claude Code, etc.) read the `AGENTS.md` file for full instructions, or load the spiderweb skills (OpenCode only) for targeted workflows:

- **What's undone?** → runs `query-open-tasks.mjs`
- **Create new sprint** → copies template, updates attrs, runs `generate-index.mjs`
- **Mark task done** → pipes JSON manifest to `mark-tasks-complete.mjs`
- **Check validity** → runs `validate-docs.mjs`
- **Detect drift** → runs `check-doc-drift.mjs`
- **Show docs** → runs `serve.mjs`

## Directory Layout

```
spiderweb/
  AGENTS.md           Agent instructions (read by any AI tool)
  README.md           You are here
  bootstrap.sh        Creates Docs/ in any target repo
  .opencode/
    skills/           7 OpenCode skill files
    rules/            1 OpenCode rule file
  Docs/
    css/              Design tokens + base styles + schema
    scripts/          8 standalone ESM scripts
    templates/        8 HTML boilerplate templates
```

## Customizing for Your Repo

1. **Title**: Set `DOCS_TITLE=MyProject` env var, or create `.spiderweb.json` with `{"title": "My Project Docs"}`
2. **Colors**: Replace `Docs/css/design-tokens.css`
3. **Repo root**: The `check-doc-drift.mjs` script auto-detects via `.git/` — or pass `--repo-root` explicitly
4. **Package manager**: Scripts validate `npm`, `yarn`, `bun`, and `pnpm` commands in verification sections
