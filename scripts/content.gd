class_name Content
## What there is to learn. Themes change how it looks, never what it teaches.

## The order most UK schools introduce letter sounds.
const LETTERS: Array[String] = ["s","a","t","p","i","n","m","d","g","o","c","k","e","u","r","h","b","f","l","j","v","w","x","y","z","q"]

## Each set opens once every word in the one before has been typed correctly.
const WORD_SETS: Array = [
	["ant", "pin", "pan", "tap", "cat", "dog"],
	["map", "pig", "hat", "sun", "hen", "cup"],
	["bed", "bus", "net", "egg", "nut", "pen"],
	["fox", "box", "van", "web", "leg", "log", "bug", "bag", "bat"],
]

const STAGES: Array[Dictionary] = [
	{"id": "know", "title": "Know the letters", "say": "say_find"},
	{"id": "keys", "title": "Find the key", "say": "say_press"},
	{"id": "see", "title": "Type what you see", "say": "say_type"},
	{"id": "hear", "title": "Type what you hear", "say": "say_listen"},
]

const PHRASES := {
	"say_find": "Find the letter",
	"say_press": "Press the key",
	"say_type": "Type the word",
	"say_listen": "Listen, then type the word",
	"say_well_done": "Well done! You did it!",
	"say_friend": "You found a new friend!",
	"say_shapes": "These are all the same letter",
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

static func voice_text(key: String) -> String:
	if key.begins_with("sound_"):
		return "The sound of  " + key.trim_prefix("sound_")
	if key.begins_with("word_"):
		return key.trim_prefix("word_")
	return PHRASES.get(key, key)

## Everything a grown-up can record, most useful first.
static func voice_keys(treasure: Array = []) -> Array[String]:
	var out: Array[String] = []
	for letter in LETTERS:
		out.append("sound_" + letter)
	for word in treasure:
		out.append("word_" + word)
	for word in all_words():
		out.append("word_" + word)
	for phrase in PHRASES:
		out.append(phrase)
	return out
