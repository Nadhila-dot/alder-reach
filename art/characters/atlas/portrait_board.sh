#!/bin/bash
# Assemble the six unretouched plates. No per-frame rescaling, alignment or grading.
set -euo pipefail
capture="${1:?Absolute character_portrait.gd capture directory}"
ref="${2:?Path to the 2172 x 724 target}"
test "$(magick identify -format '%wx%h' "$ref")" = 2172x724
test "$(wc -l < "$capture/lenses.csv")" -eq 10
hash="$(shasum -a 256 assets/characters/finch.glb | cut -d' ' -f1)"
for type in studio clay;do
    test "$(cat "$capture/$type-glb.sha256")" = "$hash"
    magick "$capture"/cycles-$type[012].png +append "$capture/blender-$type.png"
    magick "$capture"/finch-$type[012].jpg -resize 724x724 +append "$capture/$type.png"
done
magick "$capture"/finch-{front,oblique,side}.jpg -resize 724x724 +append "$capture/day.png"
for x in 104 803 1502; do
    magick "$ref" "$capture"/{blender-clay,clay,blender-studio,studio,day}.png \
        -crop "552x646+$x+0" +repage +append "$capture/view-$x.png"
done
magick -size 3312x80 xc:'#161e27' -font Arial-Bold -pointsize 23 -fill '#f9f5ee' \
    -draw "text 20,49 '01   /   SUPPLIED REFERENCE' text 572,49 '02   /   BLENDER     CLAY' text 1124,49 '03   /   GODOT     CLAY' text 1676,49 '04   /   BLENDER     TEXTURED' text 2228,49 '05   /   GODOT     NEUTRAL' text 2780,49 '06   /   GODOT     QUAY DAYLIGHT'" \
    "$capture"/view-{104,803,1502}.png -append "$capture/comparison.png"
magick "$ref" "$capture/day.png" -define compose:args=50 -compose blend -composite "$capture/overlay.png"

# Each pair uses identical source coordinates, with target on the left.
mkdir -p "$capture/crops"
while read -r feature rect; do
    magick "$ref" "$capture/day.png" -crop "$rect" +repage +append \
        -resize 300% -quality 97 "$capture/crops/$feature.jpg"
done <<'CROPS'
eyes 276x80+239+268
eyebrows 294x60+230+233
nose 128x112+314+330
mouth 157x94+300+429
skin 142x130+389+319
hairline 260x130+258+68
CROPS

# Optional same-lens checkpoint to distinguish changes from lighting.
if [ -n "${3:-}" ]; then
    magick "$ref" "$3/day.png" "$capture/day.png" -crop 458x585+148+5 +repage +append \
        -background '#171e25' -gravity north -splice 0x55 -gravity northwest \
        -font Arial-Bold -fill '#f2f3ee' -pointsize 18 \
        -draw "text 20,34 'SUPPLIED REFERENCE' text 478,34 'GODOT    /    BEFORE' text 936,34 'GODOT    /    NOW'" \
        -quality 96 "$capture/front.jpg"
fi
