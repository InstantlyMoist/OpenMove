#!/bin/sh
# Install the rmshell launcher on reMarkable OS. Safe to re-run (needed after an
# OS update, which replaces the system partition and its /etc).
#   sh install.sh            install; reMarkable home stays the startup screen
#   sh install.sh --default  also make the launcher the startup screen
set -e
D=/home/root/rmshell
cd $D
chmod +x rmshell rmreturn onupdate.sh
. $D/etcsync.sh

# environment the epaper QPA needs: copy it from the running xochitl if we can
if P=$(pidof xochitl 2>/dev/null) && [ -n "$P" ]; then
  tr '\0' '\n' < /proc/$P/environ | grep -E '^(LANG|LC_)' > env.lang || true
  if [ -s env.lang ]; then   # replace only the language lines: TZ (from Settings) stays
    { grep -vE '^(LANG|LC_)' env 2>/dev/null; cat env.lang; } > env.new && mv env.new env
  fi
  rm -f env.lang env.new
fi

# /etc is a tmpfs-backed overlay: write the live copy and the real one underneath
etc_install /etc
if root_verity; then
  echo "note: this OS protects its system partition (dm-verity), so the services are gone after a reboot."
  echo "      After each reboot run: sh /home/root/openmove-repair.sh"
elif mount -o remount,rw / 2>/dev/null; then
  mkdir -p /tmp/rmroot && mount --bind / /tmp/rmroot
  etc_install /tmp/rmroot/etc
  sync; umount /tmp/rmroot; mount -o remount,ro / 2>/dev/null || echo "note: / stays writable until the next reboot"
else
  echo "note: couldn't make the system partition writable, so the services are gone after a reboot."
  echo "      After each reboot run: sh /home/root/openmove-repair.sh"
fi

# one-line repair after a failed update (only /home survives): sh /home/root/openmove-repair.sh
printf '#!/bin/sh\nsh /home/root/rmshell/install.sh\n[ -f /home/root/rmnews/install.sh ] && sh /home/root/rmnews/install.sh\n' > /home/root/openmove-repair.sh

systemctl daemon-reload
systemctl restart rmreturn.service rmp2000.service
systemctl start rm-cpu-perf.service openmove-keep.service
[ "$1" = "--default" ] && touch $D/enabled
echo "rmshell installed. Start it: systemctl start rmshell   (three-finger hold in reMarkable also works)"
[ -e $D/enabled ] && echo "launcher is the startup screen" || echo "reMarkable home is the startup screen (sh install.sh --default to change)"
