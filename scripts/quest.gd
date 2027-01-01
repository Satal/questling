extends Control
## What every quest shares: a short walk to the goal, where each right answer moves the hero a step closer, and a
## happy ending. No question is timed and there is no way to lose. `letters_world.gd` and `numbers_world.gd` ask the questions.

signal closed
signal again(stage_index: int)

const STEPS := 6
const HINT_AFTER_WRONG := 2 # for choosing a card; on the keyboard, help starts at once and grows
const HINT_AFTER_SECONDS := 9.0

var stage_index := 0
var step := 0
var target := "" # what to answer
var mistakes := 0
var helped := false
var waited := 0.0
var busy := false
var task := Control.new()
var hero: TextureRect
var cards := {}
var steps: Array[Control] = [] # what waits along the path: five stones, then a crystal
var friend := "" # who is waiting at the end of this quest
var new_friend := false # and whether this is the first time they meet
var lit: Array = [] # letters that light up as their sounds are heard
var finished := false
var first_times := 0 # questions right at the first try, for the grown-ups' page only
var asked: Array = []

func _ready() -> void:
	name = "Quest"
	add_child(task)
	for who in Look.friends():
		if who not in Save.friends_met(Look.id):
			friend = who
			new_friend = true
			break
	if friend == "":
		friend = Save.visiting(Look.id)
	Voice.started.connect(func(place): Ui.light(lit, place))
	var waiting := "friend_" + friend if friend else "goal"
	add_child(Ui.picture(Look.picture(waiting), Rect2(1100, 332, 160, 170) if friend else Rect2(1060, 286, 210, 220)))
	for i in STEPS:
		var spot := Rect2(212 + i * 160, 448, 46, 46)
		var stone: Control = Ui.picture(Look.picture("reward"), spot) if i == STEPS - 1 else Ui.panel(spot.grow(-9), Color(Ui.CREAM, 0.9), 14)
		add_child(stone)
		steps.append(stone)
	hero = Ui.picture(Look.picture("hero_idle"), Rect2(20, 312, 150, 190))
	hero.add_child(preload("res://scripts/blink.gd").new())
	add_child(hero)
	add_child(Ui.button("Back", 26, Rect2(20, 20, 120, 60), func(): closed.emit()))
	get_ready()
	ask()

func get_ready() -> void:
	pass

func ask() -> void:
	pass

func prompt() -> Array:
	return []

## `parts` are the letters for each sound, to light up while they are heard.
func speak(keys: Array, gap := 0.0, parts: Array = []) -> void:
	lit = parts
	Voice.say(keys, gap)

func prompt_gap() -> float:
	return 0.0

## Clears the last question away.
func start_question() -> void:
	lit = []
	for child in task.get_children():
		task.remove_child(child)
		child.queue_free()
	cards.clear()
	mistakes = 0
	helped = false
	waited = 0.0
	hero.texture = Look.picture("hero_idle")

func add_listen_button(rect: Rect2) -> Button:
	var button := Ui.button("", 30, rect, func(): listen_again(), Look.color("accent"))
	button.add_child(Ui.picture(load("res://assets/speaker.png"), Rect2(rect.size * 0.18, rect.size * 0.64)))
	task.add_child(button)
	return button

## What the Listen button does.
func listen_again() -> void:
	speak(prompt(), prompt_gap())

## Nothing is asked twice in one quest.
func next_from(kind: String, pool: Array) -> String:
	var chosen := Save.pick(kind, pool, asked)
	asked.append(chosen)
	return chosen

const SOUND_GAP := 0.12 # seconds between sounds: long enough to tell them apart, short enough to run together

func first_time() -> bool:
	return mistakes == 0 and not helped

## `pause` is the shortest time to look at the answer. The next question always waits for the voice to finish.
func celebrate(words: Array, pause := 0.7, parts: Array = []) -> void:
	busy = true
	step += 1
	if first_time():
		first_times += 1
	Voice.effect("chime")
	speak(words, SOUND_GAP if parts else 0.0, parts)
	var frames := Look.walk_frames()
	var tween := create_tween()
	tween.tween_method(walk.bind(frames), step - 1.0, float(step), 0.8).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(collect.bind(steps[step - 1]))
	tween.tween_interval(pause)
	tween.tween_callback(move_on)

func move_on() -> void:
	await Voice.quiet()
	if not is_inside_tree():
		return
	if step >= STEPS:
		finish()
	else:
		ask()

## `place` counts steps along the path. Her legs follow the ground she covers, so her feet never slide.
func walk(place: float, frames: Array[Texture2D]) -> void:
	if finished:
		return
	hero.position.x = 20.0 + place * 160.0
	hero.texture = frames[int(fposmod(place, 1.0) * frames.size()) % frames.size()]

