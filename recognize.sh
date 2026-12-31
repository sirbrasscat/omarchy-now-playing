#!/bin/bash
# Listen once and print one JSON document: SongRec's response, or
# {"nowPlaying": "<reason>"} when nothing was sent or the lookup failed.
#   recognize.sh [seconds] [quiet-threshold-dB]
# The clip lives in $XDG_RUNTIME_DIR (RAM) and is removed on exit. Only the
# fingerprint SongRec computes from it leaves the machine.

seconds=${1:-10}
quiet_db=${2:--47}

report() { printf '{"nowPlaying":"%s"}\n' "$1"; exit 0; }

"$(dirname "$0")/deps.sh" check >/dev/null || report missing
volume=$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null) || report nomic
[[ $volume == *MUTED* ]] && report muted

work=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/now-playing.XXXXXX") || report error
child=""
cleanup() { [[ -n $child ]] && kill "$child" 2>/dev/null; rm -rf "$work"; }
trap cleanup EXIT
trap 'exit 143' TERM INT HUP

# One extra second, dropped below: a mic waking up opens with a loud pop.
timeout -s TERM "$((seconds + 1))" pw-record --rate 16000 --channels 1 "$work/raw.wav" >/dev/null 2>&1 &
child=$!
wait "$child"
child=""

ffmpeg -nostdin -loglevel error -ss 1 -i "$work/raw.wav" "$work/clip.wav" || report nomic

mean=$(ffmpeg -nostdin -hide_banner -nostats -i "$work/clip.wav" -af volumedetect -f null - 2>&1 |
  sed -n 's/.*mean_volume: \(.*\) dB/\1/p')
[[ -n $mean ]] || report nomic
awk -v mean="$mean" -v floor="$quiet_db" 'BEGIN { exit !(mean < floor) }' && report quiet

timeout 20 songrec audio-file-to-recognized-song "$work/clip.wav" >"$work/result.json" 2>/dev/null &
child=$!
wait "$child" || report error
child=""
head -c 1048576 "$work/result.json"
