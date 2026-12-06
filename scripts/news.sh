#!/bin/sh
# Choose news sources for the tablet from the preset packs in rmnews/feeds/.
#   scripts/news.sh                 list the packs
#   scripts/news.sh world tech      install world + tech, then refresh now
#   scripts/news.sh my-feeds.conf   install your own file (Name|URL|max stories per line)
. "$(dirname "$0")/common.sh"
set -e
P="$REPO/rmnews/feeds"
if [ $# -eq 0 ]; then
  echo "Packs (scripts/news.sh <pack> [pack...]):"
  for f in "$P"/*.conf; do printf "  %-8s %s\n" "$(basename "$f" .conf)" "$(head -n 1 "$f" | sed 's/^# *//; s/ *·.*//')"; done
  exit 0
fi
TMP=$(mktemp)
echo "# made by scripts/news.sh: $*" > "$TMP"
for a in "$@"; do
  if [ -f "$a" ]; then f="$a"; elif [ -f "$P/$a.conf" ]; then f="$P/$a.conf"; else echo "unknown pack: $a"; rm -f "$TMP"; exit 1; fi
  grep -v '^#' "$f" | grep '|' >> "$TMP"
done
awk -F'|' '!seen[$2]++' "$TMP" > "$TMP.u"   # drop duplicate URLs
echo "$(grep -c '|' "$TMP.u") feeds -> $RM_HOST:/home/root/rmnews/feeds.conf"
rm_ssh 'cat > /home/root/rmnews/feeds.conf && systemctl start rmnews.service && echo "refreshed"' < "$TMP.u"
rm -f "$TMP" "$TMP.u"
