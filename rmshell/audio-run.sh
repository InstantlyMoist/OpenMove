#!/bin/sh
# Bluetooth audio (A2DP) from the audio rootfs (see scripts/build-audio-rootfs.sh). The tablet has no sound card;
# bluealsa runs in a chroot, talks to the tablet's own bluetoothd over the host system D-Bus (/run/dbus is
# bind-mounted) and the "bluealsa" ALSA device streams to the most recently connected headphones/speaker.
#   audio-run.sh start            start bluealsa (systemd unit openmove-audio when systemd-run exists, else in the background)
#   audio-run.sh daemon           run bluealsa in the foreground (what the unit runs); mounts are removed when it ends
#   audio-run.sh stop             stop bluealsa, remove the mounts and the D-Bus policy
#   audio-run.sh status           is bluealsa on the bus, which A2DP sinks are connected
#   audio-run.sh play <file>      play a WAV (any rate/format aplay reads) or an MP3
#   audio-run.sh say <text>...    speak text with espeak-ng (voice: OM_AUDIO_VOICE, default en; speed OM_AUDIO_SPEED wpm)
#   audio-run.sh remote           mpg123 in remote-control mode on stdin/stdout (the launcher's music player and radio):
#                                 files from the music folder as /music/<name>, http(s) streams directly
#   audio-run.sh pcm              play raw 48 kHz stereo S16_LE from stdin (the Game Boy emulator's sound)
#   audio-run.sh --cleanup        remove leftover mounts
# play and say need bluealsa running and a connected A2DP sink; they exit 3 with a message when there is none.
# Pair a sink once with bluetoothctl (scan on / pair XX:.. / trust XX:.. / connect XX:..); after a start, connect it again.
# Outside $OM_AUDIO (default /home/root/rmshell/audio) the only change is the D-Bus policy file
# /etc/dbus-1/system.d/org.bluealsa.conf (on the volatile /etc overlay, gone at reboot) that lets root own org.bluealsa.
# Environment: OM_AUDIO (install folder), OM_AUDIO_CODECS (extra A2DP codecs, e.g. "aptX LDAC"; SBC is always on)
D=${OM_AUDIO:-/home/root/rmshell/audio}
R=$D/rootfs
MUSIC=${OM_MUSIC:-/home/root/rmshell/music}
POLICY=/etc/dbus-1/system.d/org.bluealsa.conf
UNIT=openmove-audio
PIDF=/run/openmove-audio.pid

cleanup() {
  for m in dev sys proc tmp run/dbus music etc/resolv.conf; do
    umount "$R/$m" 2>/dev/null || umount -l "$R/$m" 2>/dev/null
  done
}
reload_dbus() {
  dbus-send --system --type=method_call --dest=org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.ReloadConfig 2>/dev/null
}
on_bus() {
  dbus-send --system --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus \
    org.freedesktop.DBus.NameHasOwner string:org.bluealsa 2>/dev/null | grep -q 'boolean true'
}
inch() { chroot "$R" /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin HOME=/tmp LC_ALL=C.UTF-8 "$@"; }
# the A2DP sink PCMs bluealsa has (one per connected headphones/speaker)
sinks() { inch /usr/bin/bluealsa-cli list-pcms 2>/dev/null | grep '/a2dpsrc/sink$'; }
# All sound goes to "omout": ALSA converts it to the rate the headphones agreed on when they connected.
# Playing straight to "bluealsa" at another rate (MP3s are 44.1 kHz, espeak 22 kHz, most headphones 48 kHz)
# makes bluealsa ask the headphones to switch codec settings mid-connection; many (Sony WF-1000XM6) refuse,
# and the audio channel closes.
outconf() {
  p=$(sinks | head -n 1)
  rate=$([ -n "$p" ] && inch /usr/bin/bluealsa-cli info "$p" 2>/dev/null | sed -n 's/^Sampling: \([0-9]*\).*/\1/p')
  printf 'pcm.omout {\n type plug\n slave { pcm "bluealsa" rate %s channels 2 format S16_LE }\n}\n' "${rate:-48000}" > "$R/tmp/.asoundrc"
}
need_sink() {
  [ -d "$R/run/dbus" ] && [ -S "$R/run/dbus/system_bus_socket" ] && on_bus ||
    { echo "audio-run: bluealsa is not running (audio-run.sh start)" >&2; exit 3; }
  [ -n "$(sinks)" ] ||
    { echo "audio-run: no Bluetooth headphones or speaker connected (pair one, then: bluetoothctl connect XX:XX:XX:XX:XX:XX)" >&2; exit 3; }
}

case "$1" in
--cleanup) cleanup; exit 0 ;;

