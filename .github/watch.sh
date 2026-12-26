#!/bin/bash
# While a finger test runs: when its log ($1) says nothing for 40 s, what the app and the test do then is written to build/stuck-*.txt.
i=0; while sleep 5; do
  [ -f "$1" ] || continue; quiet=$(( $(date +%s) - $(stat -f %m "$1") )); [ $quiet -lt 40 ] && { seen=0; continue; }
  [ "${seen:-0}" -ge 3 ] && continue; seen=$((seen+1)); i=$((i+1)); [ $i -gt 12 ] && continue
  for n in GalleryBench BenchDrive-Runner; do p=$(pgrep -x "$n" | tail -1); [ -n "$p" ] || continue
    f="build/stuck-$i-$n.txt"; { echo "quiet for $quiet s"; ps -o pid,pcpu,time,state -p "$p"; tail -3 "$1" | cut -c1-200; } > "$f"; sample "$p" 2 -mayDie -file "$f.s" > /dev/null 2>&1; done
  uptime > "build/stuck-$i-load.txt"; ps -Aro pcpu,comm | head -8 | sed 's|/.*/||' >> "build/stuck-$i-load.txt"
done
