#!/bin/bash
# $2 rounds of the finger test $3 on the simulator $1, watched. $4 keeps the machine busy. In gallery-ios.
sim=$1; n=$2; id=$(xcrun simctl list devices | grep "    $sim (" | head -1 | sed -E "s/.*\(([0-9A-F-]{36})\).*/\1/"); log=build/fingers.log; rm -f build/stuck-* $log
bash ../.github/watch.sh $log & w=$!
if [ -n "$4" ]; then for i in 1 2; do yes > /dev/null & done; fi
xcodebuild -project GalleryPreview.xcodeproj -scheme GalleryBench -configuration Debug -destination "platform=iOS Simulator,id=$id" -derivedDataPath build/tests ARCHS=arm64 -test-iterations "$n" -only-testing:"BenchDrive/$3" \
  test-without-building > $log 2>&1
kill $w; killall yes 2> /dev/null
echo "fingers $3 ${4:+busy}:"; grep -oE "Test [Cc]ase '-\[[^]]*\]' (passed|failed).*" $log
grep -E "error: -" $log | sed -E 's|^.*/||' | cut -c1-300 | sort | uniq -c | head -20
for f in $(ls build/stuck-*.txt 2> /dev/null | sort -V | head -20); do echo "== $f"; cat "$f"; [ -f "$f.s" ] && sed -n '/Call graph/,/Total number/p' "$f.s" | sed -n '1,/^    [0-9]* Thread.*[^m]$/p' | cut -c1-220 | head -90; done
exit 0
