#!/bin/sh
# bootstrap.sh — Bootstrap a Spiderweb Docs/ tree into a target repository.
# Usage: ./bootstrap.sh [--agent opencode|claude|both] [target-repo-path]
#        (target defaults to the current directory)
#
#   --agent opencode  (default) skills in .opencode/skills, rules in .opencode/rules,
#                     a Spiderweb section appended to AGENTS.md if it exists
#   --agent claude    skills in .claude/skills, a Spiderweb section in AGENTS.md (created if
#                     missing), and a CLAUDE.md that imports AGENTS.md
#   --agent both      as claude, plus .opencode/rules. Skills go only in .claude/skills,
#                     which OpenCode also reads, so they are not listed twice.

set -e

SCRIPT_DIR="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
AGENT=opencode
TARGET_ARG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --agent) AGENT="${2:-}"; shift 2 || { echo "--agent needs a value" >&2; exit 2; } ;;
    --agent=*) AGENT="${1#--agent=}"; shift ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    -*) echo "Unknown option: $1" >&2; exit 2 ;;
    *) TARGET_ARG="$1"; shift ;;
  esac
done
case "$AGENT" in
  opencode|claude|both) ;;
  *) echo "--agent must be opencode, claude or both (got: $AGENT)" >&2; exit 2 ;;
esac
TARGET="${TARGET_ARG:-.}"
TARGET="$(CDPATH='' cd -- "$TARGET" && pwd)"

echo "Spiderweb Bootstrap"
echo "  Spiderweb: $SCRIPT_DIR"
echo "  Target:    $TARGET"
echo "  Agent:     $AGENT"
echo ""

# ── Validate target ────────────────────────────────────────────────

if [ ! -d "$TARGET/.git" ] && [ ! -f "$TARGET/package.json" ]; then
  echo "Warning: Target directory does not appear to be a project root"
  echo "  (no .git/ or package.json found). Continuing anyway..."
  echo ""
fi

# ── Create Docs/ directory tree ─────────────────────────────────────

echo "Creating directory tree..."
mkdir -p "$TARGET/Docs/css"
mkdir -p "$TARGET/Docs/scripts"
mkdir -p "$TARGET/Docs/templates"
mkdir -p "$TARGET/Docs/epics"
mkdir -p "$TARGET/Docs/architecture"
mkdir -p "$TARGET/Docs/audits"
mkdir -p "$TARGET/Docs/references"
mkdir -p "$TARGET/Docs/playbooks"

# ── Copy CSS ────────────────────────────────────────────────────────

echo "Copying CSS..."
cp "$SCRIPT_DIR/Docs/css/design-tokens.css" "$TARGET/Docs/css/"
cp "$SCRIPT_DIR/Docs/css/docs-base.css"      "$TARGET/Docs/css/"
cp "$SCRIPT_DIR/Docs/css/docs-print.css"     "$TARGET/Docs/css/"
cp "$SCRIPT_DIR/Docs/css/docs-schema.js"     "$TARGET/Docs/css/"
cp "$SCRIPT_DIR/Docs/css/docs-links.js"      "$TARGET/Docs/css/"

# ── Copy scripts ────────────────────────────────────────────────────

echo "Copying scripts..."
cp "$SCRIPT_DIR/Docs/scripts/"*.mjs   "$TARGET/Docs/scripts/"
cp "$SCRIPT_DIR/Docs/scripts/"*.test.ts "$TARGET/Docs/scripts/"
cp "$SCRIPT_DIR/Docs/scripts/package.json" "$TARGET/Docs/scripts/"
cp "$SCRIPT_DIR/Docs/scripts/vitest.config.ts" "$TARGET/Docs/scripts/"
cp "$SCRIPT_DIR/Docs/scripts/tsconfig.json" "$TARGET/Docs/scripts/"

# ── Copy templates ──────────────────────────────────────────────────

echo "Copying templates..."
cp "$SCRIPT_DIR/Docs/templates/"*.html "$TARGET/Docs/templates/"

# ── Copy agent skills and rules ─────────────────────────────────────

echo "Copying agent skills..."
if [ "$AGENT" = "opencode" ]; then
  mkdir -p "$TARGET/.opencode/skills"
  mkdir -p "$TARGET/.opencode/rules"

  for skill_dir in "$SCRIPT_DIR/.opencode/skills/"*; do
    skill_name="$(basename "$skill_dir")"
    mkdir -p "$TARGET/.opencode/skills/$skill_name"
    cp "$skill_dir/SKILL.md" "$TARGET/.opencode/skills/$skill_name/SKILL.md"
  done

  cp "$SCRIPT_DIR/.opencode/rules/"*.md "$TARGET/.opencode/rules/"
