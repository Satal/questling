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
export KEEP=1 # never overwrite real art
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
ship 🚢
fish 🐟
duck 🦆
sock 🧦
king 🤴
moth 🦋
wing 🪽
chick 🐤
shell 🐚
jam 🍓
jet ✈️
mug ☕
mop 🧹
fan 🪭
zip 🤐
bin 🗑️
rug 🟫
frog 🐸
drum 🥁
crab 🦀
nest 🪺
hand ✋
milk 🥛
plum 🫐
belt 🥋
pot 🍲
cap 🧢
tin 🥫
mat 🟫
rat 🐀
tub 🛁
bun 🥯
hut 🛖
hug 🫂
lid 🥏
bib 🎽
peg 🪝
gem 💎
wig 💇
yak 🐂
jug 🫗
shed 🏚️
rock 🪨
lock 🔒
bell 🔔
doll 🪆
tent ⛺
slug 🐌
twig 🌿
W
wait
emoji 🔊 assets/speaker.png 256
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
sh S:
th T:
ch tS@
ng N:
nk Nk
W
for letter in {a..z}; do say "name_$letter" "${letter^^}" 110; done
for file in assets/words/*.png; do word=$(basename "$file" .png); say "word_$word" "$word" 125; done
say say_find "Find the letter" 140
say say_press "Press the key" 140
say say_type "Type the word" 140
say say_listen "Listen, then type the word" 140
say say_well_done "Well done! You did it!" 140
for word in $(jq -r '(.words | keys[]), .decorations[].word' themes/*/theme.json); do say "word_$word" "$word" 125; done
say say_choose "Choose something for the castle" 140
for word in the i my of no put he you said your be are $(jq -r '.[][]' stories/stories.json | tr 'A-Z ' 'a-z\n' | sort -u); do say "word_$word" "$word" 125; done
say say_story "Read the story. What is the last word?" 140
while IFS='|' read -r key text; do say "$key" "$text" 125; done < <(jq -r 'to_entries[] | .key as $k | .value | to_entries[] | "line_\($k)_\(.key)|\(.value)."' stories/stories.json)
say say_write "Now write it with a pencil" 140
say say_rest "That's all for today. See you tomorrow!" 140
say say_later "That's all for now. See you soon!" 140
say say_friend "You found a new friend!" 140
say say_shapes "These are all the same letter" 140
say say_capital "Find the big letter" 140
say say_first "What sound does it start with?" 140
say say_missing "Which letter is missing?" 140
say say_talk "Listen to the sounds. Which word do they make?" 140
say say_visit "Who shall we visit?" 140
say say_read "Read the word. Then find the picture." 140

units=(zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty)
for n in {0..20}; do say "num_$n" "${units[$n]}" 125; done
tens=(. . . thirty forty fifty sixty seventy eighty ninety)
for n in {3..9}; do say "num_${n}0" "${tens[$n]}" 125; done
for n in {1..9}; do say "num_${n}00" "${units[$n]} hundred" 125; done
say num_and "and" 125
say num_takeaway "take away" 125
say num_makes "makes" 125
say say_count "How many can you see?" 140
say say_most "Which one has more?" 140
say say_fewer "Which one has fewer?" 140
say say_more "What is one more than" 140
say say_less "What is one less than" 140
say say_make5 "How many more to make five?" 140
say say_make10 "How many more to make ten?" 140
say say_add "How many altogether?" 140
say say_left "How many are left?" 140
say say_next "Which number is missing?" 140
say say_number "What number is this?" 140
say say_together "Let's count together" 140
say say_thats "That's" 140
say say_looking "We're looking for" 140
say say_for "for" 125
say say_pattern "What comes next?" 140
say say_who "Who's playing?" 140
say say_your_turn "Your turn!" 140
say say_roll "Roll the dice!" 140
for word in nanny goat igloo octopus umbrella queen red blue green yellow circle square triangle big small; do say "word_$word" "$word" 125; done

# Soft, low sounds only: nothing sudden or loud.
tone() { ffmpeg -v error -y -f lavfi -i "aevalsrc='$2':d=$3:s=44100" -af "afade=t=in:d=0.02,afade=t=out:st=$(awk "BEGIN{print $3-0.3}"):d=0.3" "assets/audio/$1.wav"; }
tone soft '0.25*sin(2*PI*220*t)*exp(-6*t)' 0.5
tone chime '0.3*sin(2*PI*523*t)*exp(-4*t)+0.3*gte(t,0.12)*sin(2*PI*784*t)*exp(-4*(t-0.12))' 0.9
ffmpeg -v error -y -f lavfi -i "anoisesrc=d=0.34:c=pink:r=44100:a=0.5:seed=4" -af "highpass=f=350,lowpass=f=2200,afade=t=in:d=0.12,afade=t=out:st=0.14:d=0.2" assets/audio/swish.wav
# Ends every quest: four notes going up. A tune that goes down sounds like losing.
tone finished '0.2*gte(t,0)*(sin(2*PI*523.25*t)+0.25*sin(4*PI*523.25*t))*exp(-6*(t-0))+0.2*gte(t,0.13)*(sin(2*PI*659.25*t)+0.25*sin(4*PI*659.25*t))*exp(-6*(t-0.13))+0.2*gte(t,0.26)*(sin(2*PI*783.99*t)+0.25*sin(4*PI*783.99*t))*exp(-6*(t-0.26))+0.2*gte(t,0.42)*(sin(2*PI*1046.5*t)+0.25*sin(4*PI*1046.5*t))*exp(-2.6*(t-0.42))+0.1*gte(t,0.42)*(sin(2*PI*783.99*t)+0.25*sin(4*PI*783.99*t))*exp(-2.6*(t-0.42))+0.08*gte(t,0.42)*(sin(2*PI*659.25*t)+0.25*sin(4*PI*659.25*t))*exp(-2.6*(t-0.42))' 1.6
