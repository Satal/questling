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
	["pot", "cap", "tin", "mat", "rat", "tub", "bun"],
	["hat", "hen", "bed", "net", "pen", "egg", "leg", "log"],
	["hut", "hug", "lid", "bib", "peg", "gem"],
	["van", "web", "fox", "box", "wig", "yak", "jug"],
	["jam", "jet", "mug", "mop", "fan", "zip", "bin", "rug"],
	["ship", "fish", "duck", "sock", "shed", "rock", "lock", "king", "moth", "wing", "chick", "shell", "bell", "doll"],
	["frog", "drum", "crab", "nest", "hand", "milk", "plum", "belt", "tent", "slug", "twig"],
]

## Words to put together by ear alone. The first ones start with a sound that can be stretched, which is easiest.
const TALK_SETS: Array = [
	["sun", "map", "net", "leg", "fan", "mop"],
	["mug", "van", "log", "zip", "rug", "nut", "mat", "rat", "lid"],
	["fish", "ship", "shed", "rock", "lock", "cat", "dog", "hat", "bed", "pig", "bus", "hen"],
	["pot", "cap", "bag", "tub", "jam", "web", "wig", "yak", "gem", "hug", "duck", "king", "peg", "bun"],
]

## Common words that can't be sounded out yet. One new one at a time, always spoken whole.
const TRICKY: Array[String] = ["the", "Wren", "I", "my", "of", "no", "put", "he", "you", "said", "your", "be", "are"]

## Tiny stories, kept in their own file because they have their own licence. The last word of each line is for
## typing. Everything else can be sounded out or is a tricky word.
static var STORIES: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://stories/stories.json"))