else
  # Claude Code reads .claude/skills, and so does OpenCode. spiderweb-bootstrap stays behind:
  # it sets up other repos, and a bootstrapped repo does not depend on spiderweb.
  mkdir -p "$TARGET/.claude/skills"
  for skill_dir in "$SCRIPT_DIR/.opencode/skills/"*; do
    skill_name="$(basename "$skill_dir")"
    [ "$skill_name" = "spiderweb-bootstrap" ] && continue
    mkdir -p "$TARGET/.claude/skills/$skill_name"
    cp "$skill_dir/SKILL.md" "$TARGET/.claude/skills/$skill_name/SKILL.md"
  done
  if [ "$AGENT" = "both" ]; then
    mkdir -p "$TARGET/.opencode/rules"
    for rule in "$SCRIPT_DIR/.opencode/rules/"*.md; do
      grep -v 'spiderweb-bootstrap' "$rule" > "$TARGET/.opencode/rules/$(basename "$rule")"
    done
  fi
fi

# ── Install script dependencies ─────────────────────────────────────

echo "Installing script dependencies..."
if [ -n "${SPIDERWEB_SKIP_INSTALL:-}" ]; then
  echo "  Skipped (SPIDERWEB_SKIP_INSTALL is set)"
elif command -v npm >/dev/null 2>&1; then
  (cd "$TARGET/Docs/scripts" && npm install --silent) || echo "  Warning: npm install failed — scripts won't work until dependencies are installed"
  echo "  Installed dependencies"
fi

# ── Resolve project name ────────────────────────────────────────────

PROJECT_NAME="$(basename "$TARGET")"
if [ -f "$TARGET/package.json" ]; then
  PKG_NAME="$(node -e "try{process.stdout.write(require('$TARGET/package.json').name||'')}catch(e){}" 2>/dev/null)"
  if [ -n "$PKG_NAME" ]; then
    PROJECT_NAME="$PKG_NAME"
  fi
fi

DOCS_TITLE="${PROJECT_NAME} Documentation"

# ── Create first epic ───────────────────────────────────────────────

echo "Creating first epic..."
EPIC_DIR="$TARGET/Docs/epics/baseline"
PHASE_DIR="$EPIC_DIR/phase-0"
SPRINT_DIR="$PHASE_DIR/sprint-0-bootstrap"

mkdir -p "$SPRINT_DIR"

# Epic overview
EPIC_TITLE="Baseline"
cat > "$EPIC_DIR/epic-overview.html" << EPICHTML
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Epic Overview: $EPIC_TITLE</title>
<link rel="stylesheet" href="../../css/docs-base.css">
</head>
<body>

<article data-doc-type="epic-overview" data-epic="baseline" data-status="active">

<header>
  <h1>Epic Overview: $EPIC_TITLE</h1>
</header>

<section id="vision">
  <h2>Epic Vision</h2>
  <p>Initial documentation baseline for $PROJECT_NAME. This epic tracks the foundational documentation work: architecture overview, codebase audits, and establishing the planning cadence with the Spiderweb docs system.</p>
</section>

<section id="scope">
  <h2>Scope</h2>

  <section id="in-scope">
    <h3>In-Scope</h3>
    <table>
      <thead><tr><th>ID</th><th>Feature</th></tr></thead>
      <tbody>
        <tr><td>P0</td><td>Architecture overview document</td></tr>
        <tr><td>P1</td><td>Codebase audit (eslint, typecheck, test coverage baseline)</td></tr>
        <tr><td>P2</td><td>Populate initial sprint with project-specific tasks</td></tr>
      </tbody>
    </table>
  </section>

  <section id="out-of-scope">
    <h3>Out-of-Scope (Deferred)</h3>
    <table>
      <thead><tr><th>ID</th><th>Feature</th><th>Rationale</th></tr></thead>
      <tbody>
        <tr><td>D0</td><td>Exhaustive component audit</td><td>Deferred until Sprint 1 — baseline only needs architecture overview and surface-level audit</td></tr>
      </tbody>
    </table>
  </section>
</section>

