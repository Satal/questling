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

## A theme needs only `hero_idle`; missing poses borrow it.
func picture(key: String) -> Texture2D:
	for name in [key, "hero_idle" if key.begins_with("hero_") else key]:
		var file := "res://themes/%s/%s.png" % [id, name]
		if ResourceLoader.exists(file):
			return load(file)
	return null

func word_picture(word: String) -> Texture2D:
	return load("res://assets/words/%s.png" % word)
