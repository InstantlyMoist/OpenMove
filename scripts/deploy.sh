#!/bin/sh
# Copy OpenMove to the tablet and (re)install the services.
#   scripts/deploy.sh             launcher (binary, QML, units) + news
#   scripts/deploy.sh --default   ...and make the launcher the startup screen
#   scripts/deploy.sh qml         only the QML (fast, for app changes)
. "$(dirname "$0")/common.sh"
set -e
cd "$REPO"
if [ "$1" = qml ]; then
  tar czf - -C rmshell qml | rm_ssh 'mkdir -p /home/root/rmshell && tar xzf - -C /home/root/rmshell && systemctl restart rmshell 2>/dev/null; echo "QML updated"'
  exit 0
fi
[ -x rmshell/rmshell ] || { echo "build first: rmshell/build.sh"; exit 1; }
echo "launcher -> $RM_HOST:/home/root/rmshell"
rm_ssh 'mkdir -p /home/root/rmshell /home/root/rmnews'
tar czf - -C rmshell qml units install.sh uninstall.sh etcsync.sh onupdate.sh rmreturn ai.conf | rm_ssh 'tar xzf - -C /home/root/rmshell'
# the running binary is busy: copy next to it and rename
rm_ssh 'cat > /home/root/rmshell/rmshell.new && chmod +x /home/root/rmshell/rmshell.new && mv /home/root/rmshell/rmshell.new /home/root/rmshell/rmshell' < rmshell/rmshell
[ -f rmshell/config.json ] && rm_ssh 'cat > /home/root/rmshell/config.json' < rmshell/config.json
# DejaVu Sans (free licence) has the chess pieces, card suits and symbols the stock fonts lack
if ! rm_ssh '[ -s /home/root/rmshell/fonts/DejaVuSans.ttf ]'; then
  T=$(mktemp -d)
  curl -sL --fail -o "$T/dv.tar.bz2" https://github.com/dejavu-fonts/dejavu-fonts/releases/download/version_2_37/dejavu-fonts-ttf-2.37.tar.bz2
  tar xjf "$T/dv.tar.bz2" -C "$T"
  rm_ssh 'mkdir -p /home/root/rmshell/fonts'
  rm_ssh 'cat > /home/root/rmshell/fonts/DejaVuSans.ttf' < "$T/dejavu-fonts-ttf-2.37/ttf/DejaVuSans.ttf"
  rm_ssh 'cat > /home/root/rmshell/fonts/DejaVu-LICENSE' < "$T/dejavu-fonts-ttf-2.37/LICENSE"
  rm -rf "$T"
fi
rm_ssh "cd /home/root/rmshell && sh install.sh $1"
if [ -x rmnews/rmnews ]; then
  echo "news -> $RM_HOST:/home/root/rmnews"
  tar czf - -C rmnews rmnews units install.sh uninstall.sh feeds | rm_ssh 'tar xzf - -C /home/root/rmnews'
  rm_ssh '[ -f /home/root/rmnews/feeds.conf ]' || rm_ssh 'cat > /home/root/rmnews/feeds.conf' < rmnews/feeds.conf
  rm_ssh 'cd /home/root/rmnews && sh install.sh'
fi
echo "done. Optional extras: scripts/fetch-freedoom.sh (Doom); offline AI and Stockfish: see docs/install.md"
