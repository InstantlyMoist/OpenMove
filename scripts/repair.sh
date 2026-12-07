#!/bin/sh
# After a reMarkable OS update that removed OpenMove's services: reinstall them from /home
# (nothing is copied; the files on the tablet are used). Run with the tablet on USB.
. "$(dirname "$0")/common.sh"
rm_ssh 'sh /home/root/rmshell/install.sh; [ -f /home/root/rmnews/install.sh ] && sh /home/root/rmnews/install.sh'
