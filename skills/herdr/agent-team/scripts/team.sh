#!/bin/bash
# Manage a team of worker agents in Herdr. Works with macOS bash 3.2.
HERE=$(cd "$(dirname "$0")/.." && pwd)
LEAD=${HC_TERMINAL_ID:-}
# Personal settings live outside the skill so an update never overwrites them.
MINE=${AGENT_TEAM_HOME:-$HOME/.config/agent-team}
TEMPLATES=$HERE/templates
ROOT= PDIR= CONF=   # set by use_project
ALLOW=$MINE/allow.conf; [ -f "$ALLOW" ] || ALLOW=$HERE/allow.conf
base() { sed 's/-[0-9][0-9]*$//' <<<"$1"; }   # builder-2 shares builder's brief
role_file() { # project brief, then personal, then bundled
  local d n
  for n in "$1" "$(base "$1")"; do for d in "$PDIR/roles" "$MINE/roles" "$HERE/roles"; do
    [ -f "$d/$n.md" ] && { echo "$d/$n.md"; return; }
  done; done
  echo "$MINE/roles/$1.md"
}

usage() { cat <<'U'
team.sh setup [--cwd dir]                             what is set up for this project, and the choices
team.sh save default|project [--cwd dir]              save a team.conf read from stdin
team.sh save project --use-default [--cwd dir]        let this project follow your default team
team.sh export [--force] [--cwd dir]                  copy this project's setup into its repo
team.sh import [--yes] [--cwd dir]                    show the repo's setup; --yes saves it here
team.sh up [role...] [--cwd dir]                      start missing roles and show hidden ones
team.sh restart <role> [--cwd dir] [-- command...]    fresh session in the same position
team.sh brief <role>                                  send the role brief again
team.sh status                                        role, name, address, state, folder, command
team.sh solo [off]                                    the user asked the lead to do the work itself: guard off for 30 minutes
team.sh config                                        create or show your personal files
team.sh check [--cwd dir]                             workers still busy, and work not committed or pushed
team.sh down [role...] [--force]                      pause: close roles, keep the setup (busy ones need --force)
team.sh handover [--force] [--cwd dir]                save a summary from stdin for the next lead
team.sh handover --done [--cwd dir]                   the next lead has taken over; file the summary away
team.sh remove [--yes] [--force] [--cwd dir]          show what removing the setup deletes; --yes does it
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
# A line is "role [display name] | command".
conf() { awk -F'|' -v r="$1" '!/^[ \t]*#/ && NF>1{split($1,w,/[ \t]+/); k=(w[1]==""?w[2]:w[1]); if(k==r){sub(/^[^|]*\|[ \t]*/,""); print; exit}}' "$CONF"; }
roles() { awk -F'|' '!/^[ \t]*#/ && NF>1{sub(/^[ \t]+/,"",$1); split($1,w,/[ \t]+/); print w[1]}' "$CONF"; }
name_of() { awk -F'|' -v r="$1" '!/^[ \t]*#/ && NF>1{sub(/^[ \t]+/,"",$1); sub(/[ \t]+$/,"",$1); n=$1; sub(/^[^ \t]+[ \t]*/,"",n); split($1,w,/[ \t]+/); if(w[1]==r){print n; exit}}' "$CONF"; }
title() { local n; n=$(name_of "$1"); if [ -n "$n" ]; then echo "$n ($1)"; else echo "$1"; fi; }
pane_of() { herdr-app ls 2>/dev/null | jq -r --arg t "$1" '.spaces[].tabs[].terminals[]|select(.terminal==$t)|.pane'; }
tab_of() { herdr-app ls 2>/dev/null | jq -r --arg t "$1" '.spaces[].tabs[]|select(any(.terminals[];.terminal==$t))|.id'; }
known() { herdr-app ls 2>/dev/null | jq -e --arg t "$1" '[..|.sub_agents? // empty|.[]]|index($t)' >/dev/null; }

window_open() { herdr-app status >/dev/null 2>&1; }

# --- project: settings belong to the main checkout, so its worktrees share them ---
root_of() { # folder -> project root
  local c t
  c=$(git -C "$1" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
  t=$(git -C "$1" rev-parse --show-toplevel 2>/dev/null)
  case $c in */.git) (cd "${c%/.git}" && pwd -P);; *) (cd "${t:-$1}" && pwd -P);; esac
}
use_project() { # folder -> ROOT PDIR CONF
  [ -d "$1" ] || die "no folder $1"
  ROOT=$(root_of "$1")
  PDIR=$MINE/projects/$(basename "$ROOT" | tr -c 'A-Za-z0-9._\n-' '-')-$(printf %s "$ROOT" | cksum | cut -d' ' -f1)
  if [ -f "$PDIR/team.conf" ]; then CONF=$PDIR/team.conf
  elif [ -f "$MINE/team.conf" ]; then CONF=$MINE/team.conf
  else CONF=$TEMPLATES/app.conf; fi
}
is_set_up() { [ -f "$PDIR/team.conf" ] || { [ -f "$PDIR/use-default" ] && [ -f "$MINE/team.conf" ]; }; }
team_cwd() { team | head -1 | cut -f4; }   # a lead often runs from another folder than its team
real_project() { [ "$ROOT" != "$(cd "$HOME" && pwd -P)" ] || die "this is your home folder; add --cwd <project folder>"; }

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
  rules=$(sed "s/{{LEAD}}/$LEAD/g" "$ALLOW" | awk -F'|' -v r="$role" -v b="$(base "$role")" '!/^#/ && NF>1{k=$1; gsub(/[ \t]/,"",k); if(k==r||k==b||k=="*"){sub(/^[^|]*\|[ \t]*/,""); sub(/[ \t]+$/,""); print "Shell(" $0 ")"}}' | jq -R . | jq -s .)
  [ -f "$f" ] && { old=$(jq . "$f" 2>/dev/null) || { echo "$role: kept unreadable $f; no commands pre-allowed" >&2; return 0; }; }
  mkdir -p "$cwd/.commandcode"
  jq --argjson a "$rules" '.tasteLearning=false | .permissions.allow=((.permissions.allow//[])+$a|unique)' <<<"$old" > "$f.tmp" && mv "$f.tmp" "$f"
  if ! git -C "$cwd" check-ignore -q "$f"; then
    ex=$(cd "$cwd" && git rev-parse --git-path info/exclude); case $ex in /*) ;; *) ex=$cwd/$ex;; esac
    mkdir -p "$(dirname "$ex")"; echo '.commandcode/settings.local.json' >> "$ex"
  fi
}

launch() { # role cwd command... -> NEW
  local role=$1 cwd=$2 name slug n=2 i; shift 2
  # Herdr allows only a-z 0-9 - _ here; the pane shows the full name.
  slug=$(name_of "$role" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null | LC_ALL=C tr -d "'\`^~\"" | LC_ALL=C tr 'A-Z' 'a-z' | LC_ALL=C tr -cs 'a-z0-9_\n' '-' | sed 's/^-*//; s/-*$//' | cut -c1-24)
  slug=${slug:-$role}; name=$slug
  prepare "$role" "$cwd" "$1"
  while hc ls | jq -e --arg n "$name" 'any(.terminals[];.name==$n)' >/dev/null; do name=$slug-$n; n=$((n+1)); done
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
  app pane.rename --pane "$PANE" --name "$(title "$2")"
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
    case $(hc get "$t" | jq -r '.status.state//empty') in idle|done) grep -qE '❯|›' <<<"$screen" && break;;
      blocked) echo "$role $t: NEEDS YOU (a dialog is open)"; return 1;; esac   # not every dialog has numbers
    [ "$i" = 30 ] && { echo "$role $t: NEEDS YOU (not ready for input)"; return 1; }
    sleep 1
  done
  text=$(cat "$(role_file "$role")"; name=$(name_of "$role"); [ -z "$name" ] || echo "Your name is $name."; echo; sed "s/{{LEAD}}/$LEAD/g" "$(role_file _shared)")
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

