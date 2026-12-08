#!/bin/sh
# Install "The Daily Move" news document on reMarkable OS. Safe to re-run
# (e.g. after an OS update, which replaces the system partition and its /etc).
set -e
D=/home/root/rmnews
X=/home/root/.local/share/remarkable/xochitl
U=b4a3107c-96fe-4562-b1d7-65a7c96844f9
UNITS="rmnews.service rmnews.timer rmnews-resume.service"
cd $D

# 1. the document (created once; xochitl fills in the rest when first opened)
NEW=0
if [ ! -f $X/$U.metadata ]; then
  NOW=$(date +%s)000
  cat > $X/$U.metadata <<META
{
    "createdTime": "$NOW",
    "lastModified": "$NOW",
    "lastOpened": "0",
    "lastOpenedPage": 0,
    "new": false,
    "parent": "",
    "pinned": true,
    "source": "",
    "type": "DocumentType",
    "visibleName": "The Daily Move"
}
META
  printf '{\n    "fileType": "pdf"\n}\n' > $X/$U.content
  NEW=1
fi
./rmnews feeds.conf $X/$U.pdf || [ -f $X/$U.pdf ]

# 2. systemd units: /etc is a tmpfs-backed overlay, so also write them into the
#    real /etc on the system partition so they survive reboots
verity() {   # dm-verity system partition: writing to it would stop it from booting
  grep -qE 'dm-mod\.create|verity' /proc/cmdline 2>/dev/null && return 0
  case "$(awk '$2=="/" {print $1; exit}' /proc/mounts)" in /dev/dm-*|/dev/mapper/*) return 0 ;; esac
  return 1
}
put_units() {   # put_units <root of an /etc tree>
  S=$1/systemd/system
  for f in $UNITS; do cp units/$f $S/$f; done
  mkdir -p $S/timers.target.wants
  ln -sf /etc/systemd/system/rmnews.timer $S/timers.target.wants/rmnews.timer
  for t in suspend suspend-then-hibernate hibernate hybrid-sleep; do
    mkdir -p $S/$t.target.wants
    ln -sf /etc/systemd/system/rmnews-resume.service $S/$t.target.wants/rmnews-resume.service
  done
}
put_units /etc
if ! verity && mount -o remount,rw / 2>/dev/null; then
  mkdir -p /tmp/rmroot
  mount --bind / /tmp/rmroot
  put_units /tmp/rmroot/etc
  sync
  umount /tmp/rmroot
  mount -o remount,ro / 2>/dev/null || echo "note: / stays writable until the next reboot"
else
  echo "note: the system partition can't be written, so the news service is gone after a reboot (run this again then)"
fi
systemctl daemon-reload
systemctl enable rmnews.timer rmnews-resume.service >/dev/null 2>&1 || true
systemctl start rmnews.timer

# 3. a new document only shows up in the library after xochitl restarts
if [ $NEW = 1 ] && systemctl -q is-active xochitl; then systemctl restart xochitl; fi
echo "installed: 'The Daily Move' (refreshes hourly and on wake-up)"
