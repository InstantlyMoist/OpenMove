#!/bin/sh
# Render every page/app of the launcher to PNG on the tablet, offscreen (nothing appears on the e-ink screen,
# the running rmshell service is not touched), and copy the PNGs back as one tar stream.
#   scripts/shoot-all.sh <local-folder> [page ...]      (default: every page)
# Uses a private copy of rmshell + qml built in this checkout (build first: SYSROOT=system rmshell/build.sh).
# RMSHELL_SHOT_DELAY (ms, default 700) is how long each page gets to settle before the grab.
# RMSHELL_HOME / RMNEWS_HOME (folders on the tablet) render with other data, e.g. a demo folder for public screenshots.
# RMSHELL_THEME=<id> renders the home screen and Apps page in that theme (rmshell/qml/Themes.js).
. "$(dirname "$0")/common.sh"
OUT=${1:?usage: shoot-all.sh <local-folder> [page ...]}; shift
Q="$REPO/rmshell/qml"
mkdir -p "$OUT"
if [ $# -gt 0 ]; then PAGES="$*"; else
  NTABS=$(grep -cE '^        \["[A-Za-z ]+", \[$' "$Q/Main.qml")
  PAGES="home home#quick news notes weather calendar sudoku editor timer calc system sleep reader#demo p2000"
  i=0; while [ $i -lt "$NTABS" ]; do PAGES="$PAGES apps#$i"; i=$((i+1)); done
  for c in Home Power Region Apps Input News AI Data; do PAGES="$PAGES app:Settings#$c"; done
  for a in $(grep -oE '"app:[A-Za-z0-9]+"' "$Q/Main.qml" | tr -d '"' | sort -u | grep -v '^app:Doom$'); do   # Doom opens the real framebuffer
    PAGES="$PAGES $a"
    [ -f "$Q/rules/${a#app:}.qml" ] && PAGES="$PAGES $a#rules"
  done
fi
echo "$PAGES" | wc -w | sed 's/$/ pages/'
TD=/tmp/w_shots_${SHOT_TAG:-$$}   # per run, so parallel runs don't collide
tar czf - -C "$REPO/rmshell" qml rmshell | rm_ssh "rm -rf $TD && mkdir $TD && cd $TD && tar xzf -"
# page names go to the tablet on stdin, one per line; the loop writes $TD/png/<name>.png
echo "$PAGES" | tr ' ' '\n' | rm_ssh 'cd '"$TD"' && mkdir -p png && while read p; do
  [ -n "$p" ] || continue
  f=$(echo "$p" | tr ":#" "__")
  RMSHELL_THEME="'"${RMSHELL_THEME:-}"'" RMSHELL_HOME="'"${RMSHELL_HOME:-/home/root/rmshell}"'" RMNEWS_HOME="'"${RMNEWS_HOME:-/home/root/rmnews}"'" RMSHELL_PAGE="$p" RMSHELL_SHOT="'"$TD"'/png/$f.png" RMSHELL_SHOT_DELAY="'"${RMSHELL_SHOT_DELAY:-700}"'" \
  QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software RMSHELL_QML='"$TD"'/qml/Main.qml \
  timeout 20 ./rmshell </dev/null 2>'"$TD"'/png/$f.log >/dev/null
  grep -E "qml:[0-9]+|\.js:[0-9]+|failed" '"$TD"'/png/$f.log | sed "s|^|$p: |"
done'
rm_ssh "cd $TD/png && tar cf - *" | tar xf - -C "$OUT"
rm_ssh "rm -rf $TD"
echo "done: $(ls "$OUT"/*.png | wc -l) png in $OUT (stderr logs: $OUT/*.log)"
