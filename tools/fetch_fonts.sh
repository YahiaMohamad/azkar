#!/usr/bin/env bash
# Downloads Amiri and Cairo from the google/fonts repo once, and cuts static
# Cairo 400/500/600/700 instances out of the variable font. The results are
# committed as assets; the app itself never fetches a font.
set -euo pipefail
cd "$(dirname "$0")/.."

BASE=https://raw.githubusercontent.com/google/fonts/main/ofl
mkdir -p assets/fonts assets/google_fonts

if [ ! -f assets/fonts/Amiri-Regular.ttf ]; then
  curl -fsSL -o assets/fonts/Amiri-Regular.ttf "$BASE/amiri/Amiri-Regular.ttf"
fi

need=0
for w in Regular Medium SemiBold Bold; do
  [ -f "assets/google_fonts/Cairo-$w.ttf" ] || need=1
done
if [ "$need" = 1 ]; then
  tmp=$(mktemp -d)
  curl -fsSL -o "$tmp/Cairo.ttf" "$BASE/cairo/Cairo%5Bslnt,wght%5D.ttf"
  python3 -m pip install --quiet fonttools
  for pair in Regular:400 Medium:500 SemiBold:600 Bold:700; do
    name=${pair%%:*}; wght=${pair##*:}
    python3 -m fontTools.varLib.instancer "$tmp/Cairo.ttf" \
      "wght=$wght" "slnt=0" --static --quiet \
      -o "assets/google_fonts/Cairo-$name.ttf"
  done
  rm -rf "$tmp"
fi
ls -l assets/fonts assets/google_fonts
