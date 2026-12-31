#!/bin/bash
# Manage a team of worker agents in Herdr. Works with macOS bash 3.2.
HERE=$(cd "$(dirname "$0")/.." && pwd)
LEAD=${HC_TERMINAL_ID:-}
# Personal settings live outside the skill so an update never overwrites them.
MINE=${AGENT_TEAM_HOME:-$HOME/.config/agent-team}
CONF=$MINE/team.conf; [ -f "$CONF" ] || CONF=$HERE/team.conf
ALLOW=$MINE/allow.conf; [ -f "$ALLOW" ] || ALLOW=$HERE/allow.conf
role_file() { if [ -f "$MINE/roles/$1.md" ]; then echo "$MINE/roles/$1.md"; else echo "$HERE/roles/$1.md"; fi; }

usage() { cat <<'U'
team.sh up [role...] [--cwd dir]                      start missing roles and show hidden ones
team.sh restart <role> [--cwd dir] [-- command...]    fresh session in the same position
team.sh brief <role>                                  send the role brief again
team.sh status                                        role, address, state, folder, command
team.sh config                                        create or show your personal settings
team.sh down [role...] [--force]                      close roles (working ones only with --force)
U
}
die() { echo "team: $*" >&2; exit 1; }
app() { local o; o=$(herdr-app do "$@" 2>&1) || die "herdr-app $* -> $o"; }

# --- lookups (a team is this terminal's live children labelled team.role) ---
team() { # address<TAB>role<TAB>state<TAB>cwd<TAB>briefed<TAB>argv
  local a
  for a in $(hc ls | jq -r --arg l "$LEAD" '.terminals[]|select(.parent==$l and .state=="live")|.address'); do
    hc get "$a" | jq -r 'select(.labels["team.role"])|[.address,.labels["team.role"],(.status.state//"starting"),.cwd,(.labels["team.briefed"]//"no"),(.argv|join(" "))]|@tsv'
  done
}
addr() { team | awk -F'\t' -v r="$1" '$2==r{print $1; exit}'; }
conf() { awk -F'|' -v r="$1" '!/^#/{k=$1; gsub(/[ \t]/,"",k); if(k==r){sub(/^[^|]*\|[ \t]*/,""); print; exit}}' "$CONF"; }
roles() { awk -F'|' '!/^#/ && NF>1{gsub(/[ \t]/,"",$1); print $1}' "$CONF"; }
pane_of() { herdr-app ls 2>/dev/null | jq -r --arg t "$1" '.spaces[].tabs[].terminals[]|select(.terminal==$t)|.pane'; }
tab_of() { herdr-app ls 2>/dev/null | jq -r --arg t "$1" '.spaces[].tabs[]|select(any(.terminals[];.terminal==$t))|.id'; }
known() { herdr-app ls 2>/dev/null | jq -e --arg t "$1" '[..|.sub_agents? // empty|.[]]|index($t)' >/dev/null; }

window_open() { herdr-app status >/dev/null 2>&1; }

# --- focus: remember what the user was looking at, put it back on any exit ---
BACK_TAB=; BACK_PANE=
save_focus() { local s; s=$(herdr-app status) || die "the Herdr window closed"
  BACK_TAB=$(jq -r '.tab//empty' <<<"$s"); BACK_PANE=$(jq -r '.focused_pane//empty' <<<"$s"); trap restore_focus EXIT; }
restore_focus() { [ -n "$BACK_TAB" ] && herdr-app do tab.select --id "$BACK_TAB" >/dev/null 2>&1
  [ -n "$BACK_PANE" ] && herdr-app do pane.focus --pane "$BACK_PANE" >/dev/null 2>&1; }

