class_name Content
## What there is to learn. Themes change how it looks, never what it teaches.

const LETTERS: Array[String] = ["s","a","t","p","i","n","m","d","g","o","c","k","e","u","r","h","b","f","l","j","v","w","x","y","z","q"]

## Schools teach letter sounds in different orders. This changes which keys arrive first and the order for recording.
const ORDERS := {
	"satpin": {"title": "s a t p i n", "letters": LETTERS},
	"masdt": {"title": "m a s d t", "letters": ["m","a","s","d","t","i","n","p","g","o","c","k","u","b","f","e","l","h","r","j","v","y","w","z","x","q"]},
}

## Two letters, one sound. These join in once every single letter has been met.
const PAIRS: Array[String] = ["sh", "th", "ch", "qu", "ng", "nk", "ck"]

## Each set opens once every word in the one before has been typed correctly. The sets suit both letter orders.
const WORD_SETS: Array = [
	["ant", "pin", "pan", "tap", "map", "dog", "pig"],
	["cat", "cup", "sun", "bus", "nut", "bag", "bug", "bat"],
	["hat", "hen", "bed", "net", "pen", "egg", "leg", "log"],
	["van", "web", "fox", "box"],
	["jam", "jet", "mug", "mop", "fan", "zip", "bin", "rug"],
	["ship", "fish", "duck", "sock", "king", "moth", "wing", "chick", "shell"],
	["frog", "drum", "crab", "nest", "hand", "milk", "plum", "belt"],
]

## Common words that can't be sounded out yet. One new one at a time, always spoken whole.
const TRICKY: Array[String] = ["the", "Wren", "I", "my", "of", "no", "put", "he", "you", "said", "your", "be", "are"]

## Tiny stories, kept in their own file because they have their own licence. The last word of each line is for
## typing. Everything else can be sounded out or is a tricky word.
static var STORIES: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://stories/stories.json"))

## A quest's place in this list is how saved progress knows it, so new ones go at the end. ORDER is what she sees.
const STAGES: Array[Dictionary] = [
	{"id": "know", "title": "Know the letters", "say": "say_find"},
	{"id": "keys", "title": "Find the key", "say": "say_press"},
	{"id": "see", "title": "Type what you see", "say": "say_type"},
	{"id": "hear", "title": "Type what you hear", "say": "say_listen"},
	{"id": "story", "title": "Finish the story", "say": "say_story"},
	{"id": "capital", "title": "Big letters", "say": "say_capital"},
	{"id": "first", "title": "First sounds", "say": "say_first"},
	{"id": "missing", "title": "Missing letter", "say": "say_missing"},
	{"id": "read", "title": "Read and find", "say": "say_read"},
]
const KNOW := 0
const KEYS := 1
const SEE := 2
const HEAR := 3
const STORY := 4
const CAPITAL := 5
const FIRST := 6
const MISSING := 7
const READ := 8

## Easiest first: letters, then sounds inside words, then whole words, then sentences.
const ORDER: Array[int] = [KNOW, CAPITAL, FIRST, KEYS, MISSING, SEE, READ, HEAR, STORY]
## The quest to finish before each one opens. The new ones branch off, so nobody's open quests ever close.
const NEEDS := {CAPITAL: KNOW, FIRST: KNOW, KEYS: KNOW, MISSING: KEYS, SEE: KEYS, READ: SEE, HEAR: SEE, STORY: HEAR}

const PHRASES := {
	"say_find": "Find the letter",
	"say_press": "Press the key",
	"say_type": "Type the word",
	"say_listen": "Listen, then type the word",
	"say_well_done": "Well done! You did it!",
	"say_story": "Read the story. What is the last word?",
	"say_write": "Now write it with a pencil",
	"say_rest": "That's all for today. See you tomorrow!",
	"say_friend": "You found a new friend!",
	"say_choose": "Choose something for the castle",
	"say_shapes": "These are all the same letter",
	"say_capital": "Find the big letter",
	"say_first": "What sound does it start with?",
	"say_missing": "Which letter is missing?",
	"say_read": "Read the word. Then find the picture.",
}

