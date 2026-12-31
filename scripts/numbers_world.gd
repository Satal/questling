extends "res://scripts/quest.gd"
## Counting, adding, taking away, tens and hundreds. Every question is shown with things to count, and touching them
## counts them aloud. The sum in figures sits underneath, so the two are always seen together.

const FIELD := Rect2(250, 24, 780, 286)
## Pictures that are easy to count: one clear shape, and nothing inside it to count by mistake.
const COUNTABLE: Array[String] = ["duck", "egg", "hat", "fish", "cup", "sock", "nut", "frog", "pig", "cat", "hen", "bug"]
## Where the dots sit on a dice, so small numbers are seen at a glance. Places are parts of the box.
const DICE := {
	1: [Vector2(0.5, 0.5)], 2: [Vector2(0.2, 0.2), Vector2(0.8, 0.8)],
	3: [Vector2(0.15, 0.15), Vector2(0.5, 0.5), Vector2(0.85, 0.85)],
	4: [Vector2(0.2, 0.02), Vector2(0.8, 0.02), Vector2(0.2, 0.98), Vector2(0.8, 0.98)],
	5: [Vector2(0.12, 0.02), Vector2(0.88, 0.02), Vector2(0.5, 0.5), Vector2(0.12, 0.98), Vector2(0.88, 0.98)],
}
const PLACES: Array[Color] = [Color("F2B84B"), Color("6FB7E0"), Color("B58AD6")] # ones, tens, hundreds

var kind := "" # which quest, as a name: "count", "add" and so on
var item := "" # the question, as written in Content.NUMBER_SETS
var question: Array = []
var ending: Array = [] # what to say once it is right
var things: Array[Control] = [] # what can be counted, in order
var worth: Array[int] = [] # how much each one counts for
var counted: Array[Control] = []
var total := 0
var typed := ""
var sum: Label
var answer_text := ""
var round_number := 0 # so that helping stops when the question changes

func get_ready() -> void:
	kind = Content.STAGES[stage_index]["id"]

func ask() -> void:
	start_question()
	round_number += 1
	things.clear()
	worth.clear()
	counted.clear()
	total = 0
	typed = ""
	sum = null
	item = next_from(kind, Save.number_pool(kind))
	call("ask_" + kind)
	busy = false
	Voice.say(prompt())

func prompt() -> Array:
	return question

func numbers(split: String) -> Array:
	return Array(item.split(split, false)).map(func(part): return int(part))

## A picture that has not just been used, for some variety.
func any_picture() -> Texture2D:
	return Look.word_picture(COUNTABLE.pick_random())

func field(rect := FIELD) -> void:
	task.add_child(Ui.panel(rect))

func speaker() -> void:
	add_listen_button(Rect2(1050, 110, 100, 100))

func show_sum(text: String, rect: Rect2, size := 60) -> void:
	sum = Ui.label(text, size, rect)
	task.add_child(sum)

## One thing to count. Touching it says the next number.
func add_thing(node: Control, value := 1) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and not busy and node not in counted:
			waited = 0.0
			Voice.say(touch(node)))
	things.append(node)
	worth.append(value)
	task.add_child(node)

func touch(node: Control) -> Array:
	counted.append(node)
	total += worth[things.find(node)]
	Ui.bounce(node, 1.2)
	node.self_modulate = PLACES[0] if node is Panel else Color(1, 1, 1, 0.55)
	# Rods and cubes are counted by kind, so 342 goes "one hundred, two hundred, three hundred, ten, twenty ... one, two".
	var part: int = total if worth[things.find(node)] == 100 else total % 100 if worth[things.find(node)] == 10 else total % 10
	return Content.number_keys(part if things.size() and int(target) > 20 and part else total)

## Up to five things as on a dice, or in a line.
func scatter(count: int, picture: Texture2D, rect: Rect2, in_line := false) -> void:
	var size := minf(rect.size.y * 0.42, rect.size.x / 5.6)
	for i in count:
		var place: Vector2 = DICE[count][i]
		var middle := rect.position + Vector2(size, size) / 2 + place * (rect.size - Vector2(size, size))
		if in_line:
			middle = Vector2(rect.get_center().x + (i - (count - 1) / 2.0) * size * 1.15, rect.get_center().y)
		add_thing(Ui.picture(picture, Rect2(middle - Vector2(size, size) / 2, Vector2(size, size))))

## Two rows of five, like the ten frames used in school. `gone` of them, from the end, are leaving.
func frame(count: int, picture: Texture2D, rect: Rect2, slots := 10, gone := 0) -> void:
	var cell := minf(rect.size.x / 5, rect.size.y / (slots / 5))
	var corner := rect.get_center() - Vector2(cell * 5, cell * (slots / 5)) / 2
	for i in slots:
		var spot := Rect2(corner + Vector2(i % 5, i / 5) * cell, Vector2(cell, cell))
		var box := Panel.new()
		box.position = spot.position
		box.size = spot.size
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.6), 0, Color(Ui.INK, 0.35), 2))
		task.add_child(box)
		if i < count - gone:
			add_thing(Ui.picture(picture, spot.grow(-cell * 0.08)))
		elif i < count:
			leaves(Ui.picture(picture, spot.grow(-cell * 0.08)))

