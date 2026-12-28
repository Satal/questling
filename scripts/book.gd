extends Control
## My book: the sounds she knows, then every word she has read or spelt by herself. Touching one says it. Words still
## to come are only empty spaces, so nothing here ever looks like a mistake.

signal closed

const ACROSS := 5
var pages: Array = [] # each is a list of words; the first page is the sounds
var page := 0
var lit: Array = []

func _ready() -> void:
	name = "Book"
	pages = [Save.letters() + Content.PAIRS]
	for group in Content.WORD_SETS + [Look.treasure_words(), Content.TRICKY]:
		if group.any(Save.in_book):
			pages.append(group)
	Voice.started.connect(func(place): Ui.light(lit, place))
	show_page()

func turn(by: int) -> void:
	page = posmod(page + by, pages.size())
	show_page()

func show_page() -> void:
	Voice.stop()
	lit = []
	for child in get_children():
		remove_child(child)
		child.queue_free()
	add_child(Ui.panel(Rect2(130, 20, 1020, 684)))
	add_child(Ui.label("My sounds" if page == 0 else "My words", 48, Rect2(130, 24, 1020, 76)))
	add_child(Ui.button("Home", 26, Rect2(150, 34, 120, 60), func(): closed.emit(), Look.color("accent")))
	if pages.size() > 1:
		var back := Ui.button("←", 60, Rect2(16, 290, 100, 140), turn.bind(-1), Look.color("tile_0"))
		var on := Ui.button("→", 60, Rect2(1164, 290, 100, 140), turn.bind(1), Look.color("tile_1"))
		on.name = "On"
		add_child(back)
		add_child(on)
	var items: Array = pages[page]
	for i in items.size():
		if page == 0:
			add_sound(items[i], Rect2(172 + (i % 7) * 135, 108 + (i / 7) * 117, 125, 107))
		else:
			add_word(items[i], Rect2(160 + (i % ACROSS) * 194, 110 + (i / ACROSS) * 196, 184, 186))

func add_sound(sound: String, spot: Rect2) -> void:
	if Save.entry("letters", sound)["right"] == 0:
		add_child(Ui.panel(spot, Color(Ui.INK, 0.06), 20))
		return
	var tile := Ui.button("", 30, spot, func(): pass, Look.color("tile_2"))
	var face := Ui.label(sound, 64, Rect2(Vector2.ZERO, spot.size))
	tile.name = sound
	tile.add_child(face)
	tile.pressed.connect(say.bind([Content.sound_key(sound)], [[face]]))
	add_child(tile)

func add_word(word: String, spot: Rect2) -> void:
	if not Save.in_book(word):
		add_child(Ui.panel(spot, Color(Ui.INK, 0.06), 20))
		return
	var tile := Ui.button("", 30, spot, func(): pass, Look.color("tile_3"))
	tile.name = word
	var tricky := word in Content.TRICKY
	if not tricky:
		tile.add_child(Ui.picture(Look.word_picture(word), Rect2(37, 10, 110, 110)))
	var whole := tricky or (word in Look.treasure_words() and not Look.sounds_out(word))
	var row := HBoxContainer.new()
	row.position = Vector2(0, 50 if tricky else 122)
	row.size = Vector2(spot.size.x, 56)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 1)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(row)
	var parts: Array = []
	for part in [word] if whole else Content.parts_of(word):
		var face := Ui.label(part, 40 if word.length() < 6 else 34, Rect2())
		row.add_child(face)
		parts.append([face])
	tile.pressed.connect(say.bind([Content.word_key(word)] if whole else Content.sounds_in(word) + [Content.word_key(word)], parts))
	add_child(tile)

func say(keys: Array, parts: Array) -> void:
	Ui.light(lit, -1)
	lit = parts
	Voice.say(keys, 0.12)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and event.keycode in [KEY_LEFT, KEY_RIGHT]:
		get_viewport().set_input_as_handled()
		turn(1 if event.keycode == KEY_RIGHT else -1)
