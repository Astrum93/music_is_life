#!/bin/bash
# README 이미지를 만든다. 결과: build/readme/*.png
# 앱과 예시 데이터가 모두 DateTime.now()를 써서, 자정 무렵에 만들면 채팅 시간이 "어제"로 나온다.
# 그래서 언제 돌려도 현지 시간이 오후 3시쯤인 시간대를 골라 실행한다. (Etc/GMT-N = UTC+N)
set -e
cd "$(dirname "$0")/../.."
h=$((10#$(date -u +%H)))
off=$((15 - h))
[ $off -gt 14 ] && off=$((off - 24))
[ $off -lt -12 ] && off=$((off + 24))
if [ $off -ge 0 ]; then tz="Etc/GMT-$off"; else tz="Etc/GMT+$((-off))"; fi
echo "시간대 $tz (현지 $(TZ=$tz date +%H:%M))로 그림"
TZ=$tz fvm flutter test tool/readme "$@"
