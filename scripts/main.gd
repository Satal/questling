extends Control
## The shell: background, home screen, and moving between screens. Each world lives in its own script.

const STAGE_SIZE := Vector2(1280, 720)
var backdrop := TextureRect.new()
var sky := preload("res://scripts/sky.gd").new()
var stage := Control.new()
var screen: Control
var hold_time := 0.0
var holding := false
var since_input := 0.0

func _ready() -> void:
	randomize()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.add_child(sky)
	stage.size = STAGE_SIZE
	add_child(stage)
	resized.connect(_centre)
	_centre()
	if "--fullscreen" in OS.get_cmdline_user_args():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	home()

func _centre() -> void:
	stage.position = (size - STAGE_SIZE) / 2

const IDLE_AFTER := 60.0 # walking away does not use up play time

func show_screen(next: Control, scene := "background") -> void:
	Voice.stop()
	Save.store()
	holding = false
	if screen:
		stage.remove_child(screen)
		screen.queue_free()
	screen = next
	screen.size = STAGE_SIZE
	backdrop.texture = Look.picture(scene)
	sky.show_for(scene)
	stage.add_child(screen)

## Once today's time is up. A quest in progress is always allowed to finish first.
func rest() -> void:
	var page := Control.new()
	page.name = "Rest"
	page.add_child(preload("res://scripts/castle.gd").new())
	page.add_child(Ui.panel(Rect2(40, 150, 560, 250)))
	page.add_child(Ui.label("🌙", 80, Rect2(40, 160, 560, 110)))
	page.add_child(Ui.label("See you tomorrow!", 52, Rect2(40, 275, 560, 90)))
	add_grown_ups_button(page)
	show_screen(page, "home")
	Voice.say(["say_rest"])

func home() -> void:
	if Save.time_is_up():
		rest()
		return
	var page := Control.new()
	page.name = "Home"
	page.add_child(preload("res://scripts/castle.gd").new())
	page.add_child(Ui.panel(Rect2(250, 20, 380, 96)))
	page.add_child(Ui.label("Questling", 60, Rect2(250, 20, 380, 96)))
	page.add_child(Ui.panel(Rect2(645, 20, 160, 96)))
	page.add_child(Ui.picture(Look.picture("reward"), Rect2(652, 34, 68, 68)))
	page.add_child(Ui.label(str(int(Save.data["gems"])), 46, Rect2(715, 30, 84, 76)))
	for i in Content.STAGES.size():
		var open: bool = Save.unlocked(i)
		var spot := Rect2(40 + (i % 2) * 300, 130 + (i / 2) * 156, 580 if i == 4 else 280, 88 if i == 4 else 146)
		var tile := Ui.button("", 30, spot, play.bind(i), Look.color("tile_%d" % i if i < 4 else "accent"))
		tile.name = "Stage%d" % i
		tile.disabled = not open
		var number := Ui.label(str(i + 1) if open else "🔒", 56 if i == 4 else 64, Rect2(20, 0, 80, 88) if i == 4 else Rect2(0, 2, 280, 92))
		var caption := Ui.label(Content.STAGES[i]["title"], 27, Rect2(100, 0, 440, 88) if i == 4 else Rect2(0, 92, 280, 46))
		tile.add_child(number)
		tile.add_child(caption)
		if not open:
			number.modulate.a = 0.5
			caption.modulate.a = 0.5
		page.add_child(tile)
	if Look.decorations():
		page.add_child(Ui.button("Decorate", 30, Rect2(815, 20, 170, 96), decorate, Look.color("accent")))
	add_grown_ups_button(page)
	show_screen(page, "home")

func add_grown_ups_button(page: Control) -> void:
	var grown := Ui.button("Grown-ups: hold", 20, Rect2(20, 20, 210, 54), func(): pass)
	grown.button_down.connect(func(): holding = true; hold_time = 0.0)
	grown.button_up.connect(func(): holding = false)
	page.add_child(grown)

func _input(_event: InputEvent) -> void:
	since_input = 0.0

func _process(delta: float) -> void:
	since_input += delta
	if screen and screen.name in ["Quest", "Decorate"] and since_input < IDLE_AFTER:
		Save.play_time(delta)
	if holding:
		hold_time += delta
		if hold_time > 2.0:
			grown_ups()

func grown_ups() -> void:
	var page := preload("res://scripts/grownups.gd").new()
	page.closed.connect(home)
	page.progress.connect(show_progress)
	show_screen(page)

func show_progress() -> void:
	var page := preload("res://scripts/progress.gd").new()
	page.closed.connect(grown_ups)
	show_screen(page)

func decorate() -> void:
	if Save.time_is_up():
		rest()
		return
	var page := preload("res://scripts/decorate.gd").new()
	page.closed.connect(home)
	show_screen(page, "home")

func play(index: int) -> void:
	if Save.time_is_up():
		rest()
		return
	var page := preload("res://scripts/letters_world.gd").new()
	page.stage_index = index
	page.closed.connect(home)
	page.again.connect(play)
	show_screen(page, "background_%d" % index)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_ESCAPE:
			home()
		elif screen.name == "Home" and event.unicode >= KEY_1 and event.unicode < KEY_1 + Content.STAGES.size():
			if Save.unlocked(event.unicode - KEY_1):
				play(event.unicode - KEY_1)
		elif event.keycode == KEY_F11:
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
