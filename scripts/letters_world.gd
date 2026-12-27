extends Control
## Letters and typing. One quest is a short walk to the goal: every answer moves the hero a step closer.
## There is no timer and no way to lose. A wrong key plays the sound again, and then a hint appears.

signal closed
signal again(stage_index: int)

const STEPS := 6
const HINT_AFTER_WRONG := 2
const HINT_AFTER_SECONDS := 9.0

var stage_index := 0
var step := 0
var target := ""
var typed := 0
var mistakes := 0
var word_mistakes := 0
var helped := false
var waited := 0.0
var busy := false
var task := Control.new()
var hero: TextureRect
var keyboard: Control
var slots: Array[Label] = []
var cards := {}
var picture: TextureRect
var listen: Button
var gems: Array[TextureRect] = []
var friend := "" # who is waiting at the end of this quest, if anyone is left to meet
var finished := false
var last_treasure := ""

func _ready() -> void:
	name = "Quest"
	add_child(task)
	for who in Look.friends():
		if who not in Save.friends_met(Look.id):
			friend = who
			break
	var waiting := "friend_" + friend if friend else "goal"
	add_child(Ui.picture(Look.picture(waiting), Rect2(1100, 332, 160, 170) if friend else Rect2(1060, 286, 210, 220)))
	for i in STEPS:
		var gem := Ui.picture(Look.picture("reward"), Rect2(212 + i * 160, 448, 46, 46))
		add_child(gem)
		gems.append(gem)
	hero = Ui.picture(Look.picture("hero_idle"), Rect2(20, 312, 150, 190))
	add_child(hero)
	add_child(Ui.button("Home", 26, Rect2(20, 20, 120, 60), func(): closed.emit()))
	if stage_index > 0:
		keyboard = preload("res://scripts/keyboard_view.gd").new()
		keyboard.position = Vector2(260, 506)
		add_child(keyboard)
	ask()

func ask() -> void:
	for child in task.get_children():
		task.remove_child(child)
		child.queue_free()
	slots.clear()
	cards.clear()
	typed = 0
	mistakes = 0
	word_mistakes = 0
	helped = false
	waited = 0.0
	hero.texture = Look.picture("hero_idle")
	if keyboard:
		keyboard.clear()
	match stage_index:
		0: ask_know()
		1: ask_key()
		_: ask_word()
	busy = false
	var intro: Array = [Content.STAGES[stage_index]["say"]] if step == 0 else []
	Voice.say(intro + prompt())

func prompt() -> Array:
	return ["word_" + target] if stage_index >= 2 else ["sound_" + target]

func add_listen_button(rect: Rect2) -> Button:
	var button := Ui.button("", 30, rect, func(): Voice.say(prompt()), Look.color("accent"))
	button.add_child(Ui.picture(load("res://assets/speaker.png"), Rect2(rect.size * 0.18, rect.size * 0.64)))
	task.add_child(button)
	return button

func ask_know() -> void:
	# "a" turns up once in every quest, because its shapes are the confusing ones.
	target = "a" if step == 1 else Save.pick("letters", Content.LETTERS, target)
	add_listen_button(Rect2(540, 70, 200, 200))
	var options: Array = [target]
	var similar: Array = Content.LOOKALIKES.get(target, []).duplicate()
	similar.shuffle()
	options.append_array(similar.slice(0, 2))
	while options.size() < 4:
		var extra: String = Content.LETTERS.pick_random()
		if extra not in options and not Content.same_sound(extra, target):
			options.append(extra)
	options.shuffle()
	var shape: int = int(Save.entry("letters", "a")["right"]) % 3 if target == "a" else 0
	for i in options.size():
		var letter: String = options[i]
		var face: Font = ThemeDB.fallback_font if shape == 1 else Look.letter_font
		var text := letter.to_upper() if shape == 2 else letter
		var card := Ui.button(text, 110, Rect2(250 + i * 205, 510, 180, 180), answer.bind(letter), Ui.CREAM, face)
		task.add_child(card)
		cards[letter] = card

func ask_key() -> void:
	target = Save.pick("keys", Save.key_pool(), target)
	task.add_child(Ui.panel(Rect2(520, 40, 240, 240)))
	task.add_child(Ui.label(target, 170, Rect2(520, 20, 240, 250)))
	add_listen_button(Rect2(790, 110, 100, 100))

func ask_word() -> void:
	var kind := word_kind()
	var seen := stage_index == 2
	# Two treasure words in every quest: one part of the way along and one as the finale.
	if seen and step in [2, STEPS - 1] and Look.treasure_words():
		target = Save.pick(kind, Save.treasure_pool(Look.treasure_words()), last_treasure)
		last_treasure = target
	else:
		target = Save.pick(kind, Save.word_pool(kind), target)
	var pitch := minf(130.0, 720.0 / target.length())
	var wide := 260.0 + target.length() * pitch
	var left := 640.0 - wide / 2
	task.add_child(Ui.panel(Rect2(left, 40, wide, 240)))
	picture = Ui.picture(Look.word_picture(target), Rect2(left + 25, 65, 190, 190))
	picture.visible = seen
	task.add_child(picture)
	listen = add_listen_button(Rect2(left + wide + 15, 110, 100, 100) if seen else Rect2(left + 55, 95, 130, 130))
	for i in target.length():
		var spot := Rect2(left + 240 + i * pitch, 80, pitch - 15, 160)
		var slot := Ui.label(target[i] if seen else "", int(110 * minf(1.0, pitch / 115.0)), spot)
		slot.modulate.a = 0.3
		task.add_child(Ui.panel(Rect2(spot.position + Vector2(4, 150), Vector2(pitch - 23, 8)), Ui.INK, 4))
		task.add_child(slot)
		slots.append(slot)

