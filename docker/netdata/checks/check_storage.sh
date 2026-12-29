#!/bin/sh
# Nagios-style check run by Netdata's scripts.d plugin (see ../scripts.d/nagios.conf).
# Verifies the USB storage is mounted on the host and its device still exists.
# Exit codes: 0 = OK, 2 = CRITICAL.
#
# /host/proc/1 is the host's PID 1, so its mountinfo is the host's mount table
# (the container's own mount table would not show /mnt/storage).
MOUNTPOINT="${1:-/mnt/storage}"
MOUNTINFO=/host/proc/1/mountinfo

# mountinfo: field 5 = mount point, field 6 = mount options;
# after the " - " separator: fstype, source device, super options.
line=$(awk -v mp="$MOUNTPOINT" '$5 == mp' "$MOUNTINFO" | tail -n 1)
if [ -z "$line" ]; then
  echo "CRITICAL - $MOUNTPOINT is not mounted (USB disk disconnected?)"
  exit 2
fi

device=$(printf '%s\n' "$line" | sed 's/.* - [^ ]* \([^ ]*\) .*/\1/')
opts=$(printf '%s\n' "$line" | awk '{print $6}')

if [ ! -e "/sys/class/block/${device##*/}" ]; then
  echo "CRITICAL - $MOUNTPOINT is mounted from $device, but that device is gone"
  exit 2
fi

case "$opts" in
  ro|ro,*)
    echo "CRITICAL - $MOUNTPOINT ($device) is read-only, the filesystem likely hit errors"
    exit 2
    ;;
esac

echo "OK - $MOUNTPOINT mounted from $device"
exit 0
