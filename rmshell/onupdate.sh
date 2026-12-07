#!/bin/sh
# Run by openmove-keep.service at shutdown. If an OS update has been installed (it sits on
# the other system partition until the reboot switches to it), copy OpenMove's units into
# that partition's /etc, so the launcher is still there after the update.
[ -e /etc/systemd/system/openmove-keep.service ] || exit 0   # uninstalled
[ "$(cat /sys/devices/platform/lpgpr/swu_status 2>/dev/null)" = 1 ] || exit 0
P=$(rootdev --inactive 2>/dev/null)
[ -b "$P" ] || exit 0
. /home/root/rmshell/etcsync.sh
M=/run/openmove-newroot
mkdir -p $M
mount -t ext4 -o rw "$P" $M || { echo "openmove: cannot mount $P"; exit 0; }
if [ -x $M/usr/bin/xochitl ] && [ -d $M/etc/systemd/system ]; then
  etc_install $M/etc && echo "openmove: services copied into the updated system on $P"
  sync
else
  echo "openmove: $P does not look like a reMarkable system, left alone"
fi
umount $M; rmdir $M
exit 0
