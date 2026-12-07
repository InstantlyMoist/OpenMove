# Sourced by install.sh and onupdate.sh.
# etc_install <root of an /etc tree>: put OpenMove's systemd units (launcher and news) into it.
D=/home/root/rmshell
N=/home/root/rmnews
UNITS="rmshell.service rmshell-boot.service rmshell-fallback.service rmreturn.service rm-cpu-perf.service rmp2000.service openmove-keep.service"
NEWS_UNITS="rmnews.service rmnews.timer rmnews-resume.service"   # keep in step with rmnews/install.sh

etc_install() {
  S=$1/systemd/system
  mkdir -p $S/xochitl.service.d $S/multi-user.target.wants
  for f in $UNITS; do cp $D/units/$f $S/$f; done
  cp $D/units/xochitl.service.d/rmshell.conf $S/xochitl.service.d/rmshell.conf
  for f in rmreturn rmshell-boot rmp2000 rm-cpu-perf openmove-keep; do
    ln -sf /etc/systemd/system/$f.service $S/multi-user.target.wants/$f.service
  done
  [ -f $N/units/rmnews.timer ] || return 0
  for f in $NEWS_UNITS; do cp $N/units/$f $S/$f; done
  mkdir -p $S/timers.target.wants
  ln -sf /etc/systemd/system/rmnews.timer $S/timers.target.wants/rmnews.timer
  for t in suspend suspend-then-hibernate hibernate hybrid-sleep; do
    mkdir -p $S/$t.target.wants
    ln -sf /etc/systemd/system/rmnews-resume.service $S/$t.target.wants/rmnews-resume.service
  done
}
