# Questling

**A free, gentle game that helps children of about 4 to 7 learn their letters and numbers, read simple words and find their way
around a keyboard.** Walk Princess Wren along the path, collect crystals, meet animal friends and decorate the castle.

![The home screen: Princess Wren outside her castle with her animal friends](docs/screenshot-home.png)

- **Calm by design.** You choose how long to play, and a quiet red circle shows the time left. No question is timed. No losing, no adverts, no in-app purchases.
- **Easy on the battery.** The screen is only redrawn when something moves.
- **Private.** No account and no internet connection needed to play. Your child's progress and your recordings stay on your computer. The only thing it uses the internet for is to look for a newer version, and you can turn that off.
- **Your voice.** Record the letter sounds and words yourself, so your child hears you.
- **Based on how schools teach.** It uses phonics, in an order many English schools follow. [Here is the thinking and the evidence](docs/learning.md).

Questling is extra practice. It supports school, bedtime stories and a pencil, and replaces none of them.

## What your child does

The game opens with a choice: **Letters**, **Numbers**, **Sums** or **Play together**. Each quest has a picture of what it is about, for children who can't read its name yet.

### Letters

| | Quest | What happens |
|---|---|---|
| 1 | **Know the letters** | Hear a sound, pick the letter |
| 2 | **Big letters** | See a small letter, pick its capital |
| 3 | **First sounds** | See and hear a word, such as *dog*, and pick the sound it starts with |
| 4 | **Sound talk** | Hear the sounds of a word, such as *s, u, n*, and pick its picture. No reading and no typing |
| 5 | **Missing letter** | Hear a word and pick the letter that is missing, from three. First and last letters come before middle ones |
| 6 | **Find the key** | See a letter, press it. New letters arrive a few at a time |
| 7 | **Type what you see** | Sound out a word and type it. The picture is the reward. Every quest also has two "treasure words", such as *princess*, and one tricky word, such as *the* or *said* |
| 8 | **Read and find** | Read a word, then pick its picture from three |
| 9 | **Type what you hear** | Hear a word and spell it from its sounds |
| 10 | **Finish the story** | Read a tiny story, one line at a time, and type the last word of each line. Stories about Wren end with a picture to enjoy |

### Numbers

| | Quest | What happens |
|---|---|---|
| 1 | **Count them** | Count up to 5 things, then up to 10 |
| 2 | **Patterns** | Red, blue, red, blue. What comes next? |
| 3 | **More or fewer** | Pick the group that has more, or fewer |
| 4 | **Missing number** | Fill the gap in a number line to 20, forwards and backwards |
| 5 | **Tens and ones** | Read a number from rods of ten and single cubes, up to 100 |
| 6 | **Hundreds** | The same, with squares of a hundred, up to 999 |

### Sums

| | Quest | What happens |
|---|---|---|
| 1 | **One more, one less** | See 4 ducks. What is one more than 4? |
| 2 | **Make 5 and 10** | See 3 in a row of five places. How many more to make 5? |
| 3 | **Adding** | Put two groups together, up to 10 |
| 4 | **Taking away** | Some hop away. How many are left? |

Touching the pictures counts them aloud. Answers can be clicked or typed with the number keys. In **More or fewer**, use the left and right arrows. A wrong answer is named ("That's four"), and after two the game counts everything together with your child.

![Adding three pigs and two pigs, with four numbers to choose from](docs/screenshot-numbers.png)

### Play together

A dice game for two, along a path of numbers to 10 or 20. Roll, then hop on one square at a time while the game counts from where you are standing: "four, five, six".
Take turns with your child, or let their friend play the other piece. Everyone reaches the castle, so nobody loses.

![A path of numbers from 1 to 10, with Princess Wren and a friend standing on it](docs/screenshot-path.png)

### Rewards

Each finished quest or dice game earns a crystal. In **Decorate**, crystals buy things for the castle, and your child types the word to
place them. At the end of a quest, touch Princess Wren and she swings her wooden play sword. She and her friend can jump, twirl and wiggle too. Finishing quests opens new ones, and each ends with something to write on paper.

**My words** is a book that fills up with every word your child has read or spelt without help. Touching a word sounds it out, then says it.

Each of the first quests ends by meeting a new friend. Once they have all been met, your child can choose who to **visit** next, or leave it as a surprise.

![Typing the word map, with part of the keyboard lit up as a hint](docs/screenshot-word.png)

The on-screen keyboard shows every key, so it matches the real one, but only the letters stand out. It follows the layout your
computer is set to: UK and US are drawn exactly, and others use whatever the computer reports.

## Get it running

