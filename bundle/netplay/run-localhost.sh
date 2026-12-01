#!/bin/sh
# Two players on this machine: a host and a client over 127.0.0.1, each with its own config directory under $OUT.
#   run-localhost.sh <mupen64plus-pow2 binary> <core data dir> <rom> [seconds] [stall]
# stall=1 freezes the client for 0.3 s every 1.5 s (SIGSTOP / SIGCONT): the host waits for its input and it catches
# up after. With no DISPLAY, each runs on its own Xvfb (:77, :78). At the end it prints what the logs say about
# registration, desyncs and departures; "desynced" / "de-synced" lines mean the test failed.
B=${1:?usage: run-localhost.sh binary datadir rom [seconds] [stall]}; D=${2:?}; R=${3:?}; SECS=${4:-40}; STALL=${5:-0}
OUT=${OUT:-$(mktemp -d)}; mkdir -p "$OUT/host" "$OUT/client"
B=$(cd "$(dirname "$B")" && pwd)/$(basename "$B"); R=$(cd "$(dirname "$R")" && pwd)/$(basename "$R")
if [ -z "$DISPLAY" ]; then
    Xvfb :77 -screen 0 1024x768x24 >/dev/null 2>&1 & X1=$!; Xvfb :78 -screen 0 1024x768x24 >/dev/null 2>&1 & X2=$!; sleep 1
    DH=:78; DC=:77
else
    DH=$DISPLAY; DC=$DISPLAY
fi
(cd "$OUT/host" && DISPLAY=$DH SDL_AUDIODRIVER=${SDL_AUDIODRIVER:-dummy} stdbuf -oL -eL "$B" --configdir . --datadir "$D" --windowed \
    --netplay-host --netplay-wait 20 "$R" > log.txt 2>&1) &
sleep 2
(cd "$OUT/client" && DISPLAY=$DC SDL_AUDIODRIVER=${SDL_AUDIODRIVER:-dummy} stdbuf -oL -eL "$B" --configdir . --datadir "$D" --windowed \
    --netplay-join 127.0.0.1 "$R" > log.txt 2>&1) &
sleep 4
HP=$(pgrep -f "^$B.*--netplay-host" | tail -1); CP=$(pgrep -f "^$B.*--netplay-join" | tail -1)
end=$(( $(date +%s) + SECS ))
while [ "$(date +%s)" -lt "$end" ]; do
    if [ "$STALL" = 1 ] && [ -n "$CP" ]; then kill -STOP "$CP"; sleep 0.3; kill -CONT "$CP"; sleep 1.2; else sleep 1; fi
done
echo "alive at the end: host ${HP:-none} $(kill -0 "$HP" 2>/dev/null && echo yes || echo no), client ${CP:-none} $(kill -0 "$CP" 2>/dev/null && echo yes || echo no)"
kill -9 $CP $HP 2>/dev/null; [ -n "$X1" ] && kill $X1 $X2 2>/dev/null
for r in host client; do
    echo "== $r ($OUT/$r/log.txt)"
    grep -iE "registered|playing as|desync|de-synced|disconnect|left|lost|different|could not" "$OUT/$r/log.txt" | head -12
    grep -E "^Video: frame" "$OUT/$r/log.txt" | tail -1 | cut -c1-48
done