## Each stone turns gold as she reaches it. The crystal at the end is hers to keep.
func collect(gem: Control) -> void:
	hero.texture = Look.picture("hero_cheer")
	if gem is Panel:
		gem.add_theme_stylebox_override("panel", Ui.box(Color("F2B84B"), 14))
		Ui.bounce(gem, 1.5)
		return
	var tween := gem.create_tween().set_parallel()
	tween.tween_property(gem, "position:y", gem.position.y - 190, 0.5).set_trans(Tween.TRANS_BACK)
	tween.tween_property(gem, "modulate:a", 0.0, 0.5)

func onwards() -> void:
	if next_stage() >= 0:
		again.emit(next_stage())
	else:
		closed.emit()

## The next open quest in the order on its page, or -1 after the last.
func next_stage() -> int:
	for stage in Content.after(stage_index):
		if Save.unlocked(stage):
			return stage
	return -1

## What each kind of quest can add to its ending: something to save, a picture to enjoy, and what to write on paper.
func before_finish() -> void:
	pass

func end_scene() -> Texture2D:
	return null

## Words read for the first time in this quest.
func new_words() -> Array:
	return []

func to_write() -> String:
	return target

func finish() -> void:
	finished = true
	lit = []
	before_finish()
	Save.finish_round(stage_index, first_times)
	Save.earn(1)
	if new_friend:
		Save.meet(Look.id, friend)
	for child in get_children():
		child.queue_free()
	Voice.effect("finished")
	Voice.say(["say_well_done", "say_friend", "say_write"] if new_friend else ["say_well_done", "say_write"])
	var scene := end_scene()
	var met := Ui.picture(Look.picture("friend_" + friend if friend else "goal"), Rect2(800, 70, 380, 250) if scene else Rect2(740, 150, 350, 370))
	met.name = "Met"
	add_child(met)
	if friend:
		Ui.jump(met, 3, Look.leap(friend))
		Ui.playful(met, Look.leap(friend))
	else:
		Ui.bounce(met, 1.2)
	if scene:
		# The picture comes after the reading, never before, so she can't guess the words from it.
		add_child(Ui.panel(Rect2(60, 26, 684, 518)))
		add_child(Ui.picture(scene, Rect2(72, 38, 660, 494)))
	else:
		var wren := Ui.picture(Look.picture("hero_cheer"), Rect2(220, 130, 330, 400))
		wren.name = "Hero"
		add_child(wren)
		Ui.playful(wren, null, Look.frames("hero_sword"))
		var gem := Ui.picture(Look.picture("reward"), Rect2(560, 60, 160, 160))
		add_child(gem)
		Ui.bounce(gem, 1.6)
		var fresh := new_words().slice(0, 4)
		if fresh:
			add_child(Ui.panel(Rect2(40, 20, 240 + fresh.size() * 86, 96)))
			add_child(Ui.label("New in my book", 26, Rect2(50, 20, 210, 96)))
			for i in fresh.size():
				add_child(Ui.picture(Look.word_picture(fresh[i]), Rect2(266 + i * 86, 28, 80, 80)))
	# Writing by hand teaches letters better than typing does, so every quest ends with a pencil.
	var paper := Vector2(895, 328) if scene else Vector2(545, 250)
	add_child(Ui.panel(Rect2(paper, Vector2(190, 216))))
	add_child(Ui.label("✏️", 60, Rect2(paper + Vector2(0, 2), Vector2(190, 90))))
	var write := to_write()
	add_child(Ui.label(write, 80 if write.length() < 4 else int(300.0 / write.length()), Rect2(paper + Vector2(0, 80), Vector2(190, 130))))
	# Stopping is always as easy as carrying on.
	var choices := [["Finished", "✓ Finished", func(): closed.emit(), "accent"], ["Again", "↻ Play again", func(): again.emit(stage_index), "tile_0"]]
	if next_stage() >= 0:
		choices.append(["Next", "→ Next game", onwards, "tile_1"])
	var left := 640.0 - (choices.size() * 320.0 - 40.0) / 2
	for i in choices.size():
		var choice := Ui.button("", 36, Rect2(left + i * 320, 560, 280, 110), choices[i][2], Look.color(choices[i][3]))
		choice.name = choices[i][0]
		add_child(choice)
		# The next game's name goes underneath, so a grown-up can see what is coming.
		var onward: bool = choices[i][0] == "Next"
		choice.add_child(Ui.label(choices[i][1], 36, Rect2(0, 6, 280, 64) if onward else Rect2(0, 0, 280, 110)))
		if onward:
			choice.add_child(Ui.label(Content.STAGES[next_stage()]["title"], 24, Rect2(0, 62, 280, 40)))
