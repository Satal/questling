extends "res://scripts/quest.gd"
## A pattern that repeats, and what comes next. The first few are said aloud as a chant, because hearing "red, blue, red,
## blue" is how most children first feel a pattern. After that she reads them herself, unless she asks.

const COLOURS := {"red": Color("D9534A"), "blue": Color("4A8FD0"), "green": Color("5FAE62"), "yellow": Color("F2C230")}
const SHAPES: Array[String] = ["circle", "square", "triangle"]
const CHANTED := 3 # questions

var item := ""
var forced := "" # for tests: ask this one
var unit: Array = [] # the part that repeats
var line: Array = [] # everything shown
var things: Array[Control] = []
var gap: Panel

func ask() -> void:
	start_question()
	things.clear()
	item = forced if forced else next_from("pattern", Save.number_pool("pattern"))
	unit = Array(item.split(" "))
	line = []
	# Twice through is enough to see it, then it stops in a different place each time.
	for i in unit.size() * 2 + step % unit.size():
		line.append(unit[i % unit.size()])
	target = unit[line.size() % unit.size()]
	task.add_child(Ui.panel(Rect2(190, 60, 850, 200)))
	var size := minf(120.0, 810.0 / (line.size() + 1))
	var left := 615.0 - size * (line.size() + 1) / 2
	for i in line.size() + 1:
		var spot := Rect2(left + i * size, 160 - size / 2, size, size)
		if i < line.size():
			things.append(thing(line[i], spot.grow(-size * 0.09)))
			task.add_child(things[-1])
		else:
			gap = Ui.panel(spot.grow(-3), Color.WHITE, 18)
			gap.add_child(Ui.label("?", int(size * 0.6), Rect2(Vector2.ZERO, gap.size)))
			task.add_child(gap)
	add_listen_button(Rect2(1060, 110, 100, 100))
	add_choices()
	busy = false
	if step < CHANTED:
		chant()
	else:
		speak(["say_pattern"])

func prompt() -> Array:
	return line.map(Content.word_key) + ["say_pattern"]

## The Listen button always says all of it.
func listen_again() -> void:
	chant()

## Says the pattern, with each part bouncing as it is named.
func chant(before: Array = []) -> void:
	speak(before + prompt(), 0.0, before.map(func(_key): return []) + things.map(func(one): return [one]))

## Everything in the pattern, and one more thing of the same sort.
func add_choices() -> void:
	var options: Array = []
	for part in unit:
		if part not in options:
			options.append(part)
	if options.size() < 3 and unit[0] != "big":
		var others: Array = COLOURS.keys() if unit[0] in COLOURS else SHAPES.duplicate() if unit[0] in SHAPES else ["cat", "dog", "pig", "duck", "fish"]
		others = others.filter(func(other): return other not in options and not ("red" in options and other == "green") and not ("green" in options and other == "red"))
		options.append(others.pick_random())
	options.shuffle()
	for i in options.size():
		var choice := Ui.button("", 30, Rect2(652.5 - options.size() * 117.5 + i * 235, 505, 210, 195), answer.bind(options[i]))
		choice.add_child(thing(options[i], Rect2(35, 10, 140, 140)))
		choice.add_child(Ui.label(str(i + 1), 26, Rect2(0, 154, 210, 38)))
		task.add_child(choice)
		cards[options[i]] = choice

## A bead, a shape, a big or small star, or a picture.
static func thing(what: String, rect: Rect2) -> Control:
	if what not in COLOURS and what not in SHAPES and what not in ["big", "small"]:
		return Ui.picture(Look.word_picture(what), rect)
	var node := Control.new()
	node.position = rect.position
	node.size = rect.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.draw.connect(func():
		var fill: Color = COLOURS.get(what, Color("B58AD6") if what in SHAPES else Color("F2B84B"))
		var middle := node.size / 2
		var half := minf(middle.x, middle.y) * (0.5 if what == "small" else 1.0) - 3
		var points := PackedVector2Array()
		match what:
			"square": points = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
			"triangle": points = [Vector2(0, -1), Vector2(1, 0.85), Vector2(-1, 0.85)]
			"big", "small":
				for i in 10:
					points.append(Vector2.UP.rotated(i * PI / 5) * (1.0 if i % 2 == 0 else 0.5))
			_:
				for i in 48:
					points.append(Vector2.UP.rotated(i * PI / 24))
		var reach := half * (0.88 if what == "square" else 1.0)
		for i in points.size():
			points[i] = middle + points[i] * reach
		node.draw_colored_polygon(points, fill)
		points.append(points[0])
		node.draw_polyline(points, Ui.INK, minf(4.0, node.size.x / 14), true))
	return node

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or event.unicode == 0:
		return
	if finished:
		if event.unicode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			onwards()
		return
	var number := char(event.unicode).to_int() - 1
	if number >= 0 and number < cards.size() and not cards.values()[number].disabled:
		get_viewport().set_input_as_handled()
		answer(cards.keys()[number])

func answer(chosen: String) -> void:
	if busy:
		return
	waited = 0.0
	if chosen != target:
		mistakes += 1
		cards[chosen].disabled = true
		hero.texture = Look.picture("hero_think")
		Voice.effect("soft")
		if mistakes >= HINT_AFTER_WRONG or cards.size() == 2:
			helped = true
			Ui.bounce(cards[target], 1.25)
		chant(["say_thats", Content.word_key(chosen)])
		return
	Save.record("pattern", item, first_time())
	for other in cards:
		cards[other].visible = other == target
	for child in gap.get_children():
		child.queue_free()
	var found := thing(target, Rect2(Vector2.ZERO, gap.size).grow(-gap.size.x * 0.06))
	gap.add_child(found)
	Ui.bounce(gap, 1.3)
	# The last time round, with her answer finishing it.
	var words: Array = line.slice(1 - unit.size()).map(Content.word_key) + [Content.word_key(target)]
	celebrate(words, maxf(0.9, Voice.length_of(words) - 0.4))

## Something to carry on with a pencil.
func to_write() -> String:
	return "o x o"

func _process(delta: float) -> void:
	if busy or finished or helped or Voice.talking():
		return
	waited += delta
	if waited > HINT_AFTER_SECONDS:
		waited = 0.0
		chant()
