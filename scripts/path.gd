extends Control
## A dice game for two, along a straight path of numbers. Moving on by counting "four, five, six" from the square she is
## standing on, rather than "one, two, three", is what made games like this teach numbers in studies with preschoolers.
## Everybody gets to the castle, whoever is first, so nobody loses.

signal closed
signal again

const HINT_AFTER_SECONDS := 9.0
const GOLD := Color("F2B84B")
const DOTS := {1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8]} # places on a 3 by 3 grid

enum {CHOOSING, ROLL, ROLLING, HOP, WAITING, DONE}

static var length := 10 # remembered until the game is closed
var alone := false # then the friend takes turns without help
var state := CHOOSING
var turn := 0
var places: Array[int] = [0, 0] # 0 is the start, before the first square
var rolled := 0
var left := 0 # hops still to make
var waited := 0.0
var pieces: Array[TextureRect] = []
var squares: Array[Button] = []
var dice: Button
var dots: Control
var hint: Label # a little dice on the button until it is rolled
var faces: Array[Texture2D] = []

func _ready() -> void:
	name = "Path"
	var friend := Save.visiting(Look.id)
	faces = [Look.picture("hero_idle"), Look.picture("friend_" + friend if friend else "hero_cheer")]
	choose()

func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	add_child(Ui.button("Back", 26, Rect2(20, 20, 120, 60), func(): closed.emit()))

## Who is playing, and how far the path goes.
func choose() -> void:
	state = CHOOSING
	clear()
	add_child(Ui.panel(Rect2(340, 24, 600, 96)))
	add_child(Ui.label("Who's playing?", 54, Rect2(340, 24, 600, 96)))
	for i in 2:
		var tile := Ui.button("", 30, Rect2(230 + i * 430, 150, 390, 360), begin.bind(i == 1), Look.color("tile_%d" % i))
		tile.name = ["Two", "One"][i]
		tile.add_child(Ui.picture(faces[0], Rect2(40, 30, 150, 220) if i == 0 else Rect2(80, 20, 180, 236)))
		tile.add_child(Ui.picture(faces[1], Rect2(200, 60, 150, 190) if i == 0 else Rect2(240, 170, 90, 84)))
		tile.add_child(Ui.label(["You and me", "Just me"][i], 38, Rect2(0, 256, 390, 60)))
		tile.add_child(Ui.label(["Take turns with a grown-up", "Your friend plays too"][i], 22, Rect2(0, 308, 390, 36)))
		add_child(tile)
	for i in 2:
		var far: int = [10, 20][i]
		var button := Ui.button("To %d" % far, 34, Rect2(400 + i * 250, 545, 230, 90), func(): length = far; choose(), GOLD if length == far else Ui.CREAM)
		button.name = "To%d" % far
		add_child(button)
	Voice.say(["say_who"])

func begin(by_herself: bool) -> void:
	alone = by_herself
	clear()
	squares.clear()
	pieces.clear()
	places = [0, 0]
	turn = 0
	add_child(Ui.picture(Look.picture("goal"), Rect2(1010, 190 if length == 10 else 130, 250, 230)))
	for number in range(1, length + 1):
		var fill := GOLD if number == length else Look.color("tile_%d" % (number % 2))
		var square := Ui.button(str(number), 56, square_at(number), choose_square.bind(number), fill)
		square.name = "Square%d" % number
		add_child(square)
		squares.append(square)
	dice = Ui.button("", 30, Rect2(560, 60, 160, 160), roll)
	dice.name = "Dice"
	dots = Control.new()
	dots.size = dice.size
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(draw_dots)
	dice.add_child(dots)
	hint = Ui.label("🎲", 90, Rect2(Vector2.ZERO, dice.size))
	dice.add_child(hint)
	add_child(dice)
	for i in 2:
		var piece := Ui.picture(faces[i], Rect2(stand(i, 0), piece_size()))
		piece.name = "Piece%d" % i
		add_child(piece)
		pieces.append(piece)
	start_turn(["say_your_turn", "say_roll"])

## Numbers always grow to the right, as on a number line. The second ten sits above the first.
func square_at(number: int) -> Rect2:
	return Rect2(92 + (number - 1) % 10 * 116, 580 if number <= 10 else 390, 110, 110)

func stand(who: int, number: int) -> Vector2:
	if number == 0:
		return Vector2(4, 440 + who * 130) if length == 10 else Vector2(8, 470 + who * 108)
	return square_at(number).position + (Vector2(-24 + who * 52, -132) if length == 10 else Vector2(-10 + who * 56, -84))

## The long path has two rows, so there is less room to stand.
func piece_size() -> Vector2:
	return Vector2(106, 146) if length == 10 else Vector2(74, 100)

func start_turn(words: Array) -> void:
	state = ROLL
	waited = 0.0
	rolled = 0
	left = 0
	dots.queue_redraw()
	Ui.bounce(pieces[turn], 1.3)
	for i in 2:
		pieces[i].modulate.a = 1.0 if i == turn else 0.6
	if friend_moves():
		dice.disabled = true
		await pause(0.9)
		if state == ROLL:
			roll_dice()
		return
	dice.disabled = false
	Ui.bounce(dice, 1.12)
	Voice.say(words)

