#!/bin/sh
# Install an OpenMove release on the tablet itself. Run by the launcher's "Check for updates"
# (Settings > Data & about) from the freshly unpacked bundle, or by hand:
#   sh self-update.sh             install the bundle this script sits in (<bundle>/rmshell/self-update.sh)
#   sh self-update.sh --default   same, and make OpenMove the startup screen (a first install from Windows: docs/install-windows.md)
#   sh self-update.sh --rollback  go back to the previous version kept in /home/root/rmshell/rollback
# A first install (nothing in /home/root/rmshell yet) also sets up the news service.
# Your own files are never touched: config.json, env, data/, p2000.conf, news feeds.conf, fonts, models.
# ai.conf is only created when missing.
# Testing: OM_ROOT=/some/dir works on that instead of /home/root; OM_NOSERVICE=1 skips install.sh and systemctl.
OM=${OM_ROOT:-/home/root}
D=$OM/rmshell
N=$OM/rmnews
LOG=$D/self-update.log
mkdir -p "$D"

say() { echo "self-update: $*"; }

put() {   # put <src> <dst>: copy under a temp name, then rename (safe for a running binary)
  cp -p "$1" "$2.new" && mv "$2.new" "$2"
}
swap_dir() {   # swap_dir <src> <dst>: copy next to it, then two renames
  rm -rf "$2.new" "$2.old"
  cp -r "$1" "$2.new"
  [ -e "$2" ] && mv "$2" "$2.old"
  mv "$2.new" "$2"
  rm -rf "$2.old"
}

snapshot() {   # keep what is installed now as rollback/
  [ -x "$D/rmshell" ] || return 0
  rm -rf "$D/rollback.tmp"; mkdir -p "$D/rollback.tmp"
  for f in rmshell rmreturn install.sh uninstall.sh self-update.sh etcsync.sh onupdate.sh chromium-run.sh audio-run.sh version; do
    [ -f "$D/$f" ] && cp -p "$D/$f" "$D/rollback.tmp/$f"
  done
  [ -d "$D/qml" ] && cp -r "$D/qml" "$D/rollback.tmp/qml"
  [ -d "$D/units" ] && cp -r "$D/units" "$D/rollback.tmp/units"
  rm -rf "$D/rollback"; mv "$D/rollback.tmp" "$D/rollback"
}

install_rmshell() {   # $1 = a directory laid out like the bundle's rmshell/
  S=$1
  if [ ! -f "$S/rmshell" ] || [ ! -d "$S/qml" ]; then say "$S has no rmshell binary or qml: nothing changed"; return 1; fi
  put "$S/rmshell" "$D/rmshell"; chmod +x "$D/rmshell"
  [ -f "$S/rmreturn" ] && { put "$S/rmreturn" "$D/rmreturn"; chmod +x "$D/rmreturn"; }
  swap_dir "$S/qml" "$D/qml"
  [ -d "$S/units" ] && swap_dir "$S/units" "$D/units"
  for f in install.sh uninstall.sh self-update.sh etcsync.sh onupdate.sh chromium-run.sh audio-run.sh version; do [ -f "$S/$f" ] && put "$S/$f" "$D/$f"; done
  # offline AI runtime and Stockfish, when the release has them (next to rmshell/ in the bundle)
  if [ -x "$S/../rmllm/llama-server" ]; then
    mkdir -p "$D/llm"
    for f in llama-server llama-bench LICENSE-llama.cpp.txt; do [ -f "$S/../rmllm/$f" ] && put "$S/../rmllm/$f" "$D/llm/$f"; done
  fi
  if [ -x "$S/../stockfish/stockfish" ]; then
    mkdir -p "$D/stockfish"
    for f in stockfish COPYING.txt SOURCE.txt; do [ -f "$S/../stockfish/$f" ] && put "$S/../stockfish/$f" "$D/stockfish/$f"; done
  fi
  # Game Boy emulator (SameBoy core) and its open-source boot ROMs; games and saves in $D/gb/roms, $D/gb/saves stay
  if [ -x "$S/../rmgb/rmgb" ]; then
    mkdir -p "$D/gb/boot"
    put "$S/../rmgb/rmgb" "$D/gb/rmgb"; chmod +x "$D/gb/rmgb"
    for f in dmg_boot.bin cgb_boot.bin; do [ -f "$S/../rmgb/boot/$f" ] && put "$S/../rmgb/boot/$f" "$D/gb/boot/$f"; done
    [ -f "$S/../rmgb/LICENSE-SameBoy.txt" ] && put "$S/../rmgb/LICENSE-SameBoy.txt" "$D/gb/LICENSE-SameBoy.txt"
  fi
  # NES, Game Gear, text adventures (Frotz) and the comics/PDF page helper: binaries + licences; user files stay
  if [ -x "$S/../rmnes/rmnes" ]; then
    mkdir -p "$D/nes"
    for f in rmnes LICENSE-agnes.txt; do [ -f "$S/../rmnes/$f" ] && put "$S/../rmnes/$f" "$D/nes/$f"; done
    chmod +x "$D/nes/rmnes"
  fi
  if [ -x "$S/../rmgg/rmgg" ]; then
    mkdir -p "$D/gg"
    for f in rmgg LICENSE-Gearsystem.txt; do [ -f "$S/../rmgg/$f" ] && put "$S/../rmgg/$f" "$D/gg/$f"; done
    chmod +x "$D/gg/rmgg"
  fi
  if [ -x "$S/../rmif/dfrotz" ]; then
    mkdir -p "$D/if"
    for f in dfrotz LICENSE-Frotz.txt; do [ -f "$S/../rmif/$f" ] && put "$S/../rmif/$f" "$D/if/$f"; done
    chmod +x "$D/if/dfrotz"
  fi
  if [ -x "$S/../rmdoc/rmdoc" ]; then
    mkdir -p "$D/rmdoc"
    for f in rmdoc bsdtar mutool LICENSE-libarchive.txt LICENSE-MuPDF.txt; do [ -f "$S/../rmdoc/$f" ] && put "$S/../rmdoc/$f" "$D/rmdoc/$f"; done
    chmod +x "$D/rmdoc/rmdoc"
  fi
  [ -f "$D/rmdoc/bsdtar" ] && chmod +x "$D/rmdoc/bsdtar" "$D/rmdoc/mutool" 2>/dev/null
  # DejaVu Sans (free licence): chess pieces, card suits and symbols the stock fonts lack
  if [ ! -s "$D/fonts/DejaVuSans.ttf" ] && [ -f "$S/../fonts/DejaVuSans.ttf" ]; then
    mkdir -p "$D/fonts"; cp "$S/../fonts/DejaVuSans.ttf" "$D/fonts/"; cp "$S/../fonts/DejaVu-LICENSE" "$D/fonts/" 2>/dev/null
  fi
  # user-editable: only create when missing
  if [ ! -f "$D/ai.conf" ] && [ -f "$S/ai.conf" ]; then cp "$S/ai.conf" "$D/ai.conf"; fi
  return 0
}

