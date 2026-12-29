extends Node
## The current theme: a folder in res://themes holding theme.json and the same list of pictures.

const FALLBACK := "princess"
var id := ""
var info := {}
## Handwritten-style "a", as taught in schools. Loaded late so a fresh checkout can import it first.
@onready var letter_font: Font = load("res://fonts/Andika-R.ttf")

func _ready() -> void:
	use(Save.data["theme"])

func available() -> Array[String]:
	var out: Array[String] = []
	for folder in DirAccess.get_directories_at("res://themes"):
		if FileAccess.file_exists("res://themes/%s/theme.json" % folder):
			out.append(folder)
	return out

func use(theme_id: String) -> void:
	id = theme_id if theme_id in available() else FALLBACK
	info = JSON.parse_string(FileAccess.get_file_as_string("res://themes/%s/theme.json" % id))

func title(theme_id: String) -> String:
	return JSON.parse_string(FileAccess.get_file_as_string("res://themes/%s/theme.json" % theme_id))["title"]

func color(key: String) -> Color:
	return Color(info["colors"][key])

## Longer, exciting words that belong to this theme, such as "princess".
func treasure_words() -> Array:
	return info.get("words", {}).keys()

## Treasure words that can be sounded out like any other, such as "ring".
func sounds_out(word: String) -> bool:
	return word in info.get("sounded", [])

## Things to add to the castle: the word to type, its price in crystals, and where it goes.
func decorations() -> Array:
	return info.get("decorations", [])

## Every word this theme adds, for recording.
func theme_words() -> Array:
	return treasure_words() + decorations().map(func(item): return item["word"])

func friends() -> Array:
	return info.get("friends", [])

## A theme needs only `hero_idle`, `goal`, `reward` and `background`; missing poses and scenes borrow those.
func picture(key: String) -> Texture2D:
	var spare := key
	if key.begins_with("hero_"):
		spare = "hero_idle"
	elif key == "home" or key.begins_with("background_"):
		spare = "background"
	for name in [key, spare]:
		var file := "res://themes/%s/%s.png" % [id, name]
		if ResourceLoader.exists(file):
			return load(file)
	return null

## Numbered pictures, such as `hero_sword_1` onwards. Empty if a theme has none.
func frames(key: String) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	while has_picture("%s_%d" % [key, out.size() + 1]):
		out.append(picture("%s_%d" % [key, out.size() + 1]))
	return out

## The pictures of one full walking loop, `hero_walk_1` onwards, or just `hero_walk` if a theme has no loop.
func walk_frames() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	out.append_array(frames("hero_walk"))
	if out.is_empty():
		out.append(picture("hero_walk"))
	return out

## A friend drawn mid-leap, `friend_fox_jump`, to the same scale as the standing picture. Optional.
func leap(friend: String) -> Texture2D:
	var key := "friend_%s_jump" % friend
	return picture(key) if has_picture(key) else null

func has_picture(key: String) -> bool:
	return ResourceLoader.exists("res://themes/%s/%s.png" % [id, key])

## A picture to enjoy once a story has been read, if it has one.
func story_picture(story: String) -> Texture2D:
	var file := "res://stories/%s.jpg" % story
	return load(file) if story and ResourceLoader.exists(file) else null

func word_picture(word: String) -> Texture2D:
	if word in treasure_words():
		return picture(info["words"][word])
	var file := "res://assets/words/%s.png" % word
	return load(file) if ResourceLoader.exists(file) else null
