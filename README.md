# Questling

Little adventures in reading, writing and typing, for children of about 4 to 7.

Each quest is a short walk to the castle. Every right answer moves the hero a step closer. There is no timer,
no losing, no adverts, no account and no internet connection. It supports what children do at school and does
not replace it.

## The letters world

1. **Know the letters**: hear a sound, pick the letter. "a" gets extra practice in its handwritten, printed and capital shapes.
2. **Find the key**: see a letter, press it. Keys arrive a few at a time.
3. **Type what you see**: a picture and its word.
4. **Type what you hear**: just the sound. The picture is the reward.

Letters and words a child finds hard come back more often. After two wrong keys, the right one lights up.

## Run it

Install [Godot 4.7](https://godotengine.org/) or newer, then:

```bash
git clone https://github.com/Satal/questling
cd questling
godot --headless --import
godot
```

It is written to run on Linux, Windows and the Raspberry Pi. So far it has only been tested on Linux (x86-64).
F11 switches full screen, and Escape goes back to the home screen.

## Grown-ups

Hold the **Grown-ups** button for two seconds to record your own voice for each sound and word, unlock stages,
change the theme or quit. Recordings are strongly recommended: the built-in computer voice is poor at letter
sounds. Recordings and progress stay on your computer.

## Make a theme

Copy a folder in `themes/`, change `theme.json`, and swap the pictures. Only `hero_idle.png`, `goal.png`,
`reward.png` and `background.png` are required. `hero_walk`, `hero_cheer` and `hero_think` are optional.
See [docs/art-guide.md](docs/art-guide.md). Never include a real child's name, photo or likeness.

## Tests

```bash
godot --headless res://tests/tests.tscn
```

`tools/make_assets.sh` regenerates the stand-in pictures and computer voice.

## Licences

- Code: MIT, see [LICENSE](LICENSE).
- `fonts/Andika-R.ttf`: SIL Open Font License 1.1, see [fonts/OFL.txt](fonts/OFL.txt).
- Princess Wren, her castle, crystal and meadow: made with Google Gemini, covered by the MIT licence as far as that applies.
- Emoji pictures: [Noto Emoji](https://github.com/googlefonts/noto-emoji) by Google, SIL Open Font License 1.1.
- Computer voice: made with [eSpeak NG](https://github.com/espeak-ng/espeak-ng).
