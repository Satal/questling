extends Control
## An on-screen keyboard that looks like the real one: capitals on the keys, in the same rows.

const ROWS := ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
const KEY := Vector2(68, 60)
var keys := {}
var level := 0 # how much help is showing: 0 none, 1 a wide patch, 2 a small patch, 3 the key itself
var middle := "" # the middle of the patch: a neighbour of the right key, so the middle is not always the answer
var lit: Array[String] = []

const EXACT := 3
const BESIDE := KEY.x * 1.3 # reaches the keys that touch
const WIDE := KEY.x * 2.6

func _init() -> void:
	size = Vector2(760, 204)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for r in ROWS.size():
		for c in ROWS[r].length():
			var letter: String = ROWS[r][c]
			var cap := Ui.panel(Rect2(Vector2(20 + r * 24 + c * (KEY.x + 5), r * (KEY.y + 7)), KEY), Ui.CREAM, 14)
			cap.add_child(Ui.label(letter.to_upper(), 32, Rect2(Vector2.ZERO, KEY)))
			add_child(cap)
			keys[letter] = cap

func paint(letter: String, fill: Color) -> void:
	keys[letter].add_theme_stylebox_override("panel", Ui.box(fill, 14, Ui.INK if fill != Ui.CREAM else Color.TRANSPARENT, 4 if fill != Ui.CREAM else 0))

func near(letter: String, reach: float) -> Array[String]:
	var out: Array[String] = []
	for other in keys:
		if keys[other].position.distance_to(keys[letter].position) <= reach:
			out.append(other)
	return out

## Each call lights a smaller patch around the right key, until only the key is left.
## Returns true once the key itself is showing.
func narrow(letter: String) -> bool:
	level = mini(level + 1, EXACT)
	if level == 1:
		middle = near(letter, BESIDE).pick_random()
	unlight()
	lit.assign([letter] if level == EXACT else near(middle, WIDE if level == 1 else BESIDE))
	for key in lit:
		paint(key, Look.color("accent"))
	if level == EXACT:
		Ui.bounce(keys[letter], 1.25)
	return level == EXACT

func unlight() -> void:
	for key in lit:
		paint(key, Ui.CREAM)
	lit.clear()

func clear() -> void:
	unlight()
	level = 0

func flash(letter: String) -> void:
	if letter in keys:
		Ui.bounce(keys[letter])