## A quest's place in this list is how saved progress knows it, so new ones go at the end. ORDER is what she sees.
const STAGES: Array[Dictionary] = [
	{"id": "know", "face": "a", "title": "Know the letters", "say": "say_find"},
	{"id": "keys", "face": "⌨️", "title": "Find the key", "say": "say_press"},
	{"id": "see", "face": "cat", "title": "Type what you see", "say": "say_type"},
	{"id": "hear", "face": "🔊", "title": "Type what you hear", "say": "say_listen"},
	{"id": "story", "face": "📖", "title": "Finish the story", "say": "say_story"},
	{"id": "capital", "face": "Aa", "title": "Big letters", "say": "say_capital"},
	{"id": "first", "face": "s...", "title": "First sounds", "say": "say_first"},
	{"id": "missing", "face": "c_t", "title": "Missing letter", "say": "say_missing"},
	{"id": "read", "face": "🔍", "title": "Read and find", "say": "say_read"},
	{"id": "count", "face": "1 2 3", "title": "Count them"},
	{"id": "compare", "face": "●● ●", "title": "More or fewer"},
	{"id": "change", "face": "+1", "title": "One more, one less"},
	{"id": "next", "face": "1 _ 3", "title": "Missing number"},
	{"id": "tens", "face": "10", "title": "Tens and ones"},
	{"id": "hundreds", "face": "100", "title": "Hundreds"},
	{"id": "bonds", "face": "5 10", "title": "Make 5 and 10"},
	{"id": "add", "face": "2 + 1", "title": "Adding"},
	{"id": "take", "face": "3 − 1", "title": "Taking away"},
	{"id": "talk", "face": "s-u-n", "title": "Sound talk", "say": "say_talk"},
	{"id": "pattern", "face": "● ■ ●", "title": "Patterns"},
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
const COUNT := 9
const COMPARE := 10
const CHANGE := 11
const NEXT := 12
const TENS := 13
const HUNDREDS := 14
const BONDS := 15
const ADD := 16
const TAKE := 17
const TALK := 18
const PATTERN := 19

## Easiest first: letters, then hearing the sounds inside words, then whole words, then sentences.
const ORDER: Array[int] = [KNOW, CAPITAL, FIRST, TALK, MISSING, KEYS, SEE, READ, HEAR, STORY]
## Knowing numbers, from counting to hundreds.
const NUMBER_ORDER: Array[int] = [COUNT, PATTERN, COMPARE, NEXT, TENS, HUNDREDS]
## Changing them: by one, then making 5, then adding and taking away, the order many Reception classes follow.
const SUM_ORDER: Array[int] = [CHANGE, BONDS, ADD, TAKE]
const ALL_NUMBERS: Array[int] = NUMBER_ORDER + SUM_ORDER
## What to choose from on opening the game. Each has its own page of quests.
const WORLDS: Array[Dictionary] = [
	{"id": "letters", "title": "Letters", "face": "abc", "order": ORDER},
	{"id": "numbers", "title": "Numbers", "face": "123", "order": NUMBER_ORDER},
	{"id": "sums", "title": "Sums", "face": "+ −", "order": SUM_ORDER},
]
## The quest to finish before each one opens. The new ones branch off, so nobody's open quests ever close.
const NEEDS := {CAPITAL: KNOW, FIRST: KNOW, TALK: KNOW, KEYS: KNOW, MISSING: KNOW, SEE: KEYS, READ: SEE, HEAR: SEE, STORY: HEAR,
	COMPARE: COUNT, CHANGE: COUNT, BONDS: CHANGE, ADD: BONDS, TAKE: ADD, NEXT: COUNT, TENS: NEXT, HUNDREDS: TENS}

## Which page a quest is on.
static func world_of(stage: int) -> Dictionary:
	return WORLDS.filter(func(world): return stage in world["order"])[0]

## The quests that follow this one on its page.
static func after(stage: int) -> Array:
	var order: Array = world_of(stage)["order"]
	return order.slice(order.find(stage) + 1)

## The questions in each number quest, in small sets. Like the word sets, each opens once every question in the one
## before has been answered. "3v1" is three beside one, "4-" is one less than four, "3/5" is making five from three.
const NUMBER_SETS := {
	# A pattern is the part that repeats. Red and green are never together, as some children can't tell them apart.
	"pattern": [["red blue", "yellow green", "cat dog", "circle square", "big small"], ["red red blue", "green yellow yellow", "duck duck fish", "circle square square"], ["red blue yellow", "circle square triangle", "cat dog pig"]],
	"count": [["1", "2", "3", "4", "5"], ["6", "7", "8", "9", "10"]],
	"compare": [["1v3", "1v4", "2v4", "2v5", "1v5", "3v5"], ["1v2", "2v3", "3v4", "4v5"], ["3v6", "5v8", "6v10", "4v9", "6v7", "7v9", "9v10"]],
	"change": [["1+", "2+", "3+", "4+"], ["2-", "3-", "4-", "5-"], ["5+", "6+", "7+", "8+", "9+"], ["6-", "7-", "8-", "9-", "10-"]],
	"next": [["2", "3", "4", "5"], ["6", "7", "8", "9"], ["10", "11", "12", "13", "14"], ["15", "16", "17", "18", "19"]],
	"tens": [["11", "12", "13"], ["14", "15", "16", "17", "18", "19", "20"], ["30", "40", "50"], ["60", "70", "80", "90", "100"], ["21", "25", "32", "46", "54", "63", "78", "87", "99"]],
	"hundreds": [["100", "200", "300"], ["400", "500", "600", "700", "800", "900"], ["110", "120", "150", "230", "340"], ["111", "123", "205", "246", "352", "471", "508", "999"]],
	"bonds": [["1/5", "2/5", "3/5", "4/5"], ["5/10", "6/10", "7/10", "8/10", "9/10"], ["1/10", "2/10", "3/10", "4/10"]],
	"add": [["1+1", "2+1", "1+2", "2+2", "3+1", "1+3"], ["3+2", "2+3", "4+1", "1+4"], ["5+1", "3+3", "5+2", "4+4", "5+3", "5+4", "5+5"], ["6+2", "7+1", "4+3", "6+3", "8+2", "7+3"]],
	"take": [["2-1", "3-1", "3-2", "4-1", "5-1"], ["4-2", "4-3", "5-2", "5-3", "5-4"], ["6-1", "7-2", "8-1", "10-5", "10-1"], ["6-3", "8-4", "9-3", "7-5", "10-3", "9-4"]],
}

const PHRASES := {
	"say_find": "Find the letter",
	"say_press": "Press the key",
	"say_type": "Type the word",
	"say_listen": "Listen, then type the word",
	"say_well_done": "Well done! You did it!",
	"say_story": "Read the story. What is the last word?",
	"say_write": "Now write it with a pencil",
	"say_rest": "That's all for today. See you tomorrow!",
	"say_later": "That's all for now. See you soon!",
	"say_friend": "You found a new friend!",
	"say_choose": "Choose something for the castle",
	"say_shapes": "These are all the same letter",
	"say_capital": "Find the big letter",
	"say_first": "What sound does it start with?",
	"say_missing": "Which letter is missing?",
	"say_talk": "Listen to the sounds. Which word do they make?",
	"say_visit": "Who shall we visit?",
	"say_read": "Read the word. Then find the picture.",
	"say_count": "How many can you see?",
	"say_most": "Which one has more?",
	"say_fewer": "Which one has fewer?",
	"say_more": "What is one more than",
	"say_less": "What is one less than",
	"say_make5": "How many more to make five?",
	"say_make10": "How many more to make ten?",
	"say_add": "How many altogether?",
	"say_left": "How many are left?",
	"say_next": "Which number is missing?",
	"say_number": "What number is this?",
	"say_together": "Let's count together",
	"say_thats": "That's",
	"say_looking": "We're looking for",
	"say_for": "for",
	"say_pattern": "What comes next?",
	"say_who": "Who's playing?",
	"say_your_turn": "Your turn!",
	"say_roll": "Roll the dice!",
}

## Something to remember each sound by: "n for nanny". The words at the end only finish with their sound, so they are
## said without the "for".
const LETTER_WORDS := {
	"a": "ant", "b": "bus", "c": "cat", "d": "dog", "e": "egg", "f": "fish", "g": "goat", "h": "hat", "i": "igloo",
	"j": "jam", "k": "king", "l": "log", "m": "mug", "n": "nanny", "o": "octopus", "p": "pig", "q": "queen", "r": "rat",
	"s": "sun", "t": "tent", "u": "umbrella", "v": "van", "w": "web", "y": "yak", "z": "zip", "sh": "ship", "ch": "chick",
	"qu": "queen", "x": "box", "th": "moth", "ng": "wing", "ck": "duck",
}
const SOUND_LAST: Array[String] = ["x", "th", "ng", "ck"]
const PATTERN_WORDS: Array[String] = ["red", "blue", "green", "yellow", "circle", "square", "triangle", "big", "small"]

static func letter_words(letter: String) -> Array:
	if letter not in LETTER_WORDS:
		return [sound_key(letter)]
	return [sound_key(letter)] + ([] if letter in SOUND_LAST else ["say_for"]) + [word_key(LETTER_WORDS[letter])]

## Letters children often mix up, offered as wrong answers so telling them apart gets practised.
const LOOKALIKES := {
	"a": ["o", "d", "e", "g"], "b": ["d", "p", "h"], "d": ["b", "a", "g"], "p": ["q", "b", "g"],
	"q": ["p", "g", "d"], "n": ["m", "u", "h"], "m": ["n", "w"], "u": ["n", "v"], "i": ["l", "j"],
	"l": ["i", "t"], "g": ["a", "q", "y"], "o": ["a", "c", "e"], "c": ["o", "e"], "e": ["c", "a"],
	"v": ["u", "w", "y"], "w": ["v", "m"], "f": ["t"], "t": ["f", "l"], "y": ["v", "g"], "h": ["n", "b"],
}

## Vowels that are easy to tell apart by ear, for choosing a middle letter: never e beside i, or o beside u.
const FAR_VOWELS := {"a": ["i", "o"], "i": ["a", "o"], "o": ["i", "a"], "e": ["o", "u"], "u": ["i", "e"]}
## Consonants that sound much the same, never offered against each other for a missing letter.
const SOUNDS_NEAR: Array[String] = ["bp", "dt", "gckqx", "mn", "fv", "szx", "wr", "jgy"]

static func near(one: String, two: String) -> bool:
	return one in LOOKALIKES.get(two, []) or two in LOOKALIKES.get(one, []) or SOUNDS_NEAR.any(func(group): return one in group and two in group)

## Words whose first and last sounds are each a single letter, so either can be left out.
static func gap_sets() -> Array:
	var kept := WORD_SETS.map(func(group): return group.filter(func(word): return parts_of(word)[0].length() == 1 and parts_of(word)[-1].length() == 1))
	return kept.filter(func(group): return group.size() > 0)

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
const ALIKE: Array = [["mug", "cup"], ["ant", "bug"], ["hen", "chick"], ["net", "web"], ["pot", "pan"], ["pot", "lid"],
	["pot", "tin"], ["cap", "hat"], ["mat", "rug"], ["jug", "mug"], ["jug", "cup"], ["slug", "bug"], ["twig", "log"], ["hut", "shed"]]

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

const UNITS: Array[String] = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]
const TENS_NAMES := {30: "thirty", 40: "forty", 50: "fifty", 60: "sixty", 70: "seventy", 80: "eighty", 90: "ninety"}
const JOINS := {"num_and": "and", "num_takeaway": "take away", "num_makes": "makes"}

