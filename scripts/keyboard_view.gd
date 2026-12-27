extends Control
## The whole keyboard, laid out like the real one so she can match the two. Only the letters stand out;
## every other key is there, but faint.

const TOP := 498.0
const GAP := 4.0
const FAINT := 0.55
## Where each row's first ordinary key sits, in key widths. The last row is different on UK and US keyboards.
const STARTS := [0.0, 1.5, 1.75, 2.25]
## Each key's symbols, the shifted one second.
const UK := [
	["`¬", "1!", "2\"", "3£", "4$", "5%", "6^", "7&", "8*", "9(", "0)", "-_", "=+"],
	["q", "w", "e", "r", "t", "y", "u", "i", "o", "p", "[{", "]}"],
	["a", "s", "d", "f", "g", "h", "j", "k", "l", ";:", "'@", "#~"],
	["\\|", "z", "x", "c", "v", "b", "n", "m", ",<", ".>", "/?"],
]
const US := [
	["`~", "1!", "2@", "3#", "4$", "5%", "6^", "7&", "8*", "9(", "0)", "-_", "=+"],
	["q", "w", "e", "r", "t", "y", "u", "i", "o", "p", "[{", "]}", "\\|"],
	["a", "s", "d", "f", "g", "h", "j", "k", "l", ";:", "'\""],
	["z", "x", "c", "v", "b", "n", "m", ",<", ".>", "/?"],
]
## The same places on any other keyboard with a tall Enter key, for asking the computer what is printed there.
const PLACES := [
	[KEY_QUOTELEFT, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL],
	[KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P, KEY_BRACKETLEFT, KEY_BRACKETRIGHT],
	[KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_SEMICOLON, KEY_APOSTROPHE, KEY_BACKSLASH],
	[KEY_SECTION, KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_M, KEY_COMMA, KEY_PERIOD, KEY_SLASH],
]
var unit := Vector2(62, 43) # one ordinary key and the gap beside it
var keys := {} # the letters
var others: Array[Panel] = [] # everything else
var level := 0 # how much help is showing: 0 none, 1 a wide patch, 2 a small patch, 3 the key itself
var middle := "" # the middle of the patch: a neighbour of the right key, so the middle is not always the answer
var lit: Array[String] = []

const EXACT := 3
const BESIDE := 1.3 # reaches the keys that touch, in key widths
const WIDE := 2.4

func _init(rows: Array = detect()) -> void:
	# Real keys are square. Wide screens only have room for flatter ones.
	# On taller screens the game sits in the middle, so half of the extra height is below it.
	var screen: float = Engine.get_main_loop().root.get_visible_rect().size.y
	var room := (screen + 720) / 2 - TOP - 8
	unit.y = clampf(room / 5, 43, unit.x)
	position = Vector2(175, TOP)
	size = Vector2(15, 5) * unit
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Ui.panel(Rect2(Vector2.ONE * -8, size + Vector2.ONE * (16 - GAP)), Color(Ui.CREAM.darkened(0.2), 0.8), 16))
	var tall_enter: bool = rows[1].size() == 12
	for r in rows.size():
		var x: float = STARTS[r]
		if r == 3 and tall_enter:
			x = 1.25
		if r > 0:
			add_key(["", "Tab", "Caps", "Shift"][r], 0, r, x)
		for symbols: String in rows[r]:
			var wide := 1.5 if r == 1 and x > 13.0 else 1.0
			add_key(symbols, x, r, wide)
			x += wide
		if r == 0:
			add_key("←", x, r, 15 - x)
		elif r == 1 and tall_enter:
			add_key("Enter", 13.75, r, 1.25, 2)
		elif r == 2 and not tall_enter:
			add_key("Enter", x, r, 15 - x)
		elif r == 3:
			add_key("Shift", x, r, 15 - x)
	var at := 0.0
	for key in [["Ctrl", 1.5], ["", 1.0], ["Alt", 1.25], ["", 6.25], ["Alt", 1.25], ["", 1.25], ["Ctrl", 2.5]]:
		add_key(key[0], at, 4, key[1])
		at += key[1]

## The layout this computer is set to. A computer can't say what shape its keyboard is, so that is a guess from the layout.
static func detect() -> Array:
	if DisplayServer.get_name() == "headless" or DisplayServer.keyboard_get_layout_count() == 0:
		return UK
	var title := DisplayServer.keyboard_get_layout_name(DisplayServer.keyboard_get_current_layout())
	if title.strip_edges() == "":
		return UK
	return chart(title, func(place: Key) -> String:
		var code := DisplayServer.keyboard_get_label_from_physical(place)
		return char(code).to_lower() if code > 32 and code < KEY_SPECIAL else "")

static func chart(title: String, printed: Callable) -> Array:
	for name in ["UK", "United Kingdom", "British"]:
		if name in title:
			return UK
	if "US" in title or "United States" in title:
		return US
	var rows := PLACES.map(func(row): return row.map(printed))
	var found := []
	for row in rows:
		found.append_array(row)
	# Without all 26 letters the hints would break, so fall back to a layout that has them.
	return rows if Content.LETTERS.all(func(letter): return found.count(letter) == 1) else US

func add_key(symbols: String, x: float, row: int, wide: float, tall := 1) -> void:
	var space := Rect2(Vector2(x, row) * unit, Vector2(wide, tall) * unit - Vector2.ONE * GAP)
	var cap := Ui.panel(space, Ui.CREAM, 10)
	var face := Rect2(Vector2.ZERO, space.size)
	add_child(cap)
	if symbols in Content.LETTERS:
		cap.add_child(Ui.label(symbols.to_upper(), int(face.size.y * 0.58), face))
		keys[symbols] = cap
		return
	cap.modulate.a = FAINT
	others.append(cap)
	if symbols.length() == 2:
		cap.add_child(Ui.label(symbols[0], 18, Rect2(0, 0, face.size.x * 0.56, face.size.y)))
		cap.add_child(Ui.label(symbols[1], 18, Rect2(face.size.x * 0.44, 0, face.size.x * 0.56, face.size.y)))
	else:
		cap.add_child(Ui.label(symbols, 18 if symbols.length() == 1 else 15, face))

func paint(letter: String, fill: Color) -> void:
	keys[letter].add_theme_stylebox_override("panel", Ui.box(fill, 10, Ui.INK if fill != Ui.CREAM else Color.TRANSPARENT, 4 if fill != Ui.CREAM else 0))

func near(letter: String, reach: float) -> Array[String]:
	var out: Array[String] = []
	for other in keys:
		if ((keys[other].position - keys[letter].position) / unit).length() <= reach:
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
