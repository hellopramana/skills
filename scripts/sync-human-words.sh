#!/bin/bash
# review-to-pages carries a copy of the human-words rules, for people who installed only that skill.
# Run this after changing human-words. With --check it changes nothing and fails if the copy is old.
cd "$(dirname "$0")/../skills/improve-agent" || exit 1
from=human-words/SKILL.md to=review-to-pages/HUMAN-WORDS.md
new=$(echo "<!-- Copied from $from by scripts/sync-human-words.sh. Edit the original, not this file. -->"; echo
  awk 'n>=2; /^---$/ && n<2 {n++}' "$from" | sed '1{/^$/d;}')
grep -q '^## Rewrite' <<<"$new" && grep -q '^## Keep it true' <<<"$new" || { echo "$from has no Rewrite or Keep it true section; nothing copied" >&2; exit 1; }
if [ "${1:-}" = --check ]; then
  [ "$new" = "$(cat "$to" 2>/dev/null)" ] && { echo "copy is up to date"; exit 0; }
  echo "copy is out of date; run scripts/sync-human-words.sh" >&2; exit 1
fi
printf '%s\n' "$new" > "$to" && echo "updated $to"
