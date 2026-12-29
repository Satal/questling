# Questling art guide

Every theme supplies the same list of pictures, so themes can be swapped without touching the game.
The game code never mentions a princess: it asks the current theme for `hero_idle`, `goal` and so on.

## Look

- Illustrated storybook adventure cartoon. Clean dark brown outlines, soft cel shading, warm natural colours.
- Friendly and bright enough for a four-year-old: open faces, clear shapes, nothing frightening.
- Light from the upper left. No text, letters, numbers, logos or watermarks inside any picture.
- Original characters only. Nothing resembling a character from an existing film, book, toy or game.

## Character bible: Princess Wren

A ten-year-old explorer princess. Brave, curious and kind. She solves problems by working things out,
and carries a satchel, not a weapon.

| Feature | Always |
|---|---|
| Build | About five heads tall, sturdy and active |
| Skin | Fair, with light freckles across the nose |
| Eyes | Bright blue |
| Hair | Ginger, braided across the crown into one side plait |
| Crown | Small pale blue crystal diadem |
| Top | Forest green tunic with a gold edge, over a cream long-sleeved shirt |
| Arms | Brown leather wrist guards |
| Belt | Brown leather belt with a small satchel |
| Legs | Dark olive trousers, tall brown leather boots |

Three of her friends have names in the stories, chosen because they can be sounded out: **Pip** the mouse, **Ted** the bear and **Zig** the dragon.

| Colour | Hex |
|---|---|
| Outline | #3B2A20 |
| Hair | #B8572A |
| Tunic | #5C7A3A |
| Shirt | #E9DDBF |
| Leather | #7A4A2B |
| Crystal | #9ED3EE |
| Gold | #E3B34C |
| Sky | #CDE9F2 |
| Meadow | #9CC77A |

## Character bible: the astronaut

A ten-year-old space explorer in the same style and proportions as Wren. Cheerful, clever and careful.

| Feature | Always |
|---|---|
| Skin | Light brown |
| Eyes | Dark brown, behind round grey glasses |
| Hair | Short, black and messy |
| Suit | Sky blue spacesuit with sunny yellow panels, silver neck ring |
| Belt | Brown tool belt with pouches |
| Hands and feet | Sky blue gloves and boots |
| Helmet | Clear round bubble, carried under one arm when standing still |

His first friend is a red panda cub in a white spacesuit with leaf green panels.

## Theme image list

| File | Picture | Background |
|---|---|---|
| `hero_idle.png` | Standing, smiling, facing right | transparent |
| `hero_walk.png` | Mid-stride, facing right | transparent |
| `hero_walk_1.png` onwards | Optional. One full walking loop, two steps, usually six pictures. All the same size, with her head in the same place | transparent |
| `hero_sword_1.png` to `hero_sword_4.png` | Optional. Playing with a wooden sword: ready, back over the shoulder, mid-swing, held high. All the same size, with the feet in the same place, and her height the same as in `hero_cheer` | transparent |
| `hero_blink.png` | Optional. Exactly `hero_idle` with her eyes closed | transparent |
| `hero_cheer.png` | Both arms up, delighted | transparent |
| `hero_think.png` | Finger on chin, wondering | transparent |
| `background.png` | Bright woodland meadow, a path running left to right along the bottom third | full scene, 16:9 |
| `goal.png` | The place the hero is heading for: a small friendly castle | transparent |
| `reward.png` | What the hero collects: a pale blue crystal | transparent |
| `home.png` | Optional. The home screen, with a large castle filling the right side and open space on the left | full scene, 16:9 |
| `home_front.png` | Optional. `home.png` with the sky cut away, so clouds can drift behind the castle. Then `home.png` needs a clear sky | transparent sky, same size |
| `cloud_1.png`, `cloud_2.png` | Needed with `home_front.png`. A large and a small cloud | transparent |
| `background_1.png` to `background_8.png` | Optional. A scene for each quest: stream (1), crystal cave (2), castle garden (3), seaside (5), toadstool village (6), snowy hill (7), starry meadow (8). Any without one uses `background.png` | full scene, 16:9 |
| `friend_*.png` | Friends to meet: fox, owl, hedgehog, dragon, unicorn, rabbit, squirrel, badger, fawn, duckling, mouse, bear | transparent |
| `friend_*_jump.png` | The same friend in mid-leap, drawn to the same scale | transparent |
| `deco_*.png` | Things to put in the castle garden: flag, rose, lamp, pond, kite, tent, swing, pony | transparent |
| `word_*.png` | Treasure word pictures: crown, queen, dress, ring | transparent |

A theme can also bring its own music, `music_home.ogg` and `music_decorate.ogg`. Without them it uses the shared tunes in `assets/audio/`.

A story can have a picture, shown once it has been read: `stories/<name>.jpg`, a full scene, 4:3.

The word pictures in `assets/words/` are shared by every theme: one clear, everyday object each, on a transparent background.

Pictures that need transparency are generated on a flat #FF00FF magenta background and keyed out
afterwards with `tools/key.sh in.png out.png`. Small pictures are drawn several to a sheet and cut up with
`tools/cut.sh sheet.png 3x2 folder 384 name name ...`. Magenta, not green, because her tunic is green.

The approved sheet is [character-bible-wren.png](character-bible-wren.png). The four hero poses are cut straight from it.

## Prompts

**Character bible sheet (always first, and approved before anything else)**

> Using the attached cartoon drawing as the style and design starting point, create a character sheet for an
> original storybook game character: a ten-year-old explorer princess. Fair skin with light freckles, bright blue
> eyes, ginger hair braided across the crown into one side plait, small pale blue crystal diadem instead of the
> headband, forest green tunic with a gold edge over a cream long-sleeved shirt, brown leather wrist guards, brown
> belt with a small satchel, dark olive trousers, tall brown boots. No sword or weapon. Show the same character four
> times, full body, evenly spaced in one row with clear gaps: standing and smiling, walking to the right, cheering
> with both arms up, thinking with a finger on her chin. Clean dark brown outlines, soft cel shading. Flat solid
> magenta #FF00FF background with no shadows on it. No text, labels, letters or watermarks. Landscape.

**Every later picture**, in the same chat so the sheet stays in view

> In exactly the same art style as the character sheet, draw only: [picture from the list].
> [Flat solid magenta #FF00FF background / Full scene, no characters]. No text or letters.
