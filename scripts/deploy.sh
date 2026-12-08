#!/bin/sh
# Copy OpenMove to the tablet and (re)install the services.
#   scripts/deploy.sh             launcher (binary, QML, units) + news
#   scripts/deploy.sh --default   ...and make the launcher the startup screen
#   scripts/deploy.sh qml         only the QML (fast, for app changes)
. "$(dirname "$0")/common.sh"
set -e
cd "$REPO"
if [ "$1" = qml ]; then
  tar czf - -C rmshell qml | rm_ssh 'mkdir -p /home/root/rmshell && tar xzf - -C /home/root/rmshell && systemctl restart rmshell 2>/dev/null; echo "QML updated"'
  exit 0
fi
[ -x rmshell/rmshell ] || { echo "build first: rmshell/build.sh"; exit 1; }
echo "launcher -> $RM_HOST:/home/root/rmshell"
rm_ssh 'mkdir -p /home/root/rmshell /home/root/rmnews'
tar czf - -C rmshell qml units install.sh uninstall.sh etcsync.sh onupdate.sh self-update.sh chromium-run.sh audio-run.sh rmreturn | rm_ssh 'tar xzf - -C /home/root/rmshell'
rm_ssh '[ -f /home/root/rmshell/ai.conf ]' || rm_ssh 'cat > /home/root/rmshell/ai.conf' < rmshell/ai.conf   # the user's edits stay
# the running binary is busy: copy next to it and rename
rm_ssh 'cat > /home/root/rmshell/rmshell.new && chmod +x /home/root/rmshell/rmshell.new && mv /home/root/rmshell/rmshell.new /home/root/rmshell/rmshell' < rmshell/rmshell
# Game Boy emulator (rmgb/build.sh)
if [ -x rmgb/rmgb ]; then
  tar czf - -C rmgb rmgb boot LICENSE-SameBoy.txt | rm_ssh 'G=/home/root/rmshell/gb; T=$(mktemp -d); mkdir -p $G/boot && tar xzf - -C $T && cp $T/boot/* $G/boot/ && cp $T/LICENSE-SameBoy.txt $G/ && cp $T/rmgb $G/rmgb.new && chmod +x $G/rmgb.new && mv $G/rmgb.new $G/rmgb; rm -rf $T'
fi
# NES, Game Gear, text adventures and the comics/PDF helper (their build.sh), each into its own folder
if [ -x rmnes/rmnes ]; then
  tar czf - -C rmnes $(cd rmnes && ls rmnes LICENSE-agnes.txt 2>/dev/null) | rm_ssh 'G=/home/root/rmshell/nes; T=$(mktemp -d); mkdir -p $G && tar xzf - -C $T && for f in $T/*; do cp $f $G/$(basename $f).new && mv $G/$(basename $f).new $G/$(basename $f); done; chmod +x $G/rmnes; rm -rf $T'
fi
if [ -x rmgg/rmgg ]; then
  tar czf - -C rmgg $(cd rmgg && ls rmgg LICENSE-Gearsystem.txt 2>/dev/null) | rm_ssh 'G=/home/root/rmshell/gg; T=$(mktemp -d); mkdir -p $G && tar xzf - -C $T && for f in $T/*; do cp $f $G/$(basename $f).new && mv $G/$(basename $f).new $G/$(basename $f); done; chmod +x $G/rmgg; rm -rf $T'
fi
if [ -x rmif/dfrotz ]; then
  tar czf - -C rmif $(cd rmif && ls dfrotz LICENSE-Frotz.txt 2>/dev/null) | rm_ssh 'G=/home/root/rmshell/if; T=$(mktemp -d); mkdir -p $G && tar xzf - -C $T && for f in $T/*; do cp $f $G/$(basename $f).new && mv $G/$(basename $f).new $G/$(basename $f); done; chmod +x $G/dfrotz; rm -rf $T'
