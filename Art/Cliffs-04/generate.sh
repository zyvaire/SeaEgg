#!/usr/bin/env bash
set -eu
src=${1:-../../Models/Habitats03/Palette.png}
echo "9f052ae846167b96e73e6026be3ab9fffb9748cd853caa0010fb4e33d34e0e76  $src" | sha256sum -c -
while read -r name values; do
 if [[ $name == Palette ]]; then read -ra ids <<<"$values"; continue; fi
 read -ra colors <<<"$values"
 args=()
 for k in "${!ids[@]}"; do
  id=${ids[k]}; x=$((id%8*32)); y=$((224-id/8*32))
  args+=(-fill "#${colors[k]}" -draw "rectangle $x,$y $((x+31)),$((y+31))")
 done
 out="Palette-$name.png"
 convert "$src" "${args[@]}" -strip "PNG32:$out"
 count=$(compare -metric AE "$src" "$out" null: 2>&1 || true)
 test "$count" = 7168
 echo "$out $count changed pixels"
done < colors.txt
