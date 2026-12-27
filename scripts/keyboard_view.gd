extends Control
## An on-screen keyboard that looks like the real one: capitals on the keys, in the same rows.

const ROWS := ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
const KEY := Vector2(68, 60)
var keys := {}
var hinted := ""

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

func hint(letter: String) -> void:
	clear()
	hinted = letter
	paint(letter, Look.color("accent"))
	Ui.bounce(keys[letter], 1.25)

func clear() -> void:
	if hinted:
		paint(hinted, Ui.CREAM)
	hinted = ""

func flash(letter: String) -> void:
	if letter in keys:
		Ui.bounce(keys[letter])