func friend_moves() -> bool:
	return alone and turn == 1

func pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

## The same, but longer if somebody is still speaking.
func pause_to_hear(seconds: float) -> void:
	await pause(seconds)
	await Voice.quiet(0.05)

func roll() -> void:
	if state == ROLL and not friend_moves():
		roll_dice()

## Up to 3 on the short path and 6 on the long one, so that either takes a few turns.
func roll_dice() -> void:
	state = ROLLING
	var most := 3 if length == 10 else 6
	for i in 6:
		rolled = i % most + 1
		left = rolled
		dots.queue_redraw()
		await pause(0.09)
		if not is_inside_tree():
			return
	rolled = randi_range(1, most)
	left = mini(rolled, length - places[turn]) # the last roll never has to be exact
	dots.queue_redraw()
	Ui.bounce(dice, 1.2)
	Voice.say(Content.number_keys(rolled))
	state = HOP
	waited = 0.0
	if friend_moves():
		while left > 0:
			await pause_to_hear(0.95)
			if not is_inside_tree():
				return
			hop()

func next_square() -> int:
	return places[turn] + 1

func choose_square(number: int) -> void:
	if state != HOP or friend_moves():
		return
	waited = 0.0
	if number == next_square():
		hop()
		return
	Voice.effect("soft")
	Voice.say(["say_thats"] + Content.number_keys(number) + ["say_looking"] + Content.number_keys(next_square()))
	Ui.bounce(squares[next_square() - 1], 1.25)

func hop() -> void:
	places[turn] += 1
	left -= 1
	dots.queue_redraw()
	var number := places[turn]
	Voice.say(Content.number_keys(number))
	var piece := pieces[turn]
	var to := stand(turn, number)
	var middle := (piece.position + to) / 2 - Vector2(0, 46)
	var tween := piece.create_tween()
	tween.tween_property(piece, "position", middle, 0.14).set_ease(Tween.EASE_OUT)
	tween.tween_property(piece, "position", to, 0.14).set_ease(Tween.EASE_IN)
	if left > 0:
		return
	state = WAITING
	await pause_to_hear(1.1)
	if not is_inside_tree():
		return
	if number == length:
		Voice.effect("chime")
		await pause_to_hear(0.8)
		if not is_inside_tree():
			return
	if places.min() == length:
		finish()
		return
	# Whoever is home already waits there while the other catches up.
	if places[1 - turn] < length:
		turn = 1 - turn
	start_turn(["say_your_turn"])

## The dots still to be hopped are dark, and the ones already used are faint.
func draw_dots() -> void:
	hint.visible = rolled == 0
	if rolled == 0:
		return
	for i in rolled:
		var place: int = DOTS[rolled][i]
		var used := i < rolled - left
		dots.draw_circle(Vector2(42 + place % 3 * 38, 42 + place / 3 * 38), 14, Color(Ui.INK, 0.2 if used else 1.0), true, -1, true)

func finish() -> void:
	state = DONE
	clear()
	Save.earn(1)
	Voice.effect("finished")
	Voice.say(["say_well_done"])
	add_child(Ui.picture(Look.picture("goal"), Rect2(440, 60, 400, 380)))
	for i in 2:
		var player := Ui.picture(Look.picture("hero_cheer") if i == 0 else faces[1], Rect2(170 + i * 640, 150, 300, 380))
		add_child(player)
		Ui.jump(player, 2 + i)
		if i == 0:
			Ui.playful(player, null, Look.frames("hero_sword"))
		else:
			Ui.playful(player)
	var gem := Ui.picture(Look.picture("reward"), Rect2(560, 400, 160, 140))
	add_child(gem)
	Ui.bounce(gem, 1.6)
	var choices := [["Finished", "✓ Finished", func(): closed.emit(), "accent"], ["Again", "↻ Play again", func(): again.emit(), "tile_0"]]
	for i in 2:
		var choice := Ui.button(choices[i][1], 36, Rect2(340 + i * 320, 560, 280, 110), choices[i][2], Look.color(choices[i][3]))
		choice.name = choices[i][0]
		add_child(choice)

## Space rolls the dice, and Space or the right arrow hops. Counting along is still hers to do aloud.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var space: bool = event.unicode == KEY_SPACE
	if not space and event.keycode != KEY_RIGHT:
		return
	get_viewport().set_input_as_handled()
	if state == ROLL and space:
		roll()
	elif state == HOP:
		choose_square(next_square())

func _process(delta: float) -> void:
	if state not in [ROLL, HOP] or friend_moves():
		return
	waited += delta
	if waited < HINT_AFTER_SECONDS:
		return
	waited = 0.0
	if state == ROLL:
		Voice.say(["say_your_turn", "say_roll"])
		Ui.bounce(dice, 1.2)
	else:
		Voice.say(["say_looking"] + Content.number_keys(next_square()))
		Ui.bounce(squares[next_square() - 1], 1.25)