fi
if [ -x rmdoc/rmdoc ]; then
  tar czf - -C rmdoc $(cd rmdoc && ls rmdoc bsdtar mutool LICENSE-libarchive.txt LICENSE-MuPDF.txt 2>/dev/null) | rm_ssh 'G=/home/root/rmshell/rmdoc; T=$(mktemp -d); mkdir -p $G && tar xzf - -C $T && for f in $T/*; do cp $f $G/$(basename $f).new && mv $G/$(basename $f).new $G/$(basename $f); done; chmod +x $G/rmdoc; rm -rf $T'
fi
rm_ssh 'chmod +x /home/root/rmshell/rmdoc/bsdtar /home/root/rmshell/rmdoc/mutool 2>/dev/null; true'
rm_ssh '[ -f /home/root/rmshell/config.json ]' || { [ -f rmshell/config.json ] && rm_ssh 'cat > /home/root/rmshell/config.json' < rmshell/config.json; }
# DejaVu Sans (free licence) has the chess pieces, card suits and symbols the stock fonts lack
if ! rm_ssh '[ -s /home/root/rmshell/fonts/DejaVuSans.ttf ]'; then
  T=$(mktemp -d)
  curl -sL --fail -o "$T/dv.tar.bz2" https://github.com/dejavu-fonts/dejavu-fonts/releases/download/version_2_37/dejavu-fonts-ttf-2.37.tar.bz2
  tar xjf "$T/dv.tar.bz2" -C "$T"
  rm_ssh 'mkdir -p /home/root/rmshell/fonts'
  rm_ssh 'cat > /home/root/rmshell/fonts/DejaVuSans.ttf' < "$T/dejavu-fonts-ttf-2.37/ttf/DejaVuSans.ttf"
  rm_ssh 'cat > /home/root/rmshell/fonts/DejaVu-LICENSE' < "$T/dejavu-fonts-ttf-2.37/LICENSE"
  rm -rf "$T"
fi
rm_ssh "cd /home/root/rmshell && sh install.sh $1"
if [ -x rmnews/rmnews ]; then
  echo "news -> $RM_HOST:/home/root/rmnews"
  tar czf - -C rmnews rmnews units install.sh uninstall.sh feeds | rm_ssh 'tar xzf - -C /home/root/rmnews'
  rm_ssh '[ -f /home/root/rmnews/feeds.conf ]' || rm_ssh 'cat > /home/root/rmnews/feeds.conf' < rmnews/feeds.conf
  rm_ssh 'cd /home/root/rmnews && sh install.sh'
fi
# offline AI runtime and Stockfish: in the release bundle, or built with scripts/build-llama.sh / build-stockfish.sh
if [ -x rmllm/llama-server ]; then
  echo "llama.cpp -> $RM_HOST:/home/root/rmshell/llm"
  rm_ssh 'mkdir -p /home/root/rmshell/llm'
  for b in llama-server llama-bench; do rm_ssh "cat > /home/root/rmshell/llm/$b.new && chmod +x /home/root/rmshell/llm/$b.new && mv /home/root/rmshell/llm/$b.new /home/root/rmshell/llm/$b" < "rmllm/$b"; done
  [ -f rmllm/LICENSE-llama.cpp.txt ] && rm_ssh 'cat > /home/root/rmshell/llm/LICENSE-llama.cpp.txt' < rmllm/LICENSE-llama.cpp.txt
fi
if [ -x stockfish/stockfish ]; then
  echo "Stockfish -> $RM_HOST:/home/root/rmshell/stockfish"
  rm_ssh 'mkdir -p /home/root/rmshell/stockfish'
  rm_ssh 'cat > /home/root/rmshell/stockfish/stockfish.new && chmod +x /home/root/rmshell/stockfish/stockfish.new && mv /home/root/rmshell/stockfish/stockfish.new /home/root/rmshell/stockfish/stockfish' < stockfish/stockfish
  for f in COPYING.txt SOURCE.txt; do [ -f "stockfish/$f" ] && rm_ssh "cat > /home/root/rmshell/stockfish/$f" < "stockfish/$f"; done
fi
echo "done. Optional extras: scripts/fetch-models.sh (offline AI models, ~1.4 GB), scripts/fetch-freedoom.sh (Doom)"