<section id="phase-structure">
  <h2>Phase Structure</h2>
  <table>
    <thead><tr><th>Phase</th><th>Sprint</th><th>Name</th><th>Status</th><th>Depends On</th></tr></thead>
    <tbody>
      <tr>
        <td rowspan="1"><a href="phase-0/">Phase 0</a></td>
        <td><a href="phase-0/sprint-0-bootstrap/">Sprint 0</a></td>
        <td>Bootstrap &amp; Baseline</td>
        <td data-status="planned">Planned</td>
        <td>-</td>
      </tr>
    </tbody>
  </table>
</section>

<section id="acceptance">
  <h2>Acceptance Criteria</h2>
  <ul>
    <li><input type="checkbox"> Architecture doc exists in Docs/architecture/</li>
    <li><input type="checkbox"> At least one audit doc exists in Docs/audits/</li>
    <li><input type="checkbox"> Sprint 0 tasks populated with project-specific work</li>
    <li><input type="checkbox"> serve.mjs serves the full Docs/ tree</li>
    <li><input type="checkbox"> validate-docs.mjs passes with zero violations</li>
  </ul>
</section>

<nav class="breadcrumb" aria-label="Breadcrumb">
  <span aria-current="page">$EPIC_TITLE</span>
</nav>

</article>

</body>
</html>
EPICHTML

# Sprint plan
cat > "$SPRINT_DIR/sprint.html" << SPRINTHTML
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Sprint 0: Bootstrap &amp; Baseline — Phase 0 — baseline</title>
<link rel="stylesheet" href="../../../../css/docs-base.css">
</head>
<body>

<article data-doc-type="sprint-plan" data-epic="baseline" data-phase="0" data-sprint="0" data-status="planned">

<header>
  <h1>Sprint 0: Bootstrap &amp; Baseline</h1>
  <div class="meta">
    <span>Phase: 0</span>
    <span>Sprint: 0</span>
    <span>Depends on: —</span>
  </div>
</header>

<section id="objective">
  <h2>Objective</h2>
  <p>Establish the documentation baseline for $PROJECT_NAME: create architecture documentation, run initial codebase audits, and populate this sprint with project-specific tasks. This sprint is auto-created by Spiderweb bootstrap — populate it with your project's actual work.</p>
</section>

<section id="rationale">
  <h2>Rationale &amp; Context</h2>
  <p>Every project needs a starting point. This sprint captures the initial assessment of the codebase so future sprints can reference the baseline architecture and audit findings.</p>
</section>

<section id="scope">
  <h2>Scope</h2>

  <section id="in-scope">
    <h3>In-Scope</h3>
    <ul>
      <li>Create <code>Docs/architecture/system-overview.html</code> describing the project's architecture, component topology, and data flow</li>
      <li>Run <code>pnpm lint</code> to assess code quality baseline</li>
      <li>Run <code>pnpm typecheck</code> to assess type coverage</li>
      <li>Create <code>Docs/audits/baseline-quality.html</code> summarizing findings</li>
    </ul>
  </section>

  <section id="out-of-scope">
    <h3>Out-of-Scope</h3>
    <ul>
      <li>Fixing lint/type issues found during audit — those go in future sprints</li>
      <li>Writing exhaustive component-level documentation — architecture overview is sufficient</li>
    </ul>
  </section>
</section>

<section id="execution-plan">
  <h2>Execution Plan</h2>

  <h3>1. Architecture Documentation</h3>
  <ol>
    <li data-task-id="1.1">
      <input type="checkbox">
      <div>
        <strong>Task 1.1: Write system overview architecture doc</strong>
        <data data-files="Docs/architecture/system-overview.html"></data>
        <p>Create an architecture document covering: project purpose, component topology (services, databases, external APIs), data flow between components, and key design decisions. Use the structure from <code>Docs/templates/reference.html</code>.</p>
      </div>
    </li>
  </ol>

  <h3>2. Codebase Audits</h3>
  <ol>
    <li data-task-id="2.1">
      <input type="checkbox">
      <div>
        <strong>Task 2.1: Run lint audit and document findings</strong>
        <data data-files="Docs/audits/baseline-quality.html"></data>
        <p>Run the project's linter. Record the number of errors and warnings. Note any patterns (e.g., "20 no-explicit-any warnings clustered in legacy auth module").</p>
      </div>
    </li>
    <li data-task-id="2.2">
      <input type="checkbox">
      <div>
        <strong>Task 2.2: Run typecheck and document findings</strong>
        <data data-files="Docs/audits/baseline-quality.html"></data>
        <p>Run the project's typechecker. Record whether it passes. If there are errors, list the files with the most errors.</p>
      </div>
    </li>
    <li data-task-id="2.3">
      <input type="checkbox">
      <div>
        <strong>Task 2.3: Run test suite and document coverage baseline</strong>
        <data data-files="Docs/audits/baseline-quality.html"></data>
        <p>Run the project's test suite. Record pass/fail counts and coverage percentage if available.</p>
      </div>
    </li>
  </ol>

  <h3>3. Planning</h3>
  <ol>
    <li data-task-id="3.1">
      <input type="checkbox">
      <div>
        <strong>Task 3.1: Identify next epic based on audit findings</strong>
        <p>Based on the audit results, determine the highest-priority area for the next epic. Common examples: type safety cleanup, test coverage improvement, performance optimization, documentation expansion.</p>
      </div>
    </li>
  </ol>