func word_kind() -> String:
	return "words_see" if stage_index == 2 else "words_hear"

## In a word like "princess" the letters don't make their usual sounds, so only the whole word is spoken.
func is_treasure() -> bool:
	return target in Look.treasure_words()

func wanted() -> String:
	return target[typed] if stage_index >= 2 else target

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or event.unicode == 0:
		return
	if finished:
		if event.unicode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			onwards()
		return
	var letter := char(event.unicode).to_lower()
	if letter in Content.LETTERS:
		get_viewport().set_input_as_handled()
		if keyboard:
			keyboard.flash(letter)
		answer(letter)

func answer(letter: String) -> void:
	if busy:
		return
	waited = 0.0
	if letter != wanted():
		wrong(letter)
	elif stage_index >= 2:
		right_in_word()
	else:
		Save.record("letters" if stage_index == 0 else "keys", target, mistakes == 0 and not helped)
		if stage_index == 0 and target == "a":
			show_shapes()
		celebrate([])

func wrong(letter: String) -> void:
	mistakes += 1
	word_mistakes += 1
	hero.texture = Look.picture("hero_think")
	if letter in cards:
		cards[letter].disabled = true
	if mistakes >= HINT_AFTER_WRONG:
		help()
	Voice.effect("soft")
	Voice.say(["sound_" + wanted()] if stage_index == 2 and not is_treasure() else prompt())

func help() -> void:
	helped = true
	if keyboard:
		keyboard.hint(wanted())
		if stage_index == 3:
			slots[typed].text = wanted()
	elif target in cards:
		Ui.bounce(cards[target], 1.25)

func right_in_word() -> void:
	slots[typed].text = wanted()
	slots[typed].modulate.a = 1.0
	Ui.bounce(slots[typed])
	var sound: Array = [] if is_treasure() else ["sound_" + wanted()]
	typed += 1
	mistakes = 0
	keyboard.clear()
	if typed < target.length():
		Voice.say(sound)
		return
	Save.record(word_kind(), target, word_mistakes == 0 and not helped)
	picture.visible = true
	listen.visible = stage_index == 2 # in the last quest the picture takes its place
	Ui.bounce(picture, 1.3)
	celebrate(sound + ["word_" + target])

## All three faces of "a" side by side: handwritten, printed and capital.
func show_shapes() -> void:
	for letter in cards:
		cards[letter].visible = false
	task.add_child(Ui.panel(Rect2(370, 510, 540, 180)))
	task.add_child(Ui.label("a", 120, Rect2(370, 510, 180, 180)))
	task.add_child(Ui.label("a", 120, Rect2(550, 510, 180, 180), ThemeDB.fallback_font))
	task.add_child(Ui.label("A", 120, Rect2(730, 510, 180, 180)))

func celebrate(words: Array) -> void:
	busy = true
	step += 1
	Voice.effect("chime")
	var shapes := stage_index == 0 and target == "a"
	Voice.say(["say_shapes"] if shapes else words)
	hero.texture = Look.picture("hero_walk")
	var tween := create_tween()
	tween.tween_property(hero, "position:x", 20.0 + step * 160.0, 0.9).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(collect.bind(gems[step - 1]))
	tween.tween_interval(2.4 if shapes else (1.6 if words else 0.7))
	tween.tween_callback(finish if step >= STEPS else ask)

func collect(gem: TextureRect) -> void:
	hero.texture = Look.picture("hero_cheer")
	var tween := gem.create_tween().set_parallel()
	tween.tween_property(gem, "position:y", gem.position.y - 190, 0.5).set_trans(Tween.TRANS_BACK)
	tween.tween_property(gem, "modulate:a", 0.0, 0.5)

func onwards() -> void:
	if stage_index + 1 < Content.STAGES.size():
		again.emit(stage_index + 1)
	else:
		closed.emit()

func finish() -> void:
	finished = true
	Save.finish_round(stage_index)
	if friend:
		Save.meet(Look.id, friend)
	for child in get_children():
		child.queue_free()
	keyboard = null
	Voice.effect("fanfare")
	Voice.say(["say_well_done", "say_friend"] if friend else ["say_well_done"])
	var met := Ui.picture(Look.picture("friend_" + friend if friend else "goal"), Rect2(740, 150, 350, 370))
	add_child(met)
	Ui.bounce(met, 1.2)
	add_child(Ui.picture(Look.picture("hero_cheer"), Rect2(220, 130, 330, 400)))
	var gem := Ui.picture(Look.picture("reward"), Rect2(560, 60, 160, 160))
	add_child(gem)
	Ui.bounce(gem, 1.6)
	var more := stage_index + 1 < Content.STAGES.size()
	add_child(Ui.button("Again", 40, Rect2(300, 560, 300, 110), func(): again.emit(stage_index), Look.color("tile_0")))
	add_child(Ui.button("Next" if more else "Home", 40, Rect2(680, 560, 300, 110), onwards, Look.color("tile_1")))

func _process(delta: float) -> void:
	if busy or helped or finished:
		return
	waited += delta
	if waited > HINT_AFTER_SECONDS:
		waited = 0.0
		if stage_index > 0:
			help()
		Voice.say(prompt())
