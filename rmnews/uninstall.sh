#!/bin/sh
# Remove the news timer and units (the document itself stays; delete it in the UI).
U=b4a3107c-96fe-4562-b1d7-65a7c96844f9
UNITS="rmnews.service rmnews.timer rmnews-resume.service"
systemctl disable --now rmnews.timer rmnews-resume.service 2>/dev/null
mount -o remount,rw /
mkdir -p /tmp/rmroot && mount --bind / /tmp/rmroot
for f in $UNITS; do rm -f /tmp/rmroot/etc/systemd/system/$f /etc/systemd/system/$f; done
rm -f /tmp/rmroot/etc/systemd/system/*.target.wants/rmnews*
sync; umount /tmp/rmroot; mount -o remount,ro / 2>/dev/null || echo "note: / stays writable until the next reboot"
systemctl daemon-reload
echo "rmnews removed"
