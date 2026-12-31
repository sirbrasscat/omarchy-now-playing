#!/bin/bash
# deps.sh check   print the missing packages, one per line; exit 1 if any
# deps.sh         install them (asks for your sudo password)

# command:package
needs=(songrec:songrec pw-record:pipewire-audio wpctl:wireplumber ffmpeg:ffmpeg
  wl-copy:wl-clipboard xdg-open:xdg-utils)

missing=()
for need in "${needs[@]}"; do
  command -v "${need%%:*}" >/dev/null || missing+=("${need#*:}")
done

if [[ ${1:-} == check ]]; then
  (( ${#missing[@]} == 0 )) && exit 0
  printf '%s\n' "${missing[@]}"
  exit 1
fi

if (( ${#missing[@]} == 0 )); then
  echo "Now Playing has everything it needs."
  exit 0
fi

echo "Now Playing needs: ${missing[*]}"
exec omarchy pkg add "${missing[@]}"