## Hops away, and leaves a faint shape behind, so what was there can still be seen.
func leaves(node: TextureRect) -> void:
	task.add_child(node)
	var tween := node.create_tween()
	tween.tween_interval(1.4)
	tween.tween_property(node, "position:y", node.position.y - 26, 0.2).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "position:y", node.position.y, 0.2).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(node, "modulate:a", 0.16, 0.2)

## Up to ten things in whichever arrangement suits the number.
func arrange(count: int, picture: Texture2D, rect: Rect2, in_line := false) -> void:
	if count <= 5:
		scatter(count, picture, rect, in_line)
	else:
		frame(count, picture, rect)

func ask_count() -> void:
	target = item
	question = ["say_count"]
	ending = Content.number_keys(int(target))
	field()
	arrange(int(target), any_picture(), FIELD.grow_individual(-190, -20, -190, -20) if int(target) <= 5 else FIELD.grow(-22), step % 2 == 1)
	speaker()
	add_number_cards()

func ask_compare() -> void:
	var both := numbers("v")
	var fewer := step % 2 == 1
	target = str(both.min() if fewer else both.max())
	question = ["say_fewer" if fewer else "say_most"]
	ending = Content.number_keys(int(target))
	field(Rect2(390, 40, 500, 130))
	task.add_child(Ui.label("fewer" if fewer else "more", 84, Rect2(390, 36, 500, 130)))
	add_listen_button(Rect2(910, 55, 100, 100))
	both.shuffle()
	var picture := any_picture()
	for i in 2:
		var spot := Rect2(170 + i * 480, 500, 460, 200)
		var choice := Ui.button("", 30, spot, answer.bind(str(both[i])), Ui.CREAM)
		task.add_child(choice)
		cards[str(both[i])] = choice
		var inside := Rect2(56, 14, 348, 172)
		arrange(both[i], picture, inside)
		# These are part of the button, so touching them chooses rather than counts.
		for thing in task.get_children().slice(choice.get_index() + 1):
			thing.reparent(choice, false)
			thing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	things.clear()

func ask_change() -> void:
	var number := int(item)
	var more := item.ends_with("+")
	target = str(number + 1 if more else number - 1)
	question = ["say_more" if more else "say_less"] + Content.number_keys(number)
	ending = Content.number_keys(int(target))
	field()
	var picture := any_picture()
	var place := Rect2(270, 40, 740, 160)
	# One more has an empty place waiting for it. One less has somebody leaving.
	frame(number, picture, place, 5 if maxi(number, int(target)) <= 5 else 10, 0 if more else 1)
	if more:
		count_empty(number, 1)
	show_sum("%d %s 1" % [number, "+" if more else "−"], Rect2(250, 212, 780, 90))
	speaker()
	add_number_cards()

## Makes empty places in the frame count too.
func count_empty(from: int, count: int) -> void:
	for box in task.get_children().filter(func(node): return node is Panel and node.size.x < 200).slice(from, from + count):
		task.remove_child(box)
		add_thing(box)

func ask_bonds() -> void:
	var parts := numbers("/")
	var have: int = parts[0]
	var whole: int = parts[1]
	target = str(whole - have)
	question = ["say_make%d" % whole]
	ending = Content.number_keys(have) + ["num_and"] + Content.number_keys(int(target)) + ["num_makes"] + Content.number_keys(whole)
	field()
	frame(have, any_picture(), Rect2(270, 40, 740, 160), whole)
	# What needs counting is the empty places, not the full ones.
	for thing in things:
		thing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	things.clear()
	worth.clear()
	count_empty(have, whole - have)
	show_sum("%d + ? = %d" % [have, whole], Rect2(250, 212, 780, 90))
	speaker()
	add_number_cards()

func ask_add() -> void:
	var parts := numbers("+")
	target = str(parts[0] + parts[1])
	question = Content.number_keys(parts[0]) + ["num_and"] + Content.number_keys(parts[1]) + ["say_add"]
	ending = Content.number_keys(parts[0]) + ["num_and"] + Content.number_keys(parts[1]) + ["num_makes"] + Content.number_keys(int(target))
	field()
	var picture := any_picture()
	for i in 2:
		var side := Rect2(270 + i * 390, 40, 350, 164)
		task.add_child(Ui.panel(side, Color(PLACES[i], 0.35), 20))
		arrange(parts[i], picture, side.grow(-14))
	task.add_child(Ui.label("+", 54, Rect2(620, 40, 40, 164)))
	show_sum("%d + %d" % parts, Rect2(250, 212, 780, 90))
	speaker()
	add_number_cards()

