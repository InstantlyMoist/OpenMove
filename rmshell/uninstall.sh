#!/bin/sh
# Remove rmshell and give the screen back to xochitl permanently.
UNITS="rmshell.service rmshell-boot.service rmshell-fallback.service rmreturn.service rm-cpu-perf.service rmp2000.service openmove-keep.service rmshell-watch.service"
rm -f /home/root/rmshell/enabled /home/root/openmove-repair.sh
mkdir -p /run/rmshell && touch /run/rmshell/allow-xochitl
rm -f /etc/systemd/system/openmove-keep.service   # first: stopping it must not copy units into a staged update
systemctl stop openmove-keep.service rmp2000.service rmreturn.service rmshell.service 2>/dev/null
remove_from() {
  for f in $UNITS; do rm -f $1/systemd/system/$f; done
  W=$1/systemd/system/multi-user.target.wants
  rm -f $W/rmp2000.service $W/rm-cpu-perf.service $W/rmreturn.service $W/rmshell-boot.service $W/openmove-keep.service
  rm -rf $1/systemd/system/xochitl.service.d/rmshell.conf
}
remove_from /etc
mount -o remount,rw /; mkdir -p /tmp/rmroot && mount --bind / /tmp/rmroot
remove_from /tmp/rmroot/etc
sync; umount /tmp/rmroot; mount -o remount,ro / 2>/dev/null || echo "note: / stays writable until the next reboot"
systemctl daemon-reload
systemctl start xochitl.service
echo "rmshell removed"
