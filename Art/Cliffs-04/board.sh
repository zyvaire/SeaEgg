#!/usr/bin/env bash
set -eu
bg=$(convert Slate.png -format "%[pixel:p{0,0}]" info:)
font=/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf
convert -size 1792x1220 xc:"$bg" -font "$font" -fill '#76ede0' -pointsize 26 -annotate +36+56 'SEA EGG   /   04' -fill white -annotate +445+56 'BLUFF  01' -annotate +956+56 'BLUFF  02' -annotate +1468+56 'BLUFF  03' /tmp/board04.png
y=87
while read -r name values; do
 if [[ "$name" == Palette ]]; then continue; fi
 paint=(); j=0
 for col in $values; do x=$((36+j*29)); paint+=(-fill "#$col" -draw "rectangle $x,$((y+194)) $((x+24)),$((y+214))"); j=$((j+1)); done
 convert /tmp/board04.png "$name.png" -geometry +256+$y -composite -stroke '#224463' -draw "line 36,$y 1756,$y" -stroke none -font "$font" -pointsize 30 -fill white -annotate +36+$((y+169)) "$name" "${paint[@]}" /tmp/board04.png
 y=$((y+375))
done < colors.txt
convert /tmp/board04.png -sampling-factor 4:4:4 -quality 91 Cliffs.jpg