func ask_take() -> void:
	var parts := numbers("-")
	target = str(parts[0] - parts[1])
	question = Content.number_keys(parts[0]) + ["num_takeaway"] + Content.number_keys(parts[1]) + ["say_left"]
	ending = Content.number_keys(parts[0]) + ["num_takeaway"] + Content.number_keys(parts[1]) + ["num_makes"] + Content.number_keys(int(target))
	field()
	frame(parts[0], any_picture(), Rect2(270, 40, 740, 160), 5 if parts[0] <= 5 else 10, parts[1])
	show_sum("%d − %d" % parts, Rect2(250, 212, 780, 90))
	speaker()
	add_number_cards()

## Part of a number line with one number left out. Every third question counts backwards.
func ask_next() -> void:
	target = item
	question = ["say_next"]
	ending = []
	var gap := randi_range(0, 4)
	if step < 2:
		gap = 4 # what comes next is easier than what comes between
	var first := maxi(0, int(target) - gap)
	var line := range(first, first + 5)
	gap = int(target) - first
	if step % 3 == 2:
		line.reverse()
		gap = 4 - gap
	for number in line:
		ending += Content.number_keys(number)
	field()
	for i in 5:
		var spot := Rect2(270 + i * 150, 96, 140, 140)
		task.add_child(Ui.panel(spot, Color(PLACES[1], 0.35) if i != gap else Color.WHITE, 22))
		if i == gap:
			show_sum("?", spot, 84)
		else:
			task.add_child(Ui.label(str(line[i]), 84, spot))
	speaker()
	add_number_cards()

func ask_tens() -> void:
	target = item
	ask_number()

func ask_hundreds() -> void:
	target = item
	ask_number()

## Squares of a hundred, rods of ten and single cubes, as used in school.
func ask_number() -> void:
	var number := int(target)
	question = ["say_number"]
	ending = Content.number_keys(number)
	field()
	var cube := 15.0 if number > 100 else 23.0
	if number > 300:
		cube = 9.0
	var gap := 6.0 if number > 300 else 10.0
	var counts := [number / 100, number / 10 % 10, number % 10]
	if number == 100:
		counts = [0, 10, 0] # a hundred is met first as ten tens
	# Hundreds sit in rows of no more than five, and ones in columns of five.
	var wide: Array[float] = [mini(counts[0], 5) * (cube * 10 + gap), counts[1] * (cube + gap), ceili(counts[2] / 5.0) * (cube + gap)]
	var x := FIELD.get_center().x - (wide[0] + wide[1] + wide[2] + (40 if counts[0] else 0) + (30 if counts[2] and counts[1] else 0)) / 2
	var rows := 2 if counts[0] > 5 else 1
	var top := FIELD.get_center().y - (rows * cube * 10 + (rows - 1) * gap) / 2
	for i in counts[0]:
		add_thing(block(10, 10, cube, Vector2(x + (i % 5) * (cube * 10 + gap), top + (i / 5) * (cube * 10 + gap)), PLACES[2]), 100)
	x += wide[0] + (40 if counts[0] else 0)
	for i in counts[1]:
		add_thing(block(1, 10, cube, Vector2(x + i * (cube + gap), top), PLACES[1]), 10)
	x += wide[1] + (30 if counts[2] and counts[1] else 0)
	for i in counts[2]:
		add_thing(block(1, 1, cube, Vector2(x + (i / 5) * (cube + gap), top + cube * 10 - cube - (i % 5) * (cube + 4)), PLACES[0]))
	speaker()
	add_number_cards()

func block(across: int, down: int, cube: float, place: Vector2, fill: Color) -> Control:
	var node := Control.new()
	node.position = place
	node.size = Vector2(across, down) * cube
	node.draw.connect(func():
		node.draw_rect(Rect2(Vector2.ZERO, node.size), fill)
		for i in across + 1:
			node.draw_line(Vector2(i * cube, 0), Vector2(i * cube, node.size.y), fill.darkened(0.35), 1.5)
		for i in down + 1:
			node.draw_line(Vector2(0, i * cube), Vector2(node.size.x, i * cube), fill.darkened(0.35), 1.5))
	return node

func add_number_cards() -> void:
	var options := choices(int(target), stage_index)
	for i in options.size():
		var text := str(options[i])
		var choice := Ui.button(text, 96 if text.length() == 1 else 90 if text.length() == 2 else 72, Rect2(250 + i * 205, 510, 180, 180), answer.bind(text), Ui.CREAM)
		task.add_child(choice)
		cards[text] = choice