# --- setup ---
check_conf() { # file : refuse a setup that could not start
  local r n=0 seen=' ' c
  ! LC_ALL=C grep -q $'[\001-\010\013-\037\177]' "$1" || die "the setup contains control characters"
  CONF=$1
  for r in $(roles); do
    n=$((n+1))
    grep -qE '^[a-z][a-z0-9-]{0,23}$' <<<"$r" || die "role '$r': use lowercase letters, digits and -"
    case $seen in *" $r "*) die "role '$r' appears twice; name the second one $r-2";; esac; seen="$seen$r "
    c=$(conf "$r"); [ -n "$c" ] || die "$r has no command"
    command -v "${c%% *}" >/dev/null || die "$r needs '${c%% *}', which is not installed here; choose another agent"
    [ -f "$(role_file "$r")" ] || die "$r has no brief; write one at $PDIR/roles/$r.md"
  done
  [ $n -gt 0 ] || die "no roles given; each line is: role [name] | command"
  [ $n -le 4 ] || die "$n roles given; the workers tab holds 4"
}
suggest() {
  if [ -f "$ROOT/layout/theme.liquid" ] || [ -f "$ROOT/shopify.theme.toml" ] || ls "$ROOT"/astro.config.* "$ROOT"/hugo.toml "$ROOT"/eleventy.config.* "$ROOT"/.eleventy.js 2>/dev/null | grep -q .; then echo website
  elif ls "$ROOT"/package.json "$ROOT"/Cargo.toml "$ROOT"/go.mod "$ROOT"/pyproject.toml "$ROOT"/Gemfile "$ROOT"/composer.json "$ROOT"/Package.swift 2>/dev/null | grep -q .; then echo app
  elif [ -f "$ROOT/index.html" ]; then echo website
  else echo research; fi
}
lines() { grep -vE '^[ \t]*(#|$)' "$1" | sed 's/^/    /'; }
setup() {
  local f d a
  echo "project: $ROOT"
  if is_set_up; then echo "state: READY"; echo "team, from $CONF:"; lines "$CONF"
  elif [ -f "$MINE/team.conf" ]; then echo "state: NEW PROJECT"; echo "your default team:"; lines "$CONF"
  else echo "state: FIRST TIME"; fi
  f=$(other_leads | tr '\n' ' '); [ -z "$f" ] || echo "another lead has a team here: $f"
  [ ! -f "$PDIR/handover.md" ] || { echo "handover waiting:"; sed 's/^/    /' "$PDIR/handover.md"; }
  if [ -f "$ROOT/.agent-team/team.conf" ]; then
    if cmp -s "$ROOT/.agent-team/team.conf" "$CONF" && is_set_up; then echo "repo setup: same team as here"
    else echo "repo setup: found, differs from here; see it with: team.sh import"; fi
  fi
  is_set_up || for d in "$MINE"/projects/"$(basename "$ROOT" | tr -c 'A-Za-z0-9._\n-' '-')"-*/; do
    [ -f "$d/path" ] && [ ! -d "$(cat "$d/path")" ] && [ -f "$d/team.conf" ] && { echo "moved project? settings for $(cat "$d/path"), which is gone:"; lines "$d/team.conf"; }
  done
  echo "suggested template: $(suggest)"
  for f in "$TEMPLATES"/*.conf; do a=${f##*/}; echo "template ${a%.conf}: $(sed -n '1s/^# *//p' "$f")"; lines "$f"; done
  a=; for d in claude cmd codex opencode; do command -v $d >/dev/null && a="$a $d"; done; echo "agents installed:${a:- none}"
}
save() {
  local where=$1 tmp
  [ "$where" = default ] && PDIR=$MINE   # a default may only use briefs every project can see
  mkdir -p "$PDIR/roles" || die "cannot create $PDIR"
  if [ "$where" = project ]; then
    printf '%s\n' "$ROOT" > "$PDIR/path"
    if [ -n "$USE_DEFAULT" ]; then
      [ -f "$MINE/team.conf" ] || die "no default team yet; use: team.sh save default"
      [ ! -f "$PDIR/team.conf" ] || mv "$PDIR/team.conf" "$PDIR/team.conf.bak"
      : > "$PDIR/use-default"; echo "saved: $ROOT follows your default team"; return
    fi
  fi
  tmp=$PDIR/team.conf.new; cat > "$tmp"
  ( check_conf "$tmp" ) || { rm -f "$tmp"; exit 1; }
  [ ! -f "$PDIR/team.conf" ] || cp "$PDIR/team.conf" "$PDIR/team.conf.bak"
  mv "$tmp" "$PDIR/team.conf" || die "cannot write $PDIR/team.conf"
  rm -f "$PDIR/use-default"; echo "saved: $PDIR/team.conf"
}
no_links() { [ -z "$(find "$1" -type l 2>/dev/null)" ] || die "$1 contains links; not using it"; }
export_setup() { # the repo copy is never used to start anything; import has to accept it first
  local out=$ROOT/.agent-team r f
  is_set_up || die "this project has no setup yet"
  no_links "$out"
  if [ -f "$out/team.conf" ] && ! cmp -s "$out/team.conf" "$CONF" && [ -z "$FORCE" ]; then
    diff "$out/team.conf" "$CONF"; die "the repo has a different setup (< repo, > this device); --force replaces it"
  fi
  mkdir -p "$out/roles" && cp "$CONF" "$out/team.conf" || die "cannot write $out"
  rm -f "$out"/roles/*.md
  for r in $(roles) _shared; do f=$(role_file "$r"); case $f in "$HERE"/*) ;; *) cp "$f" "$out/roles/$r.md";; esac; done
  rmdir "$out/roles" 2>/dev/null
  echo "exported, not committed:"; find "$out" -type f
}
import_setup() {
  local in=$ROOT/.agent-team f
  [ -f "$in/team.conf" ] || die "no setup at $in"
  no_links "$in"
  for f in "$in/team.conf" "$in"/roles/*.md; do
    [ -f "$f" ] || continue
    ! LC_ALL=C grep -q $'[\001-\010\013-\037\177]' "$f" || die "$f contains control characters"
    [ -n "$YES" ] || { echo "== ${f#"$ROOT"/}"; cat "$f"; echo; }
  done
  [ -n "$YES" ] || { echo "Not saved. These commands and briefs would run on this device; import --yes accepts them."; return; }
  mkdir -p "$PDIR/roles" || die "cannot create $PDIR"
  for f in "$in"/roles/*.md; do [ -f "$f" ] && cp "$f" "$PDIR/roles/"; done
  save project < "$in/team.conf"
}

# --- detach ---
other_leads() { # leads of other teams working on this project
  local a
  command -v hc >/dev/null || return 0
  for a in $(hc ls 2>/dev/null | jq -r --arg l "$LEAD" '.terminals[]|select(.parent!=null and .parent!=$l and .state=="live")|.address'); do
    hc get "$a" | jq -r 'select(.labels["team.role"])|[.parent,.cwd]|@tsv'
  done | while IFS=$'\t' read -r a d; do [ -d "$d" ] && [ "$(root_of "$d")" = "$ROOT" ] && echo "$a"; done | sort -u
}
here() { # this lead's workers on this project: address role state
  local a r s d rest
  [ -n "$LEAD" ] && command -v hc >/dev/null || return 0
  team | while IFS=$'\t' read -r a r s d rest; do [ -d "$d" ] && [ "$(root_of "$d")" = "$ROOT" ] && printf '%s\t%s\t%s\n' "$a" "$r" "$s"; done
}
busy() { here | awk -F'\t' '$3!="idle" && $3!="done"{print $2 " " $1 " (" $3 ")"}'; }
check() { # read-only
  local w b n u o
  echo "project: $ROOT"
  b=$(busy); [ -z "$b" ] && echo "busy workers: none" || { echo "busy workers:"; sed 's/^/    /' <<<"$b"; }
  o=$(other_leads | tr '\n' ' '); [ -z "$o" ] || echo "another lead has a team here: $o"
  git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1 || { echo "not a git project: unsaved work cannot be checked"; return 0; }
  echo "folders:"
  git -C "$ROOT" worktree list --porcelain | sed -n 's/^worktree //p' | while IFS= read -r w; do
    [ -d "$w" ] || { echo "    $w: folder is gone"; continue; }
    n=$(git -C "$w" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
    b=$(git -C "$w" symbolic-ref -q --short HEAD) || { b="no branch"; u=$(git -C "$w" rev-list --count HEAD --not --branches --remotes 2>/dev/null); [ "${u:-0}" = 0 ] || b="no branch, $u commits on no branch"; }
    echo "    $w [$b]: $n uncommitted files"
  done
  [ -n "$(git -C "$ROOT" remote)" ] || echo "no remote: nothing in this project is backed up by a push"
  n=$(git -C "$ROOT" for-each-ref --format='%(refname:short)' refs/heads | while IFS= read -r b; do
    u=$(git -C "$ROOT" rev-list --count "refs/heads/$b" --not --remotes); [ "$u" = 0 ] || echo "    $b: $u"; done)
  [ -z "$n" ] && echo "commits on no remote: none" || { echo "commits on no remote (squash-merged ones also count):"; echo "$n"; }
  n=$(git -C "$ROOT" stash list | wc -l | tr -d ' '); [ "$n" = 0 ] || echo "stashes: $n"
}
handover() {
  local f=$PDIR/handover.md text
  if [ -n "$DONE" ]; then [ -f "$f" ] || die "no handover waiting"; mv "$f" "$PDIR/handover.last.md" && echo "handover done; kept as $PDIR/handover.last.md"; return; fi
  is_set_up || die "this project has no setup yet"
  [ ! -f "$f" ] || [ -n "$FORCE" ] || die "a handover is already waiting at $f; --force replaces it"
  text=$(cat); [ -n "$(tr -d ' \t\n' <<<"$text")" ] || die "the summary is empty; pipe it in"
  mkdir -p "$PDIR" || die "cannot create $PDIR"
  { echo "# Handover, $(date '+%Y-%m-%d %H:%M')"; echo; printf '%s\n' "$text"; echo; echo "## State when written"; echo; check; } > "$f.new" && mv "$f.new" "$f" || die "cannot write $f"
  echo "saved: $f"
}
remove() {
  local a r st o b
  [ -d "$PDIR" ] || die "nothing to remove: no settings for $ROOT"
  o=$(other_leads | tr '\n' ' '); [ -z "$o" ] || die "another lead has a team here: $o; close that team first"
  b=$(busy)
  if [ -z "$YES" ]; then
    check; echo; echo "would close:"; here | awk -F'\t' '{print "    " $2 " " $1} END{if(!NR) print "    no workers"}'
    echo "would delete:"; find "$PDIR" -type f | sed 's/^/    /'
    echo "Nothing changed. Code, branches, your default team and the repo's .agent-team stay; remove --yes does it."; return
  fi
  [ -z "$b" ] || [ -n "$FORCE" ] || { echo "$b" >&2; die "workers are busy, so nothing was removed; --force closes them anyway"; }
  while IFS=$'\t' read -r a r st; do
    [ -n "$a" ] || continue
    hc kill "$a" >/dev/null || die "could not close $r ($a); the settings are kept"
    echo "$r $a: closed"; hc rm "$a" >/dev/null 2>&1
  done <<<"$(here)"
  case $PDIR in "$MINE"/projects/?*) rm -rf "$PDIR" && echo "removed the setup of $ROOT";; *) die "unexpected folder $PDIR";; esac
}

# --- guard: a Claude Code hook (see SKILL.md) that keeps the lead off the project ---
solo() {
  [ -n "$LEAD" ] || die "not inside a Herdr (hc) terminal"
  if [ "${1:-}" = off ]; then rm -f "$MINE/solo-$LEAD"; echo "guard on"; return; fi
  mkdir -p "$MINE" && echo $(($(date +%s)+1800)) > "$MINE/solo-$LEAD" || die "cannot write $MINE"
  echo "guard off for 30 minutes; 'team.sh solo off' ends it sooner"
}
# Stops a lead from drifting into the work. It is not a security boundary: anything
# unclear is let through, and so is everything when this terminal has no team.
guard() {
  local in tool f d cwds until
  [ -n "$LEAD" ] && command -v hc >/dev/null && command -v jq >/dev/null || exit 0
  in=$(cat); cwds=$(team 2>/dev/null | cut -f4); [ -n "$cwds" ] || exit 0
  until=$(cat "$MINE/solo-$LEAD" 2>/dev/null); [ "${until:-0}" -gt "$(date +%s)" ] 2>/dev/null && exit 0
  tool=$(jq -r '.tool_name//empty' <<<"$in")
  case $tool in
    Bash|Monitor)
      f=$(jq -r '.tool_input.command//empty' <<<"$in"); [ -n "$f" ] || exit 0
      if grep -qE '(^|[^A-Za-z0-9_-])(team\.sh|hc)([^A-Za-z0-9_.-]|$)' <<<"$f" && ! grep -qE '(^|[;&|(] *)hc +(exec|file +(write|edit))' <<<"$f"; then exit 0; fi;;
    *)
      f=$(jq -r '.tool_input|.file_path//.notebook_path//empty' <<<"$in"); [ -n "$f" ] || exit 0
      case $f in /*) ;; *) f=$(jq -r '.cwd//empty' <<<"$in")/$f;; esac
      d=$(dirname "$f"); while [ ! -d "$d" ] && [ "$d" != / ]; do d=$(dirname "$d"); done
      d=$(cd "$d" && pwd -P)
      # Files outside the team's project, such as role briefs, stay open to the lead.
      while IFS= read -r ROOT; do
        [ -d "$ROOT" ] || continue; ROOT=$(root_of "$ROOT")
        case $d/ in "$ROOT"/*) break;; esac; [ "$(root_of "$d")" = "$ROOT" ] && break; ROOT=
      done <<<"$cwds"
      [ -n "$ROOT" ] || exit 0;;
  esac
  jq -n '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:"agent-team: you lead a running team, so this step belongs to a worker. Assign it with hc send. Only if the user told you to do it yourself, run team.sh solo first."}}'
}

config() {
  mkdir -p "$MINE/roles" || die "cannot create $MINE"
  [ -f "$MINE/allow.conf" ] || cp "$HERE/allow.conf" "$MINE/allow.conf" || die "cannot write $MINE/allow.conf"
  echo "default team:     $MINE/team.conf"; echo "project teams:    $MINE/projects/"
  echo "allowed commands: $MINE/allow.conf"; echo "own role briefs:  $MINE/roles/<role>.md"
}

up() {
  local cwd= want= r c t started= bad=0 open=
  while [ $# -gt 0 ]; do case $1 in --cwd) cwd=$2; shift 2;; -*) usage; exit 2;; *) want="$want $1"; shift;; esac; done
  t=$(team_cwd)
  [ -n "$cwd" ] || { if [ -n "$t" ]; then cwd=$(root_of "$t"); else cwd=$PWD; fi; }
  use_project "$cwd"
  [ -n "$t" ] || is_set_up || die "no setup for $ROOT yet; run the setup wizard first (team.sh setup)"
  [ -n "$want" ] || want=$(roles)
  for r in $want; do
    c=$(conf "$r"); [ -n "$c" ] || die "no role '$r' in $CONF"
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
  [ $# -gt 0 ] || die "no role '$role' in $CONF"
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

case ${1:-} in
  config) config; exit;;
  solo) solo "${2:-}"; exit;;
  guard) guard; exit 0;;
  setup|save|export|import|check|handover|remove)
    cmd=$1; shift; WHERE= DIR= FORCE= YES= USE_DEFAULT= DONE=
    while [ $# -gt 0 ]; do case $1 in
      --cwd) DIR=${2:-}; [ -n "$DIR" ] || { usage; exit 2; }; shift;;
      --force) FORCE=1;; --yes) YES=1;; --done) DONE=1;; --use-default) USE_DEFAULT=1;;
      default|project) WHERE=$1;; *) usage; exit 2;; esac; shift; done
    [ -n "$DIR" ] || { [ -n "$LEAD" ] && command -v hc >/dev/null && DIR=$(team_cwd); [ -d "$DIR" ] || DIR=$PWD; }
    use_project "$DIR"; [ "$WHERE" = default ] || real_project
    case $cmd in
      setup) setup;; export) export_setup;; import) import_setup;; check) check;; handover) handover;; remove) remove;;
      save) [ -n "$WHERE" ] && [ "$WHERE$USE_DEFAULT" != default1 ] || { usage; exit 2; }; save "$WHERE";;
    esac; exit;;
esac
case ${1:-} in up|restart|brief|status|down) ;; *) usage; exit 2;; esac
[ -n "$LEAD" ] || die "not inside a Herdr (hc) terminal"
for c in hc herdr-app jq; do command -v $c >/dev/null || die "missing $c"; done
cmd=$1; shift
t=$(team_cwd); [ -d "$t" ] || t=$PWD
use_project "$t"
case $cmd in
  up) up "$@";;
  restart) [ $# -gt 0 ] || { usage; exit 2; }; restart "$@";;
  brief) t=$(addr "${1:-}"); [ -n "$t" ] || die "'${1:-}' is not running"; brief "$1" "$t";;
  status) team | while IFS=$'\t' read -r a r rest; do printf '%s\t%s\t%s\n' "$a" "$(title "$r")" "$rest"; done | awk -F'\t' 'BEGIN{n=0}{n++; printf "%-24s %-5s %-8s %-9s %s  (%s)\n",$2,$1,$3,($5=="yes"?"briefed":"unbriefed"),$4,$6} END{if(!n) print "no team running"}';;
  down) down "$@";;
esac