</section>

<section id="tech-stack">
  <h2>Tech Stack</h2>
  <table>
    <thead><tr><th>Component</th><th>Technology</th></tr></thead>
    <tbody>
      <tr><td>Docs system</td><td>Spiderweb (HTML semantic docs + ESM scripts)</td></tr>
      <tr><td>Linting</td><td>ESLint</td></tr>
      <tr><td>Type checking</td><td>TypeScript</td></tr>
      <tr><td>Testing</td><td>Vitest / Jest / (project-specific)</td></tr>
    </tbody>
  </table>
</section>

<section id="verification">
  <h2>Verification &amp; Acceptance Criteria</h2>
  <ul>
    <li>
      <input type="checkbox">
      <span>Architecture doc exists and is valid</span>
      <code>node Docs/scripts/validate-docs.mjs</code>
    </li>
    <li>
      <input type="checkbox">
      <span>Audit doc exists and is valid</span>
      <code>node Docs/scripts/validate-docs.mjs</code>
    </li>
    <li>
      <input type="checkbox">
      <span>All docs pass validation with zero violations</span>
      <code>node Docs/scripts/validate-docs.mjs --verbose</code>
    </li>
  </ul>
</section>

<nav class="breadcrumb" aria-label="Breadcrumb">
  <a href="../../index.html">baseline</a>
  <span aria-hidden="true"> / </span>
  <span aria-current="page">Sprint 0: Bootstrap &amp; Baseline</span>
</nav>

</article>

</body>
</html>
SPRINTHTML

echo "  Created baseline epic with Sprint 0"

# ── Conventions page ────────────────────────────────────────────────

if [ ! -f "$TARGET/Docs/conventions.html" ]; then
  cat > "$TARGET/Docs/conventions.html" << 'CONVHTML'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Conventions</title>
<link rel="stylesheet" href="css/docs-base.css">
</head>
<body>

<article data-doc-type="conventions">

<header>
  <h1>Conventions</h1>
</header>

<section id="about">
  <h2>About this page</h2>
  <p>Low-stakes preferences about how work is done in this repo: style, tooling habits, how
  to report back. Agents record them here instead of in an agent memory system. Critical
  instructions belong in <code>AGENTS.md</code> or <code>CLAUDE.md</code> instead, kept short.</p>
</section>

<section id="preferences">
  <h2>Preferences</h2>
  <ul>
  </ul>
</section>

<nav class="breadcrumb" aria-label="Breadcrumb">
  <a href="index.html">Docs Home</a>
  <span aria-hidden="true"> / </span>
  <span aria-current="page">Conventions</span>
</nav>

</article>

</body>
</html>
CONVHTML
  echo "  Created Docs/conventions.html"
fi

# ── Generate indexes ─────────────────────────────────────────────────

echo "Generating index pages..."
(cd "$TARGET" && DOCS_TITLE="$DOCS_TITLE" node Docs/scripts/generate-index.mjs) || echo "  Warning: generate-index.mjs failed"

# ── Append to or create AGENTS.md ───────────────────────────────────