## Letters children often mix up, offered as wrong answers so telling them apart gets practised.
const LOOKALIKES := {
	"a": ["o", "d", "e", "g"], "b": ["d", "p", "h"], "d": ["b", "a", "g"], "p": ["q", "b", "g"],
	"q": ["p", "g", "d"], "n": ["m", "u", "h"], "m": ["n", "w"], "u": ["n", "v"], "i": ["l", "j"],
	"l": ["i", "t"], "g": ["a", "q", "y"], "o": ["a", "c", "e"], "c": ["o", "e"], "e": ["c", "a"],
	"v": ["u", "w", "y"], "w": ["v", "m"], "f": ["t"], "t": ["f", "l"], "y": ["v", "g"], "h": ["n", "b"],
}

static func all_words() -> Array[String]:
	var out: Array[String] = []
	for group in WORD_SETS:
		for word in group:
			out.append(word)
	return out

## These can't be told apart by ear, so they are never offered against each other.
static func same_sound(one: String, two: String) -> bool:
	return one != two and one in ["c", "k"] and two in ["c", "k"]

## Pictures a child could fairly call by the other's name, so they are never offered together.
const ALIKE: Array = [["mug", "cup"], ["ant", "bug"], ["hen", "chick"], ["net", "web"]]

static func look_alike(one: String, two: String) -> bool:
	return ALIKE.any(func(pair): return one in pair and two in pair)

## Splits a word into the parts that each make one sound: "shell" is sh, e, ll.
static func parts_of(word: String) -> Array[String]:
	var out: Array[String] = []
	var i := 0
	while i < word.length():
		var two := word.substr(i, 2)
		var joined := two.length() == 2 and (two in PAIRS or two[0] == two[1])
		out.append(two if joined else word[i])
		i += out[-1].length()
	return out

static func sound_key(part: String) -> String:
	if part in ["ck", "qu"]:
		return {"ck": "sound_k", "qu": "sound_q"}[part]
	return "sound_" + (part if part in PAIRS else part[0])

static func sounds_in(word: String) -> Array:
	return parts_of(word).map(sound_key)

## The sound that the letter at this place belongs to.
static func sound_at(word: String, index: int) -> String:
	var at := 0
	for part in parts_of(word):
		at += part.length()
		if index < at:
			return sound_key(part)
	return ""

## What to say when the letter at this place is the next to type: its sound, or its name in words like "said"
## where the letters don't make their usual sounds.
static func cue(word: String, index: int, sounded: bool) -> String:
	return sound_at(word, index) if sounded else "name_" + word[index].to_lower()

static func story_words() -> Array[String]:
	var out: Array[String] = []
	for lines in STORIES.values():
		for line in lines:
			for word in line.to_lower().split(" "):
				if word not in out and word not in TRICKY and word not in all_words():
					out.append(word)
	return out

static func voice_text(key: String) -> String:
	if key.begins_with("sound_"):
		return "The sound of  " + key.trim_prefix("sound_")
	if key.begins_with("name_"):
		return "The name of  " + key.trim_prefix("name_")
	if key.begins_with("word_"):
		return key.trim_prefix("word_")
	if key.begins_with("line_"):
		var bits := key.split("_")
		return STORIES[bits[1]][int(bits[2])]
	return PHRASES.get(key, key)

## File names stay in small letters, so "I" is word_i.
static func word_key(word: String) -> String:
	return "word_" + word.to_lower()

## Everything a grown-up can record, most useful first.
static func voice_keys(theme_words: Array = []) -> Array[String]:
	var out: Array[String] = []
	var letters: Array = LETTERS.duplicate()
	letters.sort() # grown-ups look for a letter alphabetically, whatever order school teaches them in
	for letter in letters:
		out.append("sound_" + letter)
	for pair in PAIRS:
		if sound_key(pair) not in out:
			out.append(sound_key(pair))
	for letter in letters:
		out.append("name_" + letter)
	for word in theme_words + all_words() + TRICKY + story_words():
		if word_key(word) not in out:
			out.append(word_key(word))
	for phrase in PHRASES:
		out.append(phrase)
	for story in STORIES:
		for i in STORIES[story].size():
			out.append("line_%s_%d" % [story, i])
	return out
