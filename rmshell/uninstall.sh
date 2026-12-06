#!/bin/sh
# Remove rmshell and give the screen back to xochitl permanently.
UNITS="rmshell.service rmshell-boot.service rmshell-fallback.service rmreturn.service rm-cpu-perf.service rmp2000.service"
rm -f /home/root/rmshell/enabled
mkdir -p /run/rmshell && touch /run/rmshell/allow-xochitl
systemctl stop rmp2000.service rmreturn.service rmshell.service 2>/dev/null
remove_from() {
  for f in $UNITS; do rm -f $1/systemd/system/$f; done
  rm -f $1/systemd/system/multi-user.target.wants/rmp2000.service $1/systemd/system/multi-user.target.wants/rm-cpu-perf.service $1/systemd/system/multi-user.target.wants/rmreturn.service $1/systemd/system/multi-user.target.wants/rmshell-boot.service
  rm -rf $1/systemd/system/xochitl.service.d/rmshell.conf
}
remove_from /etc
mount -o remount,rw /; mkdir -p /tmp/rmroot && mount --bind / /tmp/rmroot
remove_from /tmp/rmroot/etc
sync; umount /tmp/rmroot; mount -o remount,ro / 2>/dev/null || echo "note: / stays writable until the next reboot"
systemctl daemon-reload
systemctl start xochitl.service
echo "rmshell removed"
