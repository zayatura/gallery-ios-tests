#!/bin/bash
# $2 rounds on the simulator $1 with $3 busy processes beside it. Prints as it goes; if no test ends for three minutes, what the app does is written down and the test is ended.
id=$(xcrun simctl list devices | grep "    $1 (" | head -1 | sed -E "s/.*\(([0-9A-F-]{36})\).*/\1/"); log=build/stuck-$1-$3.log; : > $log
for i in $(seq $3); do yes > /dev/null & done
T=BenchTests/ViewerTests
for t in testReadToTheirEndTheDetailsEndThereTurnedToo testTurnedInTheMiddleOfTheDetailsTheyStayThere testDetailsUsedAgainAreAllOfTheOtherPhoto testClosedAndOpenedAgainEachPageHasDetailsOfItsOwn testOpenedOverAndOverTheDetailsStayOpen testShortDetailsComeToRest; do
  echo "$(date -u +%T) $t"; before=$(wc -l < $log)
  xcodebuild -project GalleryPreview.xcodeproj -scheme GalleryBench -configuration Debug -destination "platform=iOS Simulator,id=$id" -derivedDataPath build/tests ARCHS=arm64 -test-iterations $2 -only-testing:$T/$t test-without-building >> $log 2>&1 & p=$!
  last=0; quiet=0
  while kill -0 $p 2>/dev/null; do sleep 10; n=$(wc -l < $log); if [ $n = $last ]; then quiet=$((quiet+1)); else quiet=0; last=$n; fi
    if [ $quiet = 18 ]; then echo "$(date -u +%T) NOTHING FOR THREE MINUTES"; tail -5 $log | cut -c1-200; ps -Ao pid,pcpu,etime,comm | grep -iE "GalleryBench|xctest|testmanagerd|xcodebuild" | head
      a=$(pgrep -x GalleryBench | head -1); [ -n "$a" ] && { sample $a 3 -mayDie > build/sample.txt 2>/dev/null; sed -n '/Call graph/,/Total number/p' build/sample.txt | cut -c1-170 | head -70; }
      kill $p; sleep 5; kill -9 $p 2>/dev/null; xcrun simctl shutdown $id; xcrun simctl boot $id; xcrun simctl bootstatus $id | tail -1; fi
  done
  tail -n +$((before+1)) $log | grep -oE "Test [Cc]ase '-\[[^]]*\]' (passed|failed) \([0-9.]+ seconds\)" | sed -E "s/.*ViewerTests //" 
  tail -n +$((before+1)) $log | grep -E "error: -" | sed -E 's/^.*ViewerTests.swift/ViewerTests.swift/' | cut -c1-260 | sort -u | head
done
killall yes; exit 0