install_rmnews() {   # $1 = the bundle's rmnews/; only when news is installed already
  S=$1
  [ -d "$N" ] && [ -f "$S/rmnews" ] || return 0
  put "$S/rmnews" "$N/rmnews"; chmod +x "$N/rmnews"
  [ -d "$S/units" ] && swap_dir "$S/units" "$N/units"
  [ -d "$S/feeds" ] && swap_dir "$S/feeds" "$N/feeds"
  for f in install.sh uninstall.sh; do [ -f "$S/$f" ] && put "$S/$f" "$N/$f"; done
  if [ ! -f "$N/feeds.conf" ] && [ -f "$S/feeds.conf" ]; then cp "$S/feeds.conf" "$N/feeds.conf"; fi
  [ -n "$OM_NOSERVICE" ] || (cd "$N" && sh install.sh) || say "news install.sh failed (the rmnews files are updated)"
}

main() {
  WAS_RUNNING=; systemctl -q is-active rmshell.service 2>/dev/null && WAS_RUNNING=1
  if [ "$1" = "--rollback" ]; then
    [ -f "$D/rollback/rmshell" ] || { say "no previous version kept in $D/rollback"; return 1; }
    say "rolling back to $(cat "$D/rollback/version" 2>/dev/null || echo the previous version)"
    # install from a copy, never from the folder being replaced
    rm -rf "$D/rollback.src"; cp -r "$D/rollback" "$D/rollback.src"
    install_rmshell "$D/rollback.src" || return 1
    rm -rf "$D/rollback.src"
  else
    HERE=$(cd "$(dirname "$0")" && pwd)       # <bundle>/rmshell
    B=$(dirname "$HERE")
    [ -f "$HERE/rmshell" ] || { say "run this from an unpacked OpenMove release"; return 1; }
    cp "$B/VERSION" "$HERE/version" 2>/dev/null || true
    say "installing $(cat "$B/VERSION" 2>/dev/null)"
    FRESH=; [ -x "$D/rmshell" ] || FRESH=1
    mkdir -p "$D"
    snapshot
    install_rmshell "$HERE" || return 1
    [ -n "$FRESH" ] && mkdir -p "$N"            # first install: news too
    install_rmnews "$B/rmnews"
  fi
  if [ -z "$OM_NOSERVICE" ]; then
    # keep the startup-screen choice
    ARG=; [ -e "$D/enabled" ] || [ "$1" = "--default" ] && ARG=--default
    (cd "$D" && sh install.sh $ARG) || say "install.sh failed"
  fi
  sync
  say "done"
  # the unpacked release (this script sits in it) is not needed any more
  case "$0" in */update/*) rm -rf "$D/update";; esac
  # only take the screen back if the launcher was running or is the startup screen
  if [ -z "$OM_NOSERVICE" ] && { [ -n "$WAS_RUNNING" ] || [ -e "$D/enabled" ]; }; then systemctl --no-block restart rmshell.service; fi
  return 0
}

main "$@" >> "$LOG" 2>&1 </dev/null
rc=$?
tail -n 3 "$LOG"
exit $rc