## The right number and three believable mistakes: close by, or with its figures the wrong way round.
static func choices(number: int, stage: int) -> Array:
	var near: Array = [number - 1, number + 1, number - 2, number + 2, number + 3, number + 4]
	if stage in [Content.TENS, Content.HUNDREDS]:
		if number % 100 == 0 and number > 100 or stage == Content.HUNDREDS and number == 100:
			near = [number - 100, number + 100, number - 200, number + 200, number + 300, number - 300]
		elif number % 10 == 0 and number > 20:
			near = [number - 10, number + 10, number - 20, number + 20, number - 30]
		elif number > 20:
			var swapped := number / 100 * 100 + number % 10 * 10 + number / 10 % 10
			near = ([swapped] if swapped >= 10 and swapped != number else []) + [number + 10, number - 10, number + 1, number - 1, number - 2]
		elif number > 12:
			near = [number % 10 * 10, number - 1, number + 1, number + 2] # 14 and 40 sound alike
	var least := 100 if stage == Content.HUNDREDS else 10 if number >= 10 else 0
	near = near.filter(func(other): return other >= least and other < 1000)
	var out: Array = [number]
	# Always the most tempting one, then any two of the rest.
	out.append(near.pop_front())
	near.shuffle()
	for other in near:
		if out.size() < 4 and other not in out:
			out.append(other)
	out.sort()
	return out

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	# More and fewer has no figures to choose, as they would look like an answer. The arrows point at a side instead.
	if stage_index == Content.COMPARE and event.keycode in [KEY_LEFT, KEY_RIGHT] and not busy and not finished:
		get_viewport().set_input_as_handled()
		var side := 1 if event.keycode == KEY_RIGHT else 0
		if not cards.values()[side].disabled:
			answer(cards.keys()[side])
		return
	if event.unicode == 0:
		return
	if finished:
		if event.unicode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			onwards()
		return
	var figure := char(event.unicode)
	if figure not in "0123456789" or busy:
		return
	get_viewport().set_input_as_handled()
	if stage_index == Content.COMPARE:
		return
	# Numbers are typed a figure at a time, and shown as they grow.
	typed += figure
	if not starts_a_card(typed):
		typed = figure if starts_a_card(figure) else ""
	for text in cards:
		if typed and text.begins_with(typed):
			Ui.bounce(cards[text], 1.08)
	if typed in cards:
		var chosen := typed
		typed = ""
		if not cards[chosen].disabled:
			answer(chosen)

func starts_a_card(text: String) -> bool:
	return cards.keys().any(func(card): return card.begins_with(text))

func answer(chosen: String) -> void:
	if busy:
		return
	waited = 0.0
	if chosen != target:
		mistakes += 1
		cards[chosen].disabled = true
		hero.texture = Look.picture("hero_think")
		Voice.effect("soft")
		if stage_index == Content.COMPARE:
			helped = true
			Voice.say(that_is(chosen) + prompt())
			Ui.bounce(cards[target], 1.25)
		elif mistakes >= HINT_AFTER_WRONG:
			help()
		else:
			Voice.say(that_is(chosen) + prompt())
		return
	Save.record(kind, item, mistakes == 0 and not helped)
	round_number += 1
	for text in cards:
		if text != target:
			cards[text].visible = false
	Ui.bounce(cards[target], 1.25)
	if sum:
		match stage_index:
			Content.NEXT: sum.text = target
			Content.BONDS: sum.text = sum.text.replace("?", target)
			_: sum.text += " = " + target
	celebrate(ending, 0.9 + 0.55 * ending.size())

## Says which number was chosen, so a wrong answer teaches that number too.
func that_is(chosen: String) -> Array:
	return ["say_thats"] + Content.number_keys(int(chosen))

## Counts everything aloud with her, one at a time, and then says the whole answer, which is the reason why.
func help() -> void:
	helped = true
	var mine := round_number
	if things.is_empty():
		Voice.say(ending)
		Ui.bounce(cards[target], 1.25)
		return
	counted.clear()
	total = 0
	for thing in things:
		thing.self_modulate = Color.WHITE
	Voice.say(["say_together"])
	await get_tree().create_timer(1.6).timeout
	await Voice.quiet(0.05)
	for thing in things:
		if not still_asking(mine):
			return
		if thing in counted:
			continue # she got there first
		var said := touch(thing)
		Voice.say(said)
		await get_tree().create_timer(0.35 + 0.55 * said.size()).timeout
		await Voice.quiet(0.05)
	if still_asking(mine):
		Voice.say(ending)
		Ui.bounce(cards[target], 1.25)

func still_asking(which: int) -> bool:
	return is_inside_tree() and which == round_number and not busy and not finished

func _process(delta: float) -> void:
	if busy or finished or helped or Voice.talking():
		return
	waited += delta
	if waited > HINT_AFTER_SECONDS:
		waited = 0.0
		Voice.say(prompt())
