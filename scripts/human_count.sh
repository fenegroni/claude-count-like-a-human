#!/usr/bin/env bash
# human_count.sh - count out loud at a human pace, not machine speed.
#
# Text alone can't make counting take real time - printing "1... 2... 3..."
# is instantaneous no matter how it's phrased. This script actually sleeps
# between counts (with a little human-like jitter, but corrected so the
# total stays close to the target duration) so a countdown or a paced count
# genuinely takes as long as it should.
#
# Usage:
#   human_count.sh items N [--pause SECONDS] [--label TEXT]
#   human_count.sh seconds N [--pause SECONDS] [--down]
#
#   items N     Count out N items, one per line (default pause: 0.5s).
#   seconds N   Count N seconds like a stopwatch (default pause: 1s).
#               --down counts N, N-1, ..., 0 instead of 1, 2, ..., N
#               (e.g. `seconds 60 --down` is a 1-minute countdown).
#
# Options:
#   --pause SECONDS   target pause between counts
#   --label TEXT      prefix each line with this label (e.g. "item")
#   --down            (seconds mode only) count down instead of up
#
# Note: this call blocks for roughly N * pause seconds - that's the point.
# Pass a generous --timeout to the tool invoking this script (target
# duration plus a few seconds of buffer) so it isn't cut off early.

set -euo pipefail

usage() {
  sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'
}

if [ $# -lt 2 ]; then
  usage
  exit 1
fi

mode="$1"
n="$2"
shift 2

pause=""
label=""
countdown=false

while [ $# -gt 0 ]; do
  case "$1" in
    --pause) pause="$2"; shift 2 ;;
    --label) label="$2"; shift 2 ;;
    --down) countdown=true; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
done

case "$mode" in
  items) default_pause=0.5 ;;
  seconds) default_pause=1 ;;
  *) echo "Unknown mode: $mode (expected 'items' or 'seconds')" >&2; usage; exit 1 ;;
esac
pause="${pause:-$default_pause}"

if ! [[ "$n" =~ ^[0-9]+$ ]] || [ "$n" -lt 1 ]; then
  echo "N must be a positive integer, got: $n" >&2
  exit 1
fi

# All timing is done in integer milliseconds via bash builtins (no awk/date
# subprocess per tick) so per-iteration overhead doesn't eat into the pause.

seconds_to_ms() {
  local s="$1" whole frac
  if [[ "$s" == *.* ]]; then
    whole="${s%%.*}"
    frac="${s#*.}"
    frac="${frac}000"
    frac="${frac:0:3}"
  else
    whole="$s"
    frac="000"
  fi
  [ -z "$whole" ] && whole=0
  echo $((10#$whole * 1000 + 10#$frac))
}

now_ms() {
  local t="$EPOCHREALTIME" sec frac
  sec="${t%%.*}"
  frac="${t#*.}000"
  echo $((10#$sec * 1000 + 10#${frac:0:3}))
}

fmt_seconds() {
  # integer ms -> "S.SS"
  local ms="$1"
  printf "%d.%02d" $((ms / 1000)) $(((ms % 1000) / 10))
}

pause_ms=$(seconds_to_ms "$pause")
floor_ms=$((pause_ms / 5))
[ "$floor_ms" -lt 1 ] && floor_ms=1

# "items N" counts N discrete things: 1..N over N-1 pauses (no pause needed
# after the last item - you don't wait after saying the final number).
# "seconds N" is a stopwatch/countdown spanning N seconds: it must include
# both endpoints (0 and N) so there are N+1 ticks over N one-pause
# intervals, and the total elapsed time actually equals N * pause (a
# "60 second countdown" needs to take 60 seconds, ending on 0).
if [ "$mode" = "seconds" ]; then
  total_ticks=$((n + 1))
else
  total_ticks=$n
fi

start_ms=$(now_ms)

for ((i = 1; i <= total_ticks; i++)); do
  if [ "$mode" = "seconds" ]; then
    if [ "$countdown" = true ]; then
      display=$((n - (i - 1)))
    else
      display=$((i - 1))
    fi
  else
    display=$i
  fi

  elapsed_ms=$(( $(now_ms) - start_ms ))
  if [ -n "$label" ]; then
    echo "$label $display   (+$(fmt_seconds "$elapsed_ms")s)"
  else
    echo "$display   (+$(fmt_seconds "$elapsed_ms")s)"
  fi

  if [ "$i" -lt "$total_ticks" ]; then
    # Human-like jitter (+/-15% of pause) layered on top of a full drift
    # correction, so total elapsed time still tracks n * pause instead of
    # wandering off over a long count - humans aren't clocks, but they're
    # not drifting metronomes either.
    target_ms=$((pause_ms * i))
    elapsed_now_ms=$(( $(now_ms) - start_ms ))
    drift_ms=$((target_ms - elapsed_now_ms))
    jitter_pct=$((RANDOM % 31 - 15))
    jitter_ms=$((pause_ms * jitter_pct / 100))
    # drift_ms is already "how long the next sleep needs to be for
    # cumulative elapsed time to reach i * pause" - it already absorbs the
    # process-spawn overhead of `sleep`/the loop itself, so it replaces
    # pause_ms rather than adding to it. Only add the small human jitter.
    sleep_ms=$((drift_ms + jitter_ms))
    [ "$sleep_ms" -lt "$floor_ms" ] && sleep_ms=$floor_ms
    sleep "$(fmt_seconds "$sleep_ms")"
  fi
done
