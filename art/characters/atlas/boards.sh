#!/bin/bash
# Assemble review sheets from the saved renders. Run at the game root.
set -eu
cd previews/characters/bellwether/atlas
ref=../reference/finch-target.png
function row() {
    magick "$ref" previous/plate.png "$1/plate.png" -crop "484x510+$2+99" +repage -background '#777777' -alpha remove +append "$1/row$3.png"
}
for kind in bust clearance; do
    row "$kind" 135 0
    row "$kind" 838 1
    row "$kind" 1500 2
    label='REBUILD   /   CLAY'
    if [[ $kind == clearance ]];then label='REBUILD   /   GAZE AND BROWS';fi
    magick -size 1452x59 xc:'#182026' -font Arial-Bold -pointsize 18 -fill '#f4ede3' \
        -draw "text 19,37 'SUPPLIED REFERENCE' text 503,37 'ORIGINAL   /   CLAY' text 987,37 '$label'" \
        "$kind"/row[012].png -append -quality 97 "$kind/compare.jpg"
done
magick bust/compare.jpg -resize 859x -quality 96 bust/preview.jpg
magick -size 2172x65 xc:'#182026' -font Arial-Bold -pointsize 22 -fill '#f4ede3' \
    -draw "text 26,41 'FINCH     /     NEUTRAL CLAY                                    BLENDER     /     SEVEN VIEWS'" \
    \( bust/view4.png bust/view0.png bust/view2.png +append \) \
    \( bust/view3.png bust/view5.png bust/view1.png +append \) \
    \( bust/view6.png -gravity center -background '#777777' -extent 2172x724 \) \
    -append -background '#777777' -alpha remove -quality 96 bust/seven.jpg
python3 ../../../../art/characters/atlas/review.py
magick "$ref" \( clearance/plate.png -background '#777777' -alpha remove \) -define compose:args=50 -compose blend -composite bust/overlay.png
magick bust/overlay.png -draw @bust/landmarks.mvg bust/marked.png
magick -size 1452x64 xc:'#182026' -font Arial-Bold -pointsize 17 -fill '#ff932c' -draw "text 22,40 'REFERENCE'" -fill '#28edff' -draw "text 192,40 'REBUILD'" -fill white -draw "text 465,40 '50% OVERLAY    /    ACTUAL DISPLACEMENT    /    NO IMAGE WARP'" \
    \( bust/marked.png -crop 484x510+135+99 +repage \) \
    \( bust/marked.png -crop 484x510+838+99 +repage \) \
    \( bust/marked.png -crop 484x510+1500+99 +repage \) +append bust/panel.png
magick \( bust/panel.png -crop 1452x64+0+0 +repage \) \( bust/panel.png -crop 1452x510+1452+0 +repage \) -append -quality 97 bust/fit.jpg
