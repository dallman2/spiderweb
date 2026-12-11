#!/bin/sh
# Bootstrap into scratch repos in each --agent mode and check what lands where.
# Run from anywhere: sh tests/test-bootstrap.sh
set -eu
ROOT="$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export SPIDERWEB_SKIP_INSTALL=1
FAILS=0

fail() { echo "FAIL [$MODE] $1"; FAILS=$((FAILS + 1)); }
has() { [ -e "$P/$1" ] || fail "missing $1"; }
lacks() { [ ! -e "$P/$1" ] || fail "unexpected $1"; }
contains() { grep -q -- "$2" "$P/$1" || fail "$1 lacks: $2"; }
count() { n="$(grep -c -x -- "$2" "$P/$1" || true)"; [ "$n" = "$3" ] || fail "$1 has '$2' $n times, expected $3"; }

run() { # run <mode> [setup-command]
  MODE="$1"
  P="$WORK/$MODE"
  mkdir -p "$P"
  (cd "$P" && git init -q && printf '# proj\n' > AGENTS.md && ${2:-true})
  sh "$ROOT/bootstrap.sh" --agent "$MODE" "$P" > "$WORK/$MODE.log" 2>&1 || fail "bootstrap exited non-zero"
}

# opencode (the default) keeps its original layout.
run opencode
has .opencode/skills/spiderweb/SKILL.md
has .opencode/skills/spiderweb-bootstrap/SKILL.md
has .opencode/rules/spiderweb.md
lacks .claude
lacks CLAUDE.md
contains AGENTS.md 'Spiderweb section appended by bootstrap.sh'
has Docs/epics/baseline/phase-0/sprint-0-bootstrap/sprint.html
has Docs/conventions.html

# claude: skills in .claude/skills (bootstrap skill left behind), CLAUDE.md imports AGENTS.md.
run claude 'rm AGENTS.md'
has .claude/skills/spiderweb/SKILL.md
lacks .claude/skills/spiderweb-bootstrap
lacks .opencode
contains AGENTS.md 'Spiderweb section added by bootstrap.sh'
count CLAUDE.md '@AGENTS.md' 1
contains AGENTS.md 'No agent memory'
contains .claude/settings.json '"autoMemoryEnabled": false'
# Re-running adds nothing twice.
sh "$ROOT/bootstrap.sh" --agent claude "$P" > "$WORK/claude-rerun.log" 2>&1 || fail "re-run exited non-zero"
count AGENTS.md '<!-- Spiderweb section added by bootstrap.sh -->' 1
count CLAUDE.md '@AGENTS.md' 1

# both: one copy of the skills (in .claude/skills, which OpenCode also reads), plus the OpenCode rule.
run both 'eval printf "# Existing instructions\n" > CLAUDE.md; mkdir -p .claude; printf "{\"permissions\": {\"allow\": [\"Bash(ls)\"]}}" > .claude/settings.json'
contains .claude/settings.json '"autoMemoryEnabled": false'
contains .claude/settings.json 'Bash(ls)'
has .claude/skills/spiderweb/SKILL.md
lacks .opencode/skills
has .opencode/rules/spiderweb.md
grep -q spiderweb-bootstrap "$P/.opencode/rules/spiderweb.md" && fail "rule still lists spiderweb-bootstrap"
contains CLAUDE.md 'Existing instructions'
count CLAUDE.md '@AGENTS.md' 1

# A bad mode is rejected.
MODE=bad
mkdir -p "$WORK/bad"
if sh "$ROOT/bootstrap.sh" --agent nope "$WORK/bad" > /dev/null 2>&1; then fail "accepted --agent nope"; fi

if [ "$FAILS" -gt 0 ]; then echo "$FAILS failure(s)"; exit 1; fi
echo "bootstrap tests passed"
