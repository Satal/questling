extends Control
## The shell: background, home screen, and moving between screens. Each world lives in its own script.

const STAGE_SIZE := Vector2(1280, 720)
var backdrop := TextureRect.new()
var stage := Control.new()
var screen: Control
var hold_time := 0.0
var holding := false

func _ready() -> void:
	randomize()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	stage.size = STAGE_SIZE
	add_child(stage)
	resized.connect(_centre)
	_centre()
	if "--fullscreen" in OS.get_cmdline_user_args():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	home()

func _centre() -> void:
	stage.position = (size - STAGE_SIZE) / 2

func show_screen(next: Control, scene := "background") -> void:
	Voice.stop()
	holding = false
	if screen:
		stage.remove_child(screen)
		screen.queue_free()
	screen = next
	screen.size = STAGE_SIZE
	backdrop.texture = Look.picture(scene)
	stage.add_child(screen)

func home() -> void:
	var page := Control.new()
	page.name = "Home"
	if not Look.has_picture("home"):
		page.add_child(Ui.picture(Look.picture("goal"), Rect2(730, 130, 530, 470)))
	page.add_child(Ui.panel(Rect2(250, 20, 380, 96)))
	page.add_child(Ui.label("Questling", 60, Rect2(250, 20, 380, 96)))
	page.add_child(Ui.panel(Rect2(645, 20, 160, 96)))
	page.add_child(Ui.picture(Look.picture("reward"), Rect2(652, 34, 68, 68)))
	page.add_child(Ui.label(str(int(Save.data["stars"])), 46, Rect2(715, 30, 84, 76)))
	for i in Content.STAGES.size():
		var open: bool = Save.unlocked(i)
		var spot := Rect2(40 + (i % 2) * 300, 140 + (i / 2) * 186, 280, 170)
		var tile := Ui.button("", 30, spot, play.bind(i), Look.color("tile_%d" % i))
		tile.name = "Stage%d" % i
		tile.disabled = not open
		var number := Ui.label(str(i + 1) if open else "🔒", 72, Rect2(0, 4, 280, 104))
		var caption := Ui.label(Content.STAGES[i]["title"], 27, Rect2(0, 110, 280, 46))
		tile.add_child(number)
		tile.add_child(caption)
		if not open:
			number.modulate.a = 0.5
			caption.modulate.a = 0.5
		page.add_child(tile)
	page.add_child(Ui.picture(Look.picture("hero_idle"), Rect2(640, 400, 200, 300)))
	var met: Array = Save.friends_met(Look.id)
	for i in met.size():
		page.add_child(friend_picture(met[i], Rect2(30 + i * 102, 560, 98, 130)))
	var grown := Ui.button("Grown-ups: hold", 20, Rect2(20, 20, 210, 54), func(): pass)
	grown.button_down.connect(func(): holding = true; hold_time = 0.0)
	grown.button_up.connect(func(): holding = false)
	page.add_child(grown)
	show_screen(page, "home")

## Friends live outside the castle once she has met them, and hop when they are clicked.
func friend_picture(friend: String, spot: Rect2) -> TextureRect:
	var node := Ui.picture(Look.picture("friend_" + friend), spot)
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			Ui.bounce(node, 1.3)
			Voice.effect("chime"))
	return node

func _process(delta: float) -> void:
	if holding:
		hold_time += delta
		if hold_time > 2.0:
			grown_ups()

func grown_ups() -> void:
	var page := preload("res://scripts/grownups.gd").new()
	page.closed.connect(home)
	show_screen(page)

func play(index: int) -> void:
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
