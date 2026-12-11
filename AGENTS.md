# Spiderweb — Agent Documentation System

## What Is Spiderweb

Spiderweb is an HTML-based planning-and-documentation system designed for use by AI agents. Instead of markdown files that agents must parse with regex and heuristics, Spiderweb uses semantic HTML with `data-*` attributes that are deterministic for scripts to query, validate, and mutate.

A repo with Spiderweb has a `Docs/` tree laid out as:

```
Docs/
  css/          design-tokens.css, docs-base.css, docs-print.css, docs-schema.js
  scripts/      8 standalone ESM scripts (Node.js, zero repo-specific dependencies)
  templates/    8 HTML boilerplate files for epic/sprint/audit/etc.
  epics/        <epic-name>/phase-<N>/sprint-<N>-<name>/sprint.html
  architecture/  System architecture docs
  audits/        Audit reports
  references/    External references
```

## Scripts

All scripts are standalone Node.js ESM in `Docs/scripts/`. Run with:

```bash
node Docs/scripts/<name>.mjs [flags]
```

| Script | Purpose |
|--------|---------|
| `query-open-tasks.mjs` | List all unchecked task checkboxes, grouped by epic → phase → sprint → task |
| `validate-docs.mjs` | Validate HTML semantic schema, link integrity, breadcrumb presence |
| `generate-index.mjs` | Regenerate all `index.html` pages (root, epic, phase levels) |
| `mark-tasks-complete.mjs` | Flip task checkboxes via JSON manifest, auto-set `data-status` on completion |
| `check-doc-drift.mjs` | Cross-reference `data-files` attributes against filesystem; validate test commands |
| `populate-data-files.mjs` | Extract file paths from task prose into `data-files` attributes |
| `serve.mjs` | File server for Docs/ on localhost:4040, with read-time navigation (see below) |
| `docs-graph.mjs` | The link graph (every doc's metadata and outbound links), built on demand; `--stats` reports unlisted and unreached docs |
| `convert-md-to-html.mjs` | One-time markdown-to-HTML migration (requires `markdown-it`) |

## data-* Attribute Taxonomy

Every HTML doc has an `<article>` root with `data-*` attributes that make it machine-queryable:

| Attribute | Purpose | Example |
|-----------|---------|---------|
| `data-doc-type` | Artifact type | `sprint-plan`, `epic-overview`, `audit`, `reference` |
| `data-epic` | Owning epic name | `local-canvas` |
| `data-phase` | Phase number | `0` |
| `data-sprint` | Sprint number | `0`, `1.1` |
| `data-status` | Completion state | `planned`, `active`, `completed`, `blocked` |
| `data-task-id` | Task identifier | `1.1`, `2.3` |
| `data-files` | Affected file paths (space-separated) | `apps/backend/src/server.ts Docs/scripts/serve.mjs` |

**Navigation is derived, not maintained.** `serve.mjs` builds the link graph live (`/_derived/docs-graph.json`) and injects `css/docs-links.js` into every page. That script shows, under the page's `<article>`: on an index, every doc or directory there that the index doesn't link; on any page, everything that links to it; on a sprint doc, its sprint-mates (same `data-epic`, `data-phase` and `data-sprint`). A directory with no `index.html` gets a generated listing. So a new doc needs no index edits to be found. Link from the new doc to what it is about (a retrospective to its sprint plan), and give satellite docs their sprint's `data-*` attributes. Nothing derived is written to disk.

**Completed means settled.** A doc with `data-status="completed"` must have every `li[data-task-id]` either checked (done) or its text struck with `<del>` (retired by a decision, ideally with a one-line reason and pointer after the `</del>`). `validate-docs.mjs` flags anything else, `mark-tasks-complete.mjs` auto-completes a sprint once all tasks are settled, and `query-open-tasks.mjs` does not list struck tasks. `playbook` docs are exempt: their checkboxes are re-run each time.

## Doc Types

| Type | File | Required Sections |
|------|------|-------------------|
| `sprint-plan` | `sprint.html` | `objective`, `execution-plan`, `verification` |
| `epic-overview` | `epic-overview.html` | `vision`, `scope`, `phase-structure` |
| `epic-backlog` | `epic-backlog.html` | `backlog` |
| `risk-registry` | `risk-registry.html` | `risks` |
| `audit` | `<name>.html` | `summary`, `recommendations` |
| `reference` | `<name>.html` | (none required) |
| `retrospective` | `retrospective.html` | (none required) |
| `residual` | `residual.html` | `objective`, `categories` |
| `phase-index` | `index.html` | `sprints` |
| `conventions` | `Docs/conventions.html` | `preferences` |
| `epic-index` | `index.html` | (auto-generated) |
| `root-index` | `index.html` | (auto-generated) |

## Workflows

### Check Open Work

```bash
node Docs/scripts/query-open-tasks.mjs
```

Outputs JSON grouped by epic → phase → sprint. Each entry has `task_id`, `label`, `files`, `doc_path`.

### Create a New Sprint

1. Copy `Docs/templates/sprint-plan.html` to `Docs/epics/<epic>/<phase>/<sprint-dir>/sprint.html`
2. Update `data-epic`, `data-phase`, `data-sprint`, `data-status`, title, breadcrumb, CSS path (count `../` depth)
3. Add `<li data-task-id="X.Y">` task items with checkboxes, `<data data-files="...">`, and description
4. Run: `node Docs/scripts/populate-data-files.mjs`
5. Run: `node Docs/scripts/generate-index.mjs`
6. Run: `node Docs/scripts/validate-docs.mjs`

### Mark Tasks Complete

Build a JSON manifest:

```json
{"tasks":[{"doc":"epics/<epic>/<phase>/<sprint-dir>/sprint.html","task_id":"1.1"}]}
```

Pipe to the script:

```bash
echo '<manifest>' | node Docs/scripts/mark-tasks-complete.mjs
```

Then: `generate-index.mjs` → `validate-docs.mjs`

### Validate After Any Change

```bash
node Docs/scripts/validate-docs.mjs --verbose
```

Fix all violations. Re-run until zero.

### Check for Drift

```bash
node Docs/scripts/check-doc-drift.mjs --repo-root <path>
```

Reviews `data-files` against the filesystem, validates test commands, and checks external links.

### Serve Docs for Humans

```bash
node Docs/scripts/serve.mjs
```

Browse at `http://localhost:4040`.

## No Agent Memory: Where Things Go

Spiderweb repos don't use agent memory systems such as Claude Code's auto memory; `bootstrap.sh --agent claude|both` turns it off in `.claude/settings.json`. Everything a memory would hold has a place in `Docs/`:

| What | Where |
|------|-------|
| Goals, decisions, constraints | The epic overview, or `Docs/architecture/` if they span epics |
| Risks and open questions | The epic's risk registry |
| External links and sources | `Docs/references/` |
| Lessons from finished work | Sprint retrospectives |
| Low-stakes working preferences | `Docs/conventions.html` (one per repo) |
| Critical instructions | `AGENTS.md` (which `CLAUDE.md` imports). Keep it short |

## Hierarchy Conventions

- **Epics** are named, not versioned: a kebab-case name such as `local-canvas`. No version prefixes (`v1.0-…`); `validate-docs.mjs` rejects them
- **Phases** are numbered: `phase-0`, `phase-1`, etc.
- **Sprints** are numbered with a descriptive name: `sprint-0-repo-setup`, `sprint-1-auth-integration`
- **Tasks** are numbered `section.task` within each sprint (e.g., tasks under `<h3>2. Group Name</h3>` get IDs `2.1`, `2.2`)
- **CSS path depth**: count directory levels from the HTML file to `Docs/`. Each level = `../`. A sprint at `Docs/epics/local-canvas/phase-0/sprint-0-name/sprint.html` needs `../../../../css/docs-base.css`

## Bootstrap a New Repo

1. Clone spiderweb alongside the target repo:
   ```bash
   git clone <spiderweb-url> ../spiderweb
   ```
2. Run the bootstrap script, choosing the agent the repo uses:
   ```bash
   ../spiderweb/bootstrap.sh .                  # OpenCode (default)
   ../spiderweb/bootstrap.sh --agent claude .   # Claude Code
   ../spiderweb/bootstrap.sh --agent both .     # both
   ```
3. This creates the full `Docs/` tree, copies scripts and templates, and creates a first epic.

| `--agent` | Skills | Instructions |
|---|---|---|
| `opencode` (default) | `.opencode/skills/`, rule in `.opencode/rules/` | Spiderweb section appended to `AGENTS.md`, if it exists |
| `claude` | `.claude/skills/` | Spiderweb section in `AGENTS.md` (created if missing); `CLAUDE.md` imports it with `@AGENTS.md` |
| `both` | `.claude/skills/` only, since OpenCode reads it too; rule in `.opencode/rules/` | As `claude` |

In `claude` and `both` modes the `spiderweb-bootstrap` skill is not copied: once bootstrapped, a repo owns its `Docs/` and does not depend on spiderweb.

Test the bootstrap itself with `sh tests/test-bootstrap.sh`.
4. Serve to verify: `node Docs/scripts/serve.mjs`
