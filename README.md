# Questling

Little adventures in reading, writing and typing, for children of about 4 to 7.

Each quest is a short walk along a path. Every right answer moves the hero a step closer and collects a crystal,
and a new friend is waiting at the end. Friends then live outside the castle on the home screen. There is no timer,
no losing, no adverts, no account and no internet connection. It supports what children do at school and does
not replace it.

## The letters world

1. **Know the letters**: hear a sound, pick the letter. "a" gets extra practice in its handwritten, printed and capital shapes.
2. **Find the key**: see a letter, press it. Keys arrive a few at a time.
3. **Type what you see**: a picture and its word. Two words in every quest are treasure words, such as "princess" or "castle".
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
F11 switches full screen, and Escape goes back to the home screen. Keys 1 to 4 start a quest, and the space bar
carries on to the next one.

## Grown-ups

Hold the **Grown-ups** button for two seconds to record your own voice for each sound and word, unlock stages,
change the theme or quit. Recordings are strongly recommended: the built-in computer voice is poor at letter
sounds. Recordings and progress stay on your computer.

## Make a theme

Copy a folder in `themes/`, change `theme.json`, and swap the pictures. Only `hero_idle.png`, `goal.png`,
`reward.png` and `background.png` are required, plus a picture for each entry in `words` and `friends` in `theme.json`.
`words` lists the theme's treasure words and the picture each one uses. `friends` can be empty. `hero_walk`, `hero_cheer` and `hero_think` are optional, and so are
`home` (a home screen with the castle already in it) and `background_0` to `background_3` (one scene per quest).
See [docs/art-guide.md](docs/art-guide.md). Never include a real child's name, photo or likeness.

## Tests

```bash
godot --headless res://tests/tests.tscn
```

`tools/make_assets.sh` regenerates the stand-in pictures and computer voice.

## Licences

Questling has two parts with different rules.

**The code is open source.** You can use it, change it and build on it under the [GNU AGPL v3](LICENSE). If you share your version, or run it
as a website, it must stay open source under the same licence, say that it was changed, and credit Questling. The exact credit terms are in [NOTICE](NOTICE).

**Princess Wren is not.** The characters, pictures and stories are © Satal, all rights reserved. Play with them and share the unchanged game for free,
but please don't sell them, put them in other projects or make merchandise. The details are in [LICENSE-ASSETS.md](LICENSE-ASSETS.md).
If you build your own version, give it its own name and characters.

Made with other people's work:

- **Font:** Andika, SIL Open Font License 1.1, see [fonts/OFL.txt](fonts/OFL.txt).
- **Emoji pictures:** [Noto Emoji](https://github.com/googlefonts/noto-emoji) by Google, SIL Open Font License 1.1.
- **Computer voice:** made with [eSpeak NG](https://github.com/espeak-ng/espeak-ng).
- **Princess Wren pictures:** made with Google Gemini.