| | Download | Then |
|---|---|---|
| **Windows** 10 or 11 | [Questling-Windows-Setup.exe](https://github.com/Satal/questling/releases/latest/download/Questling-Windows-Setup.exe) | Open it. If Windows says it protected your PC, choose **More info**, then **Run anyway** |
| **Mac**, macOS 11 or newer (13 on Apple silicon) | [Questling-macOS.dmg](https://github.com/Satal/questling/releases/latest/download/Questling-macOS.dmg) | Open it and drag Questling to **Applications**. The first time, your Mac will refuse to open it: go to **System Settings, Privacy & Security** and choose **Open Anyway** |
| **Linux**, 64-bit PC | [Questling-Linux-x86_64.AppImage](https://github.com/Satal/questling/releases/latest/download/Questling-Linux-x86_64.AppImage) | Allow it to run (in its Properties, or with `chmod +x`) and open it. Run it once with `--install` to put it in your apps menu |

The warnings appear because Questling is not signed with a paid Microsoft or Apple certificate. **F11** switches full screen.

**Updates.** Questling looks for a newer version when it opens. If there is one, a small dot appears on the **Grown-ups** button, and
**Settings** has an **Update now** button. Nothing is installed until you press it, and progress and recordings are kept.

It has mostly been played on Linux. If something is wrong on your computer, please [tell us](https://github.com/Satal/questling/issues).

### Without an installer

This also works on a Raspberry Pi. It runs inside Godot, the free program Questling is made with, and does not update itself.

1. Download **Godot 4.7** or newer (the standard version, not .NET) from [godotengine.org](https://godotengine.org/download) and unzip it.
2. On this page, press the green **Code** button, choose **Download ZIP**, and unzip that too.
3. Open Godot, choose **Import**, and pick the `project.godot` file inside the Questling folder.
4. Press **F5** to play.

<details>
<summary>Using a terminal instead</summary>

```bash
git clone https://github.com/Satal/questling
cd questling
godot --headless --import
godot -- --fullscreen
```
</details>

## Set it up for your child

Hold the **Grown-ups** button on the home screen for two seconds. It has five parts: **Time**, **Voice**, **Settings**, **Children** and **Progress**. There you can:

- **Record your voice.** Start with the 26 letter sounds. This is worth doing first, because the built-in computer voice is poor at them.
  Say the short, clean sound: "sss", not "ess" or "suh". Silence and clicks are trimmed for you.
  Space starts and stops, the right arrow moves on, and Enter plays it back. Click a letter, or press its key, to record it again. Press the key twice for its name, which is used in words that can't be sounded out.
- **Unlock every quest**, if your child is past the early ones.
- **Add a child.** Up to six can play on one computer. Each has a name, a picture and their own progress, crystals, friends, time limit, letter order and theme. Your recordings are shared.
  With more than one child, the game opens by asking who is playing, and a picture on the home screen changes over. Names stay on your computer.
  If you remove a child, their progress is moved to a "removed" folder rather than deleted. To try things out yourself, add a player of your own.
- **See progress.** How many were right first time (your child is never shown a score), which letters are known, which get mixed up, which words have been read and spelt, how each sum is going, and how long it takes to
  find a key from day to day. Your child never sees how long they took.
- **Print a practice sheet** for writing by hand. It picks the letters your child finds hardest.
- **Match the school's letter order.** Choose *s a t p i n* (as in Little Wandle and Twinkl Phonics) or *m a s d t* (as in Read Write Inc.).
- **Set a daily time limit.** It starts at 30 minutes and can be 10 to 60, or off. A quest is never cut short: once it ends, the
  castle says "See you tomorrow!" Only time spent playing counts, and you can add ten minutes for today.
- **Give a set time now**, such as 15 minutes. It starts when you press Done, runs like a kitchen timer and stands in for the daily limit.
  A red circle in the corner slowly empties, with the minutes and seconds underneath. It shows the daily time too, when there is a limit.
- **Turn music and sound effects on or off.** Music starts off. It only plays on the home and decorating screens, never during a quest, so your child can hear every sound.
- **Change the theme.** Play as Princess Wren or as an astronaut who meets a red panda. A dinosaur theme is there too, with simple stand-in pictures for now.

## Tips for playing together

- **Sit with them.** Talk about the words and cheer the tries as well as the right answers.
- **Keep it short.** One or two quests is plenty. UK advice for ages 2 to 5 is no more than an hour of screens a day in total.
- **Let them hunt for keys with any finger.** Touch typing can wait until their hands are bigger, at about 9 to 11.
- **Get a pencil out.** Writing letters by hand helps children learn them more than typing does.
- **Ask the school** which sounds they are on, and how they say them.

## Keys

| Key | Does |
|---|---|
| 1 to 6 | Choose who is playing, if there is more than one child |
| 1 to 4 | Choose Letters, Numbers, Sums or Play together on the home screen |
| 1 to 9, and 0 for the tenth | Start a quest from its page |
| Left and right | Turn the pages of *My words* |
| 0 to 9 | Type the answer in a number quest |
| Space, then Space or the right arrow | Roll the dice, then hop, in **Play together** |
| 1 or 2 | Choose a group in *More or fewer* |
| 1 to 3 | Choose a picture in *Sound talk* and *Read and find* |
| Space | Carry on after finishing a quest |
| Escape | Back a screen |
| F11 | Full screen on or off |

## Help make it better

Ideas and reports from parents and teachers are as welcome as code: [open an issue](https://github.com/Satal/questling/issues).
Please don't post a child's name, photo or voice.

<details>
<summary>Make your own theme</summary>

Copy a folder in `themes/`, change `theme.json`, and swap the pictures.

- **Needed:** `hero_idle.png`, `goal.png`, `reward.png`, `background.png`.
- **Optional:** `hero_walk`, `hero_walk_1` onwards (a walking loop), `hero_cheer`, `hero_think`, `home` (a home screen with the castle already in it), and
  `background_0` to `background_8` (a scene for each quest).
- **In `theme.json`:** `words` lists treasure words and the picture for each. `sounded` lists the treasure words that can be sounded out. `friends` needs a `friend_<name>.png` for each entry.
  `decorations` needs a `deco_<word>.png`, a price, a place on the 1280 x 720 screen, and `sounds: true` only if every letter makes its usual sound.
  Add `"flies": true` to make one bob in the sky, or `"glow": [0.7, 0.3]` for a soft light at that place in the picture.
  `friends` and `decorations` can be empty.

See the [art guide](docs/art-guide.md) for the look and the prompts. Never use a real child's name, photo or likeness.
</details>

<details>
<summary>Work on the code</summary>

Run the tests, which play the whole game through its real keyboard and buttons:

```bash
godot --headless res://tests/tests.tscn
```

- `scripts/content.gd` holds the letters, words and quests.
- `scripts/quest.gd` is what every quest shares. `scripts/letters_world.gd` and `scripts/numbers_world.gd` ask the questions, with `scripts/patterns_world.gd` for patterns. `scripts/path.gd` is the dice game. `scripts/decorate.gd` runs the castle shop.
- `tools/make_assets.sh` makes the computer voice and stand-in pictures.
- `scripts/updates.gd` finds and installs new versions. `packaging/` makes the installers.

To publish a version: change `config/version` in `project.godot` and `packaging/notes.md`, then push a tag with the same number, such as `v0.2`.
GitHub tests the game, builds all three installers, checks that an older copy can update to each one, and publishes the release.
Keep the file names the same, as installed copies look for them.
</details>

## Licences

Questling has two parts with different rules.

**The code is open source.** You can use it, change it and build on it under the [GNU AGPL v3](LICENSE). If you share your version, or run it
as a website, it must stay open source under the same licence, say that it was changed, and credit Questling. The exact credit terms are in [NOTICE](NOTICE).

**Princess Wren is not.** The characters, pictures and stories are © Satal, all rights reserved. Play with them and share the unchanged game for free,
but please don't sell them, put them in other projects or make merchandise. The details are in [LICENSE-ASSETS.md](LICENSE-ASSETS.md).
If you build your own version, give it its own name and characters.

Made with other people's work:

- **Font:** Andika, SIL Open Font License 1.1, see [fonts/OFL.txt](fonts/OFL.txt).
- **Emoji pictures:** used for buttons and the dinosaur theme. [Noto Emoji](https://github.com/googlefonts/noto-emoji) by Google, SIL Open Font License 1.1.
- **Music:** [Once Upon a Time](https://opengameart.org/content/once-upon-a-time-loop) by TAD and [The Bard's Tale](https://opengameart.org/content/medieval-the-bards-tale) by RandomMind, both CC0.
- **Sound effects:** some from [Interface Sounds](https://opengameart.org/content/interface-sounds) and [85 Short Music Jingles](https://opengameart.org/content/85-short-music-jingles) by [Kenney](https://kenney.nl), CC0.
- **Computer voice:** made with [eSpeak NG](https://github.com/espeak-ng/espeak-ng).
- **Princess Wren and astronaut pictures:** made with Google Gemini.
- **Word pictures and Wren's walk:** made with ChatGPT, and some word pictures with Google Gemini and Manus.
- **Story pictures and some of the scenes:** made with Manus.
