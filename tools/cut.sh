#!/bin/bash
# cut.sh sheet.png COLSxROWS outdir size name...  Cuts a magenta sheet into see-through pictures, left to right, top to bottom.
set -e
S=$(dirname "$0"); sheet=$1; cols=${2%x*}; rows=${2#*x}; out=$3; size=$4; shift 4
[ $# = $((cols*rows)) ] || { echo "need $((cols*rows)) names, got $#"; exit 1; }
t=$(mktemp -d); mkdir -p "$out"; bash "$S/key.sh" "$sheet" $t/key.png
read W H < <(magick identify -format '%w %h\n' $t/key.png); w=$((W/cols)); h=$((H/rows)); i=0
for n in "$@"; do
  magick $t/key.png -crop ${w}x${h}+$((i%cols*w))+$((i/cols*h)) +repage $t/c.png
  # Anything on the edge of a cell means a picture crosses into its neighbour.
  e=0
  for strip in ${w}x3+0+0 ${w}x3+0+$((h-3)) 3x${h}+0+0 3x${h}+$((w-3))+0; do
    m=$(magick $t/c.png -crop $strip +repage -alpha extract -format '%[fx:maxima]' info:)
    e=$(awk -v a=$e -v b=$m 'BEGIN{print (b>a?b:a)}')
  done
  magick $t/c.png -trim +repage -resize "${size}x${size}>" -bordercolor none -border 2 "$out/$n.png"
  awk -v e=$e -v n=$n -v s="$(magick identify -format '%wx%h' "$out/$n.png")" 'BEGIN{print n, s, (e>0.1?"TOUCHES EDGE":"ok")}'
  i=$((i+1))
done; rm -r $t
