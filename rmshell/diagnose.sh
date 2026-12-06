#!/bin/sh
# What limits UI speed on stock reMarkable OS? (read-only)
echo "== cpufreq"; for p in /sys/devices/system/cpu/cpufreq/policy*; do echo "$p: gov=$(cat $p/scaling_governor) cur=$(cat $p/scaling_cur_freq) avail=[$(cat $p/scaling_available_governors)] freqs=[$(cat $p/scaling_available_frequencies 2>/dev/null)]"; done
echo "== engine starvation warnings (xochitl, this boot)"; journalctl -b -u xochitl --no-pager -o cat | grep -c "fallen behind"
echo "== xochitl threads by scheduling class"; P=$(pidof xochitl); ps -L -o cls,rtprio,ni,comm -p $P | sort | uniq -c
echo "== CPU over 10 s at idle"; top -b -n2 -d10 | awk '/^top -/{n++} n==2' | sed -n '3p;7,16p'
echo "== memory"; free -m
echo "== running services"; systemctl list-units --type=service --state=running --no-legend --no-pager | awk '{print $1}' | tr '\n' ' '; echo