daemon)
  [ -x "$R/usr/bin/bluealsa" ] || { echo "audio-run: no bluealsa in $R" >&2; exit 1; }
  on_bus && { echo "audio-run: org.bluealsa is already owned (bluealsa running?)" >&2; exit 1; }
  cleanup
  mkdir -p "$R/proc" "$R/sys" "$R/dev" "$R/tmp" "$R/run/dbus"
  mount --bind /proc "$R/proc" &&
  mount --bind /sys "$R/sys" &&
  mount --bind /dev "$R/dev" &&
  mount -t tmpfs -o size=16m tmpfs "$R/tmp" &&
  mount --bind /run/dbus "$R/run/dbus" || { echo "audio-run: mount failed" >&2; cleanup; exit 1; }
  # the music folder (read-only) and DNS for internet radio
  mkdir -p "$MUSIC" "$R/music" && mount --bind "$MUSIC" "$R/music" && mount -o remount,bind,ro "$R/music" 2>/dev/null
  touch "$R/etc/resolv.conf" 2>/dev/null; mount --bind /etc/resolv.conf "$R/etc/resolv.conf" 2>/dev/null
  # root may own org.bluealsa on the host bus: the policy shipped with bluez-alsa, written to the volatile /etc
  cp "$R/usr/share/dbus-1/system.d/bluealsa.conf" "$POLICY" && reload_dbus ||
    { echo "audio-run: cannot install $POLICY" >&2; cleanup; exit 1; }
  C=
  for c in $OM_AUDIO_CODECS; do C="$C -c $c"; done
  CHILD=
  trap '[ -n "$CHILD" ] && kill "$CHILD" 2>/dev/null; [ -n "$CHILD" ] && wait "$CHILD"; cleanup; exit 0' TERM INT HUP
  trap cleanup EXIT
  inch /usr/bin/bluealsa -p a2dp-source -i hci0 --loglevel=info $C &
  CHILD=$!
  echo $$ > "$PIDF"
  wait $CHILD
  rc=$?
  rm -f "$PIDF"
  cleanup
  exit $rc ;;

start)
  on_bus && { echo "audio-run: already running"; exit 0; }
  if command -v systemd-run >/dev/null; then
    systemctl reset-failed "$UNIT" 2>/dev/null
    systemd-run --unit="$UNIT" --collect -p MemoryMax=150M --nice=-5 \
      -E OM_AUDIO="$D" -E OM_AUDIO_CODECS="$OM_AUDIO_CODECS" -E OM_MUSIC="$MUSIC" "$(readlink -f "$0")" daemon >/dev/null || exit 1
  else
    "$0" daemon >/dev/null 2>&1 &
  fi
  i=0
  while [ $i -lt 50 ]; do on_bus && { echo "audio-run: bluealsa started"; exit 0; }; sleep 0.2; i=$((i + 1)); done
  echo "audio-run: bluealsa did not appear on the bus (journalctl -u $UNIT)" >&2; exit 1 ;;

stop)
  if systemctl is-active -q "$UNIT" 2>/dev/null; then systemctl stop "$UNIT"
  elif [ -f "$PIDF" ]; then kill "$(cat "$PIDF")" 2>/dev/null; sleep 1
  fi
  cleanup
  rm -f "$POLICY" && reload_dbus
  exit 0 ;;

status)
  if on_bus; then echo "bluealsa: running"; else echo "bluealsa: stopped"; exit 1; fi
  S=$(sinks)
  if [ -n "$S" ]; then echo "connected A2DP sinks:"; echo "$S" | sed 's|.*/dev_\([0-9A-F_]*\)/.*|  \1|; s|_|:|g'
  else echo "no A2DP sink connected"; fi
  exit 0 ;;

play)
  F=$2
  [ -n "$F" ] && [ -f "$F" ] || { echo "usage: audio-run.sh play <file.wav|file.mp3>" >&2; exit 2; }
  need_sink
  F=$(readlink -f "$F")
  # the file is outside the chroot: feed it through stdin
  case "$F" in
  *.mp3|*.MP3) outconf; inch /usr/bin/mpg123 -q -o alsa -a omout - < "$F" ;;
  *) outconf; inch /usr/bin/aplay -q -D omout < "$F" ;;
  esac ;;

pcm)
  need_sink
  outconf
  exec chroot "$R" /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin HOME=/tmp LC_ALL=C.UTF-8 \
    /usr/bin/aplay -q -D omout -t raw -f S16_LE -r 48000 -c 2 ;;

remote)
  # no need_sink here: the player stays up between songs; a missing sink shows as an @E line when a song starts
  [ -d "$R/run/dbus" ] && [ -S "$R/run/dbus/system_bus_socket" ] && on_bus ||
    { echo "@E audio-run: bluealsa is not running"; exit 3; }
  outconf
  exec chroot "$R" /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin HOME=/tmp LC_ALL=C.UTF-8 \
    /usr/bin/mpg123 -R --network auto -o alsa -a omout --resync-limit -1 ;;

say)
  shift
  [ -n "$*" ] || { echo "usage: audio-run.sh say <text>" >&2; exit 2; }
  need_sink
  # text on stdin, so a leading "-" is never taken for an option
  outconf
  printf '%s\n' "$*" | inch /usr/bin/espeak-ng -v "${OM_AUDIO_VOICE:-en}" -s "${OM_AUDIO_SPEED:-160}" --stdout |
    inch /usr/bin/aplay -q -D omout ;;

*)
  sed -n '2,/^D=/p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2 ;;
esac