# --- start and place ---
# Give a Command Code worker its few allowed commands, and stop it saving the lead's
# instructions as the user's taste. Only in a linked worktree, in a file git ignores.
prepare() { # role cwd program
  local role=$1 cwd=$2 f rules old='{}' ex
  case ${3##*/} in cmd|command-code) ;; *) return 0;; esac
  [ "$(git -C "$cwd" rev-parse --absolute-git-dir 2>/dev/null)" != "$(cd "$cwd" && cd "$(git rev-parse --git-common-dir 2>/dev/null || echo .)" && pwd -P)" ] || return 0
  cwd=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) || return 0
  f=$cwd/.commandcode/settings.local.json
  rules=$(sed "s/{{LEAD}}/$LEAD/g" "$ALLOW" | awk -F'|' -v r="$role" '!/^#/ && NF>1{k=$1; gsub(/[ \t]/,"",k); if(k==r||k=="*"){sub(/^[^|]*\|[ \t]*/,""); sub(/[ \t]+$/,""); print "Shell(" $0 ")"}}' | jq -R . | jq -s .)
  [ -f "$f" ] && { old=$(jq . "$f" 2>/dev/null) || { echo "$role: kept unreadable $f; no commands pre-allowed" >&2; return 0; }; }
  mkdir -p "$cwd/.commandcode"
  jq --argjson a "$rules" '.tasteLearning=false | .permissions.allow=((.permissions.allow//[])+$a|unique)' <<<"$old" > "$f.tmp" && mv "$f.tmp" "$f"
  if ! git -C "$cwd" check-ignore -q "$f"; then
    ex=$(cd "$cwd" && git rev-parse --git-path info/exclude); case $ex in /*) ;; *) ex=$cwd/$ex;; esac
    mkdir -p "$(dirname "$ex")"; echo '.commandcode/settings.local.json' >> "$ex"
  fi
}

launch() { # role cwd command... -> NEW
  local role=$1 cwd=$2 name=$1 n=2 i; shift 2
  prepare "$role" "$cwd" "$1"
  while hc ls | jq -e --arg n "$name" 'any(.terminals[];.name==$n)' >/dev/null; do name=$role-$n; n=$((n+1)); done
  NEW=$(hc run --bg --name "$name" --cwd "$cwd" --label "team.role=$role" -- "$@" | jq -r '.address//empty')
  [ -n "$NEW" ] || die "could not start $role"
  window_open || return 0
  # The app learns about new terminals late; placing one too early fails.
  for i in $(seq 40); do known "$NEW" && return; sleep .3; done
  die "$role started as $NEW but the Herdr window never saw it"
}
place() { # address role place [beside-pane] -> PANE
  local i
  if [ -n "$4" ]; then app pane.focus --pane "$4"; fi   # right/down split the focused pane
  app terminal.keep --terminal "$1" --place "$3"
  for i in $(seq 40); do PANE=$(pane_of "$1"); [ -n "$PANE" ] && break; sleep .3; done
  [ -n "$PANE" ] || die "$2 ($1) is running but got no pane"
  app pane.rename --pane "$PANE" --name "$2"
}

place_role() { # address role : its spot in the 2x2 grid, whichever panes are missing
  local t=$1 role=$2 order i=0 me=0 mate= mp= any= tab r
  order=$(roles); for r in $order; do i=$((i+1)); [ "$r" = "$role" ] && me=$i; done
  [ $me -gt 0 ] && if [ $me -le 2 ]; then mate=$((me+2)); else mate=$((me-2)); fi
  i=0; for r in $order; do i=$((i+1)); [ "$i" = "$mate" ] && mp=$(pane_of "$(addr "$r")"); done
  for r in $(team | cut -f1); do [ "$r" != "$t" ] && any=$(pane_of "$r") && [ -n "$any" ] && { tab=$(tab_of "$r"); break; }; done
  if [ -z "$any" ]; then
    place "$t" "$role" tab; tab=$(tab_of "$t"); app tab.rename --id "$tab" --name workers; app tab.select --id "$tab"; return
  fi
  app tab.select --id "$tab"
  if [ -n "$mp" ]; then place "$t" "$role" down "$mp"; [ "$me" -lt "$mate" ] && app pane.swap --pane "$PANE" --target "$mp"
  else
    place "$t" "$role" right "$any"
    # Odd roles belong on the left; with one other pane open, trade sides with it.
    if [ $((me%2)) = 1 ] && [ "$(herdr-app ls | jq --arg i "$tab" '[.spaces[].tabs[]|select(.id==$i)|.terminals[]]|length')" = 2 ]; then
      app pane.swap --pane "$PANE" --target "$any"
    fi
  fi
  return 0
}

# --- brief ---
brief() { # role address
  local role=$1 t=$2 i screen text before
  [ -f "$(role_file "$role")" ] || { echo "$role $t: no brief at $MINE/roles/$role.md"; return 1; }
  for i in $(seq 30); do
    screen=$(hc read --lines 0 "$t")
    if grep -qi 'coding taste package?' <<<"$screen"; then hc keys "$t" esc >/dev/null; sleep 1; continue; fi
    # A numbered choice means a dialog: sending text now would answer it.
    if grep -qE '(❯|›) *[0-9]+[.)]' <<<"$screen"; then echo "$role $t: NEEDS YOU (a dialog is open)"; return 1; fi
    case $(hc get "$t" | jq -r '.status.state//empty') in idle|done) grep -qE '❯|›' <<<"$screen" && break;; esac
    [ "$i" = 30 ] && { echo "$role $t: NEEDS YOU (not ready for input)"; return 1; }
    sleep 1
  done
  text=$(cat "$(role_file "$role")"; echo; sed "s/{{LEAD}}/$LEAD/g" "$(role_file _shared)")
  before=$(hc get "$t" | jq -r .turn)
  hc send --wait --timeout 40 "$t" "$text" >/dev/null 2>&1
  # Count finished turns: in a short pane the reply itself can scroll out of view.
  for i in $(seq 15); do
    if hc get "$t" | jq -e --argjson b "$before" '.turn>$b and (.status.state=="idle" or .status.state=="done")' >/dev/null; then
      hc label "$t" team.briefed=yes >/dev/null; echo "$role $t: briefed"; return 0
    fi
    sleep 1
  done
  echo "$role $t: NEEDS YOU (brief sent, no finished reply)"; return 1
}

config() {
  mkdir -p "$MINE/roles" || die "cannot create $MINE"
  [ -f "$MINE/team.conf" ] || cp "$HERE/team.conf" "$MINE/team.conf" || die "cannot write $MINE/team.conf"
  [ -f "$MINE/allow.conf" ] || cp "$HERE/allow.conf" "$MINE/allow.conf" || die "cannot write $MINE/allow.conf"
  echo "roles and models: $MINE/team.conf"; echo "allowed commands: $MINE/allow.conf"; echo "own role briefs:  $MINE/roles/<role>.md"
}

up() {
  local cwd=$PWD want= r c t started= bad=0 open=
  while [ $# -gt 0 ]; do case $1 in --cwd) cwd=$2; shift 2;; -*) usage; exit 2;; *) want="$want $1"; shift;; esac; done
  [ -d "$cwd" ] || die "no folder $cwd"
  [ -n "$want" ] || want=$(roles)
  for r in $want; do
    c=$(conf "$r"); [ -n "$c" ] || die "no role '$r' in team.conf"
    command -v "${c%% *}" >/dev/null || die "$r needs '${c%% *}', which is not installed"
  done
  if window_open; then open=1; save_focus; else echo "Herdr window closed: workers run in the background. Run 'team.sh up' again after reopening it to show them."; fi
  for r in $want; do
    t=$(addr "$r")
    if [ -z "$t" ]; then launch "$r" "$cwd" $(conf "$r"); t=$NEW; started="$started $r:$t"
    elif [ -z "$open" ] || [ -n "$(pane_of "$t")" ]; then echo "$r $t: already running"; continue
    else echo "$r $t: already running, now shown"; fi
    [ -z "$open" ] || place_role "$t" "$r"
  done
  if [ -n "$open" ]; then restore_focus; trap - EXIT; fi
  for r in $started; do brief "${r%%:*}" "${r##*:}" || bad=1; done
  return $bad
}

restart() {
  local role=$1 cwd= old pane tab i; shift
  while [ $# -gt 0 ]; do case $1 in --cwd) cwd=$2; shift 2;; --) shift; break;; *) usage; exit 2;; esac; done
  [ $# -gt 0 ] || set -- $(conf "$role")
  [ $# -gt 0 ] || die "no role '$role' in team.conf"
  old=$(addr "$role"); [ -n "$old" ] || die "$role is not running; use: team.sh up $role"
  case $(hc get "$old" | jq -r '.status.state//empty') in working|blocked) die "$role ($old) is busy; wait for it or interrupt it first";; esac
  [ -n "$cwd" ] || cwd=$(hc get "$old" | jq -r .cwd); [ -d "$cwd" ] || die "no folder $cwd"
  if ! window_open; then
    launch "$role" "$cwd" "$@"; hc kill "$old" >/dev/null; hc rm "$old" >/dev/null 2>&1
    echo "$role $NEW: running in the background; 'team.sh up' shows it once the Herdr window is open"
    brief "$role" "$NEW"; return
  fi
  pane=$(pane_of "$old"); tab=$(tab_of "$old")
  save_focus; launch "$role" "$cwd" "$@"
  if [ -n "$pane" ]; then
    app tab.select --id "$tab"; place "$NEW" "$role" down "$pane"
    # A closed pane gives its space to the one above it, so put the new pane above the old.
    app pane.swap --pane "$PANE" --target "$pane"
  fi
  hc kill "$old" >/dev/null; hc rm "$old" >/dev/null 2>&1
  for i in $(seq 20); do [ -z "$(pane_of "$old")" ] && break; sleep .2; done
  [ -n "$pane" ] || place_role "$NEW" "$role"
  sleep .5   # a hidden tab is not resized, so let the window draw the new size first
  restore_focus; trap - EXIT
  brief "$role" "$NEW"
}

down() {
  local force= want= a r s rest bad=0
  while [ $# -gt 0 ]; do case $1 in --force) force=1;; *) want="$want $1 ";; esac; shift; done
  while IFS=$'\t' read -r a r s rest; do
    [ -n "$a" ] || continue
    [ -z "$want" ] || case $want in *" $r "*) ;; *) continue;; esac
    if [ -z "$force" ]; then case $s in working|blocked) echo "$r $a: kept ($s)"; bad=1; continue;; esac; fi
    hc kill "$a" >/dev/null && echo "$r $a: closed"; hc rm "$a" >/dev/null 2>&1
  done <<<"$(team)"
  return $bad
}

[ "${1:-}" = config ] && { config; exit; }
case ${1:-} in up|restart|brief|status|down) ;; *) usage; exit 2;; esac
[ -n "$LEAD" ] || die "not inside a Herdr (hc) terminal"
for c in hc herdr-app jq; do command -v $c >/dev/null || die "missing $c"; done
cmd=$1; shift
case $cmd in
  up) up "$@";;
  restart) [ $# -gt 0 ] || { usage; exit 2; }; restart "$@";;
  brief) t=$(addr "${1:-}"); [ -n "$t" ] || die "'${1:-}' is not running"; brief "$1" "$t";;
  status) team | awk -F'\t' 'BEGIN{n=0}{n++; printf "%-10s %-5s %-8s %-9s %s  (%s)\n",$2,$1,$3,($5=="yes"?"briefed":"unbriefed"),$4,$6} END{if(!n) print "no team running"}';;
  down) down "$@";;
esac
