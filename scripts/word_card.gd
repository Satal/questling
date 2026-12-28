extends Control
## A picture beside a word, with one line per letter to fill in by typing.

var word := ""
var slots: Array[Label] = []
var picture: TextureRect
var wide := 0.0
var left := 0.0

func setup(new_word: String, texture: Texture2D, seen: bool, sounded := true) -> void:
	word = new_word
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pitch := minf(130.0, 720.0 / word.length())
	wide = 260.0 + word.length() * pitch
	left = 640.0 - wide / 2
	add_child(Ui.panel(Rect2(left, 40, wide, 240)))
	picture = Ui.picture(texture, Rect2(left + 25, 65, 190, 190))
	picture.visible = seen
	add_child(picture)
	for i in word.length():
		var spot := Rect2(left + 240 + i * pitch, 80, pitch - 15, 160)
		var slot := Ui.label(word[i] if seen else "", int(110 * minf(1.0, pitch / 115.0)), spot)
		slot.modulate.a = 0.3
		add_child(slot)
		slots.append(slot)
	# One line under each sound, so the two letters of "sh" share a line.
	var at := 0
	for part in Content.parts_of(word) if sounded else Array(word.split("")):
		var start := left + 240 + at * pitch
		add_child(Ui.panel(Rect2(start + 4, 230, part.length() * pitch - 23, 8), Ui.INK, 4))
		at += part.length()

## The letters in groups, one for each sound: "duck" is d, u, ck.
func sounds() -> Array:
	var out := []
	var at := 0
	for part in Content.parts_of(word):
		out.append(slots.slice(at, at + part.length()))
		at += part.length()
	return out

## An empty box where a letter is missing.
func leave_out(index: int) -> void:
	slots[index].text = ""
	var hole := Ui.panel(Rect2(Vector2(6, 14), slots[index].size - Vector2(12, 28)), Color(Look.color("accent"), 0.6), 16)
	hole.name = "Hole"
	hole.show_behind_parent = true
	slots[index].add_child(hole)

func fill(index: int) -> void:
	slots[index].text = word[index]
	if slots[index].has_node("Hole"):
		slots[index].get_node("Hole").visible = false
	slots[index].modulate.a = 1.0
	Ui.bounce(slots[index])
