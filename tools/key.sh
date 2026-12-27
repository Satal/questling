#!/bin/bash
# key.sh in.png out.png : magenta background to transparent, with soft edges and the pink fringe removed
set -e
t=$(mktemp -d)
magick "$1" -alpha off -depth 16 $t/s.mpc
magick $t/s.mpc -colorspace sRGB -fx 'min(1,max(0,1-(min(r,b)-g-0.10)/0.65))' -colorspace Gray -level 8%,100% $t/a.png
magick $t/a.png -threshold 98% -morphology Erode Disk:2 $t/inner.png
magick $t/s.mpc -channel B -fx 'min(b,max(g,r*0.55))' +channel -channel R -fx 'min(r,max(g*1.9,b*1.25))' +channel $t/clean.png
magick $t/clean.png $t/s.mpc $t/inner.png -composite $t/a.png -alpha off -compose CopyOpacity -composite -depth 8 "$2"
rm -r $t
