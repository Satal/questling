#!/bin/bash
# Makes the stand-in pictures and the computer voice. Needs ImageMagick, jq, espeak-ng, ffmpeg, pango-view
# and the Noto Color Emoji font. Real theme art and your own recordings replace these.
set -euo pipefail
cd "$(dirname "$0")/.."
emoji() { # emoji <character> <file> [size]
  [[ -n ${KEEP:-} && -e $2 ]] && return
  pango-view -q --font="Noto Color Emoji 200" --background=transparent --margin=0 --text="$1" -o "$2"
  mogrify -trim +repage -resize "${3:-384}x${3:-384}" "$2"
}
while read -r word char; do emoji "$char" "assets/words/$word.png" & done <<'W'
ant 🐜
pin 📌
pan 🍳
tap 🚰
cat 🐱
dog 🐶
map 🗺️
pig 🐷
hat 👒
sun 🌞
hen 🐔
cup 🥤
bed 🛏️
bus 🚌
net 🥅
egg 🥚
nut 🌰
pen 🖊️
fox 🦊
box 📦
van 🚐
web 🕸️
leg 🦵
log 🪵
bug 🐛
bag 👜
bat 🦇
W
wait
emoji 🔊 assets/speaker.png 256
export KEEP=1 # never overwrite real theme art or the icon
emoji 🌟 assets/icon.png 256
emoji 👸 themes/princess/hero_idle.png 512;  emoji 🏰 themes/princess/goal.png 512;  emoji 💎 themes/princess/reward.png 256
emoji 🧑‍🚀 themes/astronaut/hero_idle.png 512; emoji 🪐 themes/astronaut/goal.png 512; emoji ⭐ themes/astronaut/reward.png 256
emoji 🦕 themes/dinosaur/hero_idle.png 512; emoji 🌋 themes/dinosaur/goal.png 512; emoji 🥚 themes/dinosaur/reward.png 256
emoji 🚀 themes/astronaut/word_rocket.png; emoji 🌕 themes/astronaut/word_moon.png
emoji 🦴 themes/dinosaur/word_bone.png; emoji 🌿 themes/dinosaur/word_leaf.png
ground() { [[ -e $1 ]] || magick -size 1920x1080 "gradient:$2-$3" -fill "$4" -draw "ellipse 500,1150 1300,420 0,360" -fill "$5" -draw "ellipse 1500,1200 1300,440 0,360" "$1"; }
ground themes/princess/background.png '#8FD0EC' '#EAF7FB' '#A9D48A' '#93C574'
ground themes/astronaut/background.png '#2B2A5B' '#6C5BA7' '#A7A3C2' '#8E8AAE'
ground themes/dinosaur/background.png '#F6C98B' '#FCEBCB' '#A8B86A' '#8EA257'

say() { espeak-ng -v en-gb -s "$3" -p 55 -g 2 -w "assets/audio/$1.wav" "$2"; }
while read -r letter sound; do say "sound_$letter" "[[$sound]]" 90; done <<'W'
s s:
a a
t t@
p p@
i I
n n:
m m:
d d@
g g@
o 0
c k@
k k@
e E
u V
r r@
h h@
b b@
f f:
l l@
j dZ@
v v:
w w@
x ks
y j@
z z:
q kw@
W
for file in assets/words/*.png; do word=$(basename "$file" .png); say "word_$word" "$word" 125; done
say say_find "Find the letter" 140
say say_press "Press the key" 140
say say_type "Type the word" 140
say say_listen "Listen, then type the word" 140
say say_well_done "Well done! You did it!" 140
for word in $(jq -r '.words | keys[]' themes/*/theme.json); do say "word_$word" "$word" 125; done
say say_friend "You found a new friend!" 140
say say_shapes "These are all the same letter" 140

# Soft, low sounds only: nothing sudden or loud.
tone() { ffmpeg -v error -y -f lavfi -i "aevalsrc='$2':d=$3:s=44100" -af "afade=t=in:d=0.02,afade=t=out:st=$(awk "BEGIN{print $3-0.3}"):d=0.3" "assets/audio/$1.wav"; }
tone soft '0.25*sin(2*PI*220*t)*exp(-6*t)' 0.5
tone chime '0.3*sin(2*PI*523*t)*exp(-4*t)+0.3*gte(t,0.12)*sin(2*PI*784*t)*exp(-4*(t-0.12))' 0.9
tone fanfare '0.25*sin(2*PI*523*t)*exp(-3*t)+0.25*gte(t,0.18)*sin(2*PI*659*t)*exp(-3*(t-0.18))+0.3*gte(t,0.36)*sin(2*PI*784*t)*exp(-2*(t-0.36))+0.3*gte(t,0.6)*sin(2*PI*1047*t)*exp(-2*(t-0.6))' 1.8
