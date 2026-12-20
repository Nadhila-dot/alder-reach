#!/bin/bash
# At project root pass an absolute character_fit.gd --integrated output folder.
set -eu
take="${1:?Provide the folder containing lenses.csv}"
base=previews/characters/bellwether/atlas
test "$(wc -l < "$take/lenses.csv")" -eq 22
for frame in front oblique side; do
    test "$(magick identify -format '%wx%h' "$take/finch-$frame.jpg")" = 1448x1448
done
magick "$take"/finch-{front,oblique,side}.jpg -resize 724x724 +append "$take/plate.png"
cd "$base"
ref=../reference/finch-target.png
game="$take/plate.png"
# A single crop per angle, in reference pixels, for all four images.
function angle() {
    magick "$ref" previous/plate.png bust/plate.png "$game" -crop "552x646+$2+0" +repage \
        -background '#747474' -alpha remove +append "live/angle$1.png"
}
angle 0 104
angle 1 803
angle 2 1502
magick -size 2208x74 xc:'#171f26' -font Arial-Bold -pointsize 23 -fill '#f5efe5' \
    -draw "text 24,46 '01   /   SUPPLIED REFERENCE' text 576,46 '02   /   ORIGINAL BLENDER' text 1128,46 '03   /   REBUILT BLENDER' text 1680,46 '04   /   GODOT   ·   QUAY DAYLIGHT'" \
    live/angle[012].png -append -quality 97 live/comparison.jpg
magick live/comparison.jpg -resize 1192x -quality 95 live/preview.jpg
magick "$ref" "$game" -crop 508x605+124+0 +repage +append -quality 97 live/front.jpg
magick -size 1440x58 xc:'#171f26' -font Arial-Bold -pointsize 20 -fill '#f5efe5' \
    -draw "text 20,36 'SUN    ·    FINCH' text 500,36 'SHADE' text 980,36 'FOLLOW CAMERA'" \
    \( "$take"/finch-{sun-face,shade-face,quay-play}.jpg -resize 480x +append \) \
    \( "$take"/finch-{blink3,blink0,blink1,speaking}.jpg -crop 784x792+359+354 +repage -resize 360x +append \) \
    \( "$take"/finch-{sun-body,shade-body,sun-play}.jpg -resize 480x +append \) \
    -append -quality 96 live/gameplay.jpg
# Overlay the unchanged target picks on the live images. Orange marks the
# reference only. Reusing the clay measurements as game results would be wrong.
grep '^stroke "#ff932c"' bust/landmarks.mvg >live/reference.mvg
magick "$ref" "$game" -define compose:args=50 -compose blend -composite \
    -fill none -strokewidth 1.1 -draw @live/reference.mvg live/overlay.png