## The recordings that say a number up to 999: 342 is "three hundred", "and", "forty", "two".
static func number_keys(number: int) -> Array:
	var out := []
	if number >= 100:
		out.append("num_%d" % (number / 100 * 100))
		number %= 100
		if number == 0:
			return out
		out.append("num_and")
	if number <= 20:
		return out + ["num_%d" % number]
	out.append("num_%d" % (number / 10 * 10))
	if number % 10:
		out.append("num_%d" % (number % 10))
	return out

static func number_voice_keys() -> Array[String]:
	var out: Array[String] = []
	for number in range(0, 21) + range(30, 100, 10) + range(100, 1000, 100):
		out.append("num_%d" % number)
	out.append_array(JOINS.keys())
	return out

static func voice_text(key: String) -> String:
	if key in JOINS:
		return JOINS[key]
	if key.begins_with("num_"):
		var number := key.trim_prefix("num_").to_int()
		if number >= 100:
			return UNITS[number / 100] + " hundred"
		return UNITS[number] if number <= 20 else TENS_NAMES[number]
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
	out.append_array(number_voice_keys())
	for word in theme_words + all_words() + TRICKY + story_words() + LETTER_WORDS.values() + PATTERN_WORDS:
		if word_key(word) not in out:
			out.append(word_key(word))
	for phrase in PHRASES:
		out.append(phrase)
	for story in STORIES:
		for i in STORIES[story].size():
			out.append("line_%s_%d" % [story, i])
	return out