AGENTS="$TARGET/AGENTS.md"
if [ "$AGENT" = "opencode" ]; then
  if [ -f "$AGENTS" ]; then
    echo "" >> "$AGENTS"
    echo "<!-- Spiderweb section appended by bootstrap.sh -->" >> "$AGENTS"
    echo "" >> "$AGENTS"
    echo "## Spiderweb Docs System" >> "$AGENTS"
    echo "" >> "$AGENTS"
    echo "This repo uses [Spiderweb](https://github.com/dallman2/spiderweb) for HTML-based documentation. The docs tree is in \`Docs/\`. Agents can query open tasks, scaffold sprints, mark work complete, validate doc health, and detect drift between docs and code." >> "$AGENTS"
    echo "" >> "$AGENTS"
    echo "Key scripts:" >> "$AGENTS"
    echo "- \`node Docs/scripts/query-open-tasks.mjs\` — list all open tasks" >> "$AGENTS"
    echo "- \`node Docs/scripts/validate-docs.mjs\` — validate doc integrity" >> "$AGENTS"
    echo "- \`node Docs/scripts/generate-index.mjs\` — regenerate index pages" >> "$AGENTS"
    echo "- \`node Docs/scripts/check-doc-drift.mjs --repo-root .\` — check for doc-code drift" >> "$AGENTS"
    echo "- \`node Docs/scripts/serve.mjs\` — serve docs on localhost:4040" >> "$AGENTS"
    echo "" >> "$AGENTS"
    echo "See \`AGENTS.md\` in the spiderweb repo for full documentation." >> "$AGENTS"
    echo "  Appended Spiderweb section to $AGENTS"
  else
    echo "  Note: No AGENTS.md found in target — skip appending. Create one if you want agents to understand the docs system."
  fi
else
  # Self-contained: the section describes this repo's docs, not the spiderweb repo.
  if [ ! -f "$AGENTS" ]; then
    printf '# %s\n' "$PROJECT_NAME" > "$AGENTS"
    echo "  Created $AGENTS"
  fi
  if grep -q 'Spiderweb section added by bootstrap.sh' "$AGENTS"; then
    echo "  $AGENTS already has a Spiderweb section; left unchanged"
  else
    cat >> "$AGENTS" << 'AGENTSMD'

<!-- Spiderweb section added by bootstrap.sh -->

## Docs and planning

Plans, decisions and project knowledge live in `Docs/` as HTML with `data-*` attributes, which the scripts in `Docs/scripts/` query and update. The `spiderweb` skills describe each workflow.

- Open work: `node Docs/scripts/query-open-tasks.mjs`
- After changing any doc: `node Docs/scripts/generate-index.mjs`, then `node Docs/scripts/validate-docs.mjs` until it reports no violations
- Browse: `node Docs/scripts/serve.mjs` (http://localhost:4040)

### No agent memory

Don't use an agent memory system; Claude Code's auto memory is turned off in `.claude/settings.json`. Record what is worth keeping in `Docs/`:

| What | Where |
| --- | --- |
| Goals, decisions, constraints | The epic overview, or `Docs/architecture/` if they span epics |
| Risks and open questions | The epic's risk registry |
| External links and sources | `Docs/references/` |
| Lessons from finished work | Sprint retrospectives |
| Low-stakes working preferences | `Docs/conventions.html` |

Critical instructions go in this file. Keep it short.
AGENTSMD
    echo "  Added a Spiderweb section to $AGENTS"
  fi

  # Turn off Claude Code's auto memory for this repo; the docs hold what memory would.
  node -e '
    const fs = require("fs"), path = require("path"), p = process.argv[1];
    let s = {};
    try { s = JSON.parse(fs.readFileSync(p, "utf8")); }
    catch (e) { if (e.code !== "ENOENT") { console.log("  Warning: " + p + " is not valid JSON; set autoMemoryEnabled to false by hand"); process.exit(0); } }
    s.autoMemoryEnabled = false;
    fs.mkdirSync(path.dirname(p), { recursive: true });
    fs.writeFileSync(p, JSON.stringify(s, null, 2) + "\n");
    console.log("  Turned off Claude Code auto memory in " + p);
  ' "$TARGET/.claude/settings.json"

  # Claude Code reads CLAUDE.md instead of AGENTS.md when both exist, so CLAUDE.md imports it.
  CLAUDE_MD="$TARGET/CLAUDE.md"
  if [ ! -f "$CLAUDE_MD" ]; then
    printf '@AGENTS.md\n' > "$CLAUDE_MD"
    echo "  Created $CLAUDE_MD (imports AGENTS.md)"
  elif grep -qx '@AGENTS.md' "$CLAUDE_MD"; then
    echo "  $CLAUDE_MD already imports AGENTS.md"
  else
    printf '\n@AGENTS.md\n' >> "$CLAUDE_MD"
    echo "  Added an AGENTS.md import to $CLAUDE_MD"
  fi
fi

# ── Done ─────────────────────────────────────────────────────────────

echo ""
echo "Bootstrap complete."
echo ""
echo "Next steps:"
echo "  1. cd $TARGET"
echo "  2. node Docs/scripts/serve.mjs"
echo "  3. Open http://localhost:4040"
echo "  4. Browse to epics/baseline/phase-0/sprint-0-bootstrap/sprint.html"
echo "  5. Start populating tasks for your project"
echo ""
