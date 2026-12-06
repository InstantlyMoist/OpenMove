#!/bin/sh
# Shared settings for the OpenMove scripts. Override any of these in the environment.
#   RM_HOST   ssh target of the tablet (USB: root@10.11.99.1, or root@<wifi-ip>)
#   BUILD_VM  Lima VM to build in ("none" = build right here, on an aarch64 Linux machine)
RM_HOST=${RM_HOST:-root@10.11.99.1}
BUILD_VM=${BUILD_VM:-rmbuild}
REPO=$(cd "$(dirname "$0")/.." && pwd)
rm_ssh() { ssh -o ConnectTimeout=8 "$RM_HOST" "$@"; }
# run a shell snippet in the build environment, with the repo at $REPO
in_build() {
  if [ "$BUILD_VM" = none ]; then sh -c "$1"; else limactl shell "$BUILD_VM" sh -c "$1"; fi
}
