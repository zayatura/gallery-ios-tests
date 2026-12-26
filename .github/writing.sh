#!/bin/bash
# $2 rounds of the finger test $3 on the simulator $1. When its log says nothing for 25 s, what the app does then is kept. In gallery-ios.
sim=$1; n=$2; id=$(xcrun simctl list devices | grep "    $sim (" | head -1 | sed -E "s/.*\(([0-9A-F-]{36})\).*/\1/"); log=build/writing.log; rm -f build/stuck-* $log /tmp/bench-tally.txt
( i=0; while sleep 5; do [ -f $log ] || continue
  quiet=$(( $(date +%s) - $(stat -f %m $log) )); [ $quiet -lt 25 ] && { seen=0; continue; }; [ "${seen:-0}" -ge 1 ] && continue; seen=1; i=$((i+1)); [ $i -gt 8 ] && continue
  p=$(pgrep -x GalleryBench | tail -1); { date +"%s %T, quiet for $quiet s"; tail -4 $log | cut -c1-200; echo "app: $(ps -o pid,pcpu,time,state -p "${p:-1}" | tail -1), $(uptime)"; tail -40 /tmp/bench-tally.txt; } > build/stuck-$i.txt 2>&1
  [ -n "$p" ] && sample "$p" 6 -file build/stuck-$i.sample > build/stuck-$i.out 2>&1; { date +"%s %T, after the sample"; tail -12 /tmp/bench-tally.txt; } >> build/stuck-$i.txt
done ) & w=$!
xcodebuild -project GalleryPreview.xcodeproj -scheme GalleryBench -configuration Debug -destination "platform=iOS Simulator,id=$id" -derivedDataPath build/tests ARCHS=arm64 -test-iterations "$n" -only-testing:"BenchDrive/$3" \
  test-without-building > $log 2>&1
kill $w
echo "writing:"; grep -oE "Test [Cc]ase '-\[[^]]*\]' (passed|failed).*" $log; grep -E "error: -" $log | sed -E 's|^.*/||' | cut -c1-300
echo "retries: $(grep -c '(retry' $log)"; grep -E "\(retry" $log | cut -c1-160 | head -20
echo "main thread not answering for 3 s or more: $(awk '$3>=3' /tmp/bench-tally.txt | wc -l) of $(wc -l < /tmp/bench-tally.txt) seconds"; awk '$3>=3' /tmp/bench-tally.txt | tail -30
echo "the busiest seconds:"; awk -F'|' '{n=split($2,a,", "); m=0; for(i=1;i<=n;i++){split(a[i],b," "); if(b[2]>m) m=b[2]}; print m, $0}' /tmp/bench-tally.txt | sort -rn | head -12
for f in $(ls build/stuck-?.txt 2> /dev/null | sort -V | head -8); do echo "== $f"; cat "$f"; b=${f%.txt}; head -3 $b.out; [ -f $b.sample ] && sed -n '/^Call graph/,$p' $b.sample | cut -c1-200 | head -110; done
exit 0
