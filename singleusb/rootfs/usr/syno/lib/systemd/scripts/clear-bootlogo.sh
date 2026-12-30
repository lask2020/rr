#!/bin/sh
found=0
for i in $(seq 1 60); do
  found=0
  for f in /proc/[0-9]*/comm; do
    [ "$(cat "$f" 2>/dev/null)" = chrome ] && found=1 && break
  done
  [ "$found" = 1 ] && break
  sleep 2
done
sleep 3
[ -e /dev/fb0 ] && dd if=/dev/zero of=/dev/fb0 bs=1M count=34 conv=fsync 2>/dev/null
exit 0
