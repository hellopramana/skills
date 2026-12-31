#!/bin/bash
# Manage a team of worker agents in Herdr. Works with macOS bash 3.2.
HERE=$(cd "$(dirname "$0")/.." && pwd)
LEAD=${HC_TERMINAL_ID:-}
# Personal settings live outside the skill so an update never overwrites them.
MINE=${AGENT_TEAM_HOME:-$HOME/.config/agent-team}
CONF=$MINE/team.conf; [ -f "$CONF" ] || CONF=$HERE/team.conf
role_file() { if [ -f "$MINE/roles/$1.md" ]; then echo "$MINE/roles/$1.md"; else echo "$HERE/roles/$1.md"; fi; }

usage() { cat <<'U'
team.sh up [role...] [--cwd dir]                      start missing roles (default: all in team.conf)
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
pane_of() { herdr-app ls | jq -r --arg t "$1" '.spaces[].tabs[].terminals[]|select(.terminal==$t)|.pane'; }
tab_of() { herdr-app ls | jq -r --arg t "$1" '.spaces[].tabs[]|select(any(.terminals[];.terminal==$t))|.id'; }
known() { herdr-app ls | jq -e --arg t "$1" '[..|.sub_agents? // empty|.[]]|index($t)' >/dev/null; }

# --- focus: remember what the user was looking at, put it back on any exit ---
BACK_TAB=; BACK_PANE=
save_focus() { local s; s=$(herdr-app status) || die "the Herdr window is not running"
  BACK_TAB=$(jq -r '.tab//empty' <<<"$s"); BACK_PANE=$(jq -r '.focused_pane//empty' <<<"$s"); trap restore_focus EXIT; }
restore_focus() { [ -n "$BACK_TAB" ] && herdr-app do tab.select --id "$BACK_TAB" >/dev/null 2>&1
  [ -n "$BACK_PANE" ] && herdr-app do pane.focus --pane "$BACK_PANE" >/dev/null 2>&1; }

# --- start and place ---
launch() { # role cwd command... -> NEW
  local role=$1 cwd=$2 name=$1 n=2 i; shift 2
  while hc ls | jq -e --arg n "$name" 'any(.terminals[];.name==$n)' >/dev/null; do name=$role-$n; n=$((n+1)); done
  NEW=$(hc run --bg --name "$name" --cwd "$cwd" --label "team.role=$role" -- "$@" | jq -r '.address//empty')
  [ -n "$NEW" ] || die "could not start $role"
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
  echo "roles and models: $MINE/team.conf"; echo "own role briefs:  $MINE/roles/<role>.md"
}

up() {
  local cwd=$PWD want= r c t tab first= second= last= n=0 started= bad=0
  while [ $# -gt 0 ]; do case $1 in --cwd) cwd=$2; shift 2;; -*) usage; exit 2;; *) want="$want $1"; shift;; esac; done
  [ -d "$cwd" ] || die "no folder $cwd"
  [ -n "$want" ] || want=$(roles)
  for r in $want; do
    c=$(conf "$r"); [ -n "$c" ] || die "no role '$r' in team.conf"
    command -v "${c%% *}" >/dev/null || die "$r needs '${c%% *}', which is not installed"
  done
  save_focus
  t=$(team | head -1 | cut -f1)
  if [ -n "$t" ]; then tab=$(tab_of "$t"); last=$(pane_of "$t"); fi
  for r in $want; do
    t=$(addr "$r"); if [ -n "$t" ]; then echo "$r $t: already running"; continue; fi
    launch "$r" "$cwd" $(conf "$r"); t=$NEW; started="$started $r:$t"
    if [ -n "$last" ]; then app tab.select --id "$tab"; place "$t" "$r" down "$last"; last=$PANE; continue; fi
    n=$((n+1))
    case $n in   # 2x2 grid; further roles stack in the last pane's column
      1) place "$t" "$r" tab; first=$PANE; tab=$(tab_of "$t"); app tab.rename --id "$tab" --name workers; app tab.select --id "$tab";;
      2) place "$t" "$r" right "$first"; second=$PANE;;
      3) place "$t" "$r" down "$first";;
      4) place "$t" "$r" down "$second"; second=$PANE;;
      *) place "$t" "$r" down "$second"; second=$PANE;;
    esac
  done
  restore_focus; trap - EXIT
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
  pane=$(pane_of "$old"); tab=$(tab_of "$old"); [ -n "$pane" ] || die "$role ($old) has no pane"
  save_focus; launch "$role" "$cwd" "$@"
  app tab.select --id "$tab"; place "$NEW" "$role" down "$pane"
  # A closed pane gives its space to the one above it, so put the new pane above the old.
  app pane.swap --pane "$PANE" --target "$pane"
  hc kill "$old" >/dev/null; hc rm "$old" >/dev/null 2>&1
  for i in $(seq 20); do [ -z "$(pane_of "$old")" ] && break; sleep .2; done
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
