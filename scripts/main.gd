extends Control
## The shell: background, home screen, and moving between screens. Each world lives in its own script.

const STAGE_SIZE := Vector2(1280, 720)
var backdrop := TextureRect.new()
var sky := preload("res://scripts/sky.gd").new()
var stage := Control.new()
var timer := preload("res://scripts/timer.gd").new()
var screen: Control
var hold_time := 0.0
var holding := false
var since_input := 0.0
var world_index := 0 # letters, numbers or sums, whichever was opened last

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
	add_child(timer)
	resized.connect(_centre)
	_centre()
	if "--fullscreen" in OS.get_cmdline_user_args():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if Save.player_files().size() > 1:
		who()
	else:
		home()

func _centre() -> void:
	stage.position = (size - STAGE_SIZE) / 2
	timer.position = Vector2(size.x - timer.SIZE.x - 8, 8)

## Saving the battery: a still screen is not redrawn at all (low processor mode, in the project settings), and the
## slow clouds and breathing on the home screen only need half the pictures a second when nobody is touching anything.
const CALM_AFTER := 3.0
const CALM_FPS := 30
const MUSIC_STOPS_AFTER := 180.0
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

## Once the time is up. A quest in progress is always allowed to finish first.
func rest() -> void:
	var page := Control.new()
	page.name = "Rest"
	page.add_child(preload("res://scripts/castle.gd").new())
	page.add_child(Ui.panel(Rect2(40, 150, 560, 250)))
	page.add_child(Ui.label("🌙", 80, Rect2(40, 160, 560, 110)))
	page.add_child(Ui.label("All done for now!" if Save.in_session() else "See you tomorrow!", 52, Rect2(40, 275, 560, 90)))
	add_player_button(page)
	add_grown_ups_button(page)
	show_screen(page, "home")
	Voice.say(["say_later" if Save.in_session() else "say_rest"])

## Who is playing today? Only asked when there is more than one child.
func who() -> void:
	var page := Control.new()
	page.name = "Who"
	page.add_child(Ui.panel(Rect2(340, 24, 600, 96)))
	page.add_child(Ui.label("Who's playing?", 54, Rect2(340, 24, 600, 96)))
	var all := Save.players()
	var across := all.size() if all.size() < 5 else 3
	var tall := 420.0 if all.size() < 5 else 260.0
	for i in all.size():
		var spot := Rect2(640 - across * 145.0 + (i % across) * 290 + 10, 160 + (i / across) * (tall + 16), 270, tall)
		var tile := Ui.button("", 30, spot, start_as.bind(all[i]["file"]), Look.color("tile_%d" % (i % 4)))
		tile.name = "Player%d" % (i + 1)
		tile.add_child(Ui.picture(load("res://themes/%s.png" % all[i]["picture"]), Rect2(20, 16, 230, tall - 92)))
		var called := Ui.label(all[i]["name"], 40 if all[i]["name"].length() < 11 else 26, Rect2(8, tall - 74, 254, 64))
		called.clip_text = true
		tile.add_child(called)
		page.add_child(tile)
	add_grown_ups_button(page)
	show_screen(page)
	Voice.say(["say_who"])

func start_as(file: String) -> void:
	Save.switch_to(file)
	Look.use(Save.data["theme"])
	home()

## A picture of whoever is playing, to touch when it is somebody else's turn.
func add_player_button(page: Control) -> void:
	if Save.player_files().size() < 2:
		return
	var me := Save.player()
	var button := Ui.button("", 24, Rect2(1130, 568, 130, 136), who, Look.color("tile_0"))
	button.name = "Player"
	button.add_child(Ui.picture(load("res://themes/%s.png" % me["picture"]), Rect2(15, 8, 100, 88)))
	var called := Ui.label(me["name"], 22 if me["name"].length() < 11 else 15, Rect2(4, 98, 122, 32))
	called.clip_text = true
	button.add_child(called)
	page.add_child(button)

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
	for i in Content.WORLDS.size():
		var world: Dictionary = Content.WORLDS[i]
		var tile := Ui.button("", 30, Rect2(40 + i * 212, 170, 200, 240), open_world.bind(i), Look.color("tile_%d" % i))
		tile.name = world["title"]
		tile.add_child(Ui.label(world["face"], 82, Rect2(0, 24, 200, 130)))
		tile.add_child(Ui.label(world["title"], 36, Rect2(0, 158, 200, 60)))
		page.add_child(tile)
	var together := Ui.button("", 30, Rect2(40, 424, 412, 92), path, Look.color("tile_3"))
	together.name = "Together"
	together.add_child(Ui.label("🎲", 48, Rect2(14, 0, 90, 92)))
	together.add_child(Ui.label("Play together", 36, Rect2(100, 0, 300, 92)))
	page.add_child(together)
	if Look.decorations():
		page.add_child(Ui.button("Decorate", 30, Rect2(815, 20, 170, 96), decorate, Look.color("accent")))
	page.add_child(Ui.button("My words", 30, Rect2(1000, 20, 180, 96), my_book, Look.color("tile_3")))
	add_player_button(page)
	add_grown_ups_button(page)
	show_screen(page, "home")

## The quests for letters, numbers or sums.
func open_world(which: int) -> void:
	if Save.time_is_up():
		rest()
		return
	world_index = which
	var page := Control.new()
	page.name = "World"
	page.add_child(preload("res://scripts/castle.gd").new())
	page.add_child(Ui.button("Home", 30, Rect2(40, 20, 190, 96), home, Look.color("accent")))
	page.add_child(Ui.panel(Rect2(250, 20, 380, 96)))
	page.add_child(Ui.label(Content.WORLDS[which]["title"], 60, Rect2(250, 20, 380, 96)))
	# With everyone met there are no new friends to find, so she chooses who to go and see.
	var met := Save.friends_met(Look.id)
	if met and met.size() == Look.friends().size():
		var chosen: String = Save.data["visiting"].get(Look.id, "")
		var visiting := Ui.button("", 30, Rect2(645, 20, 230, 96), visit, Look.color("tile_2"))
		visiting.name = "Visiting"
		visiting.add_child(Ui.label("Visit", 34, Rect2(10, 0, 110, 96)))
		if chosen:
			visiting.add_child(Ui.picture(Look.picture("friend_" + chosen), Rect2(126, 8, 90, 80)))
		else:
			visiting.add_child(Ui.label("?", 60, Rect2(126, 0, 90, 96)))
		page.add_child(visiting)
	var order: Array = Content.WORLDS[which]["order"]
	var pitch := 402.0 / ceili(order.size() / 3.0)
	for place in order.size():
		var i: int = order[place]
		var open: bool = Save.unlocked(i)
		var spot := Rect2(40 + (place % 3) * 197, 130 + (place / 3) * pitch, 186, pitch - 10)
		var tile := Ui.button("", 30, spot, play.bind(i), Look.color(["tile_0", "tile_1", "tile_2", "tile_3", "accent"][place % 5]))
		tile.name = "Stage%d" % i
		tile.disabled = not open
		# A picture of the game, as she can't read its name yet. The small number is the key that opens it.
		var face: String = Content.STAGES[i]["face"] if open else "🔒"
		var number := Ui.label(face, int(pitch * (0.42 if face.length() < 4 else 0.34)), Rect2(0, 0, 186, pitch * 0.62))
		if open:
			var key := Ui.label(str((place + 1) % 10), 16, Rect2(8, 4, 24, 24))
			key.modulate.a = 0.55
			tile.add_child(key)
		var caption := Ui.label(Content.STAGES[i]["title"], 19, Rect2(0, pitch * 0.58, 186, pitch * 0.28))
		tile.add_child(number)
		tile.add_child(caption)
		if not open:
			number.modulate.a = 0.5
			caption.modulate.a = 0.5
		page.add_child(tile)
	show_screen(page, "home")

const HOLD := 2.0 # seconds, so a child does not wander in

func add_grown_ups_button(page: Control) -> void:
	var button := Ui.button("Grown-ups: hold", 20, Rect2(20, 20, 210, 54), func(): pass)
	button.name = "GrownUpsButton"
	# Fills up while it is held, so you can see it is working and how long is left.
	var fill := Ui.panel(Rect2(26, 43, 0, 5), Look.color("accent").darkened(0.35), 2)
	fill.name = "Fill"
	button.add_child(fill)
	# A quiet dot for a grown-up to notice when there is a newer version. It asks nothing of a child.
	var dot := Ui.panel(Rect2(190, 6, 14, 14), Color("C2571A"), 7)
	dot.name = "Update"
	dot.visible = Updates.state == Updates.FOUND
	button.add_child(dot)
	button.button_down.connect(func(): holding = true; hold_time = 0.0)
	button.button_up.connect(func(): holding = false; show_hold(button))
	page.add_child(button)

func show_hold(button: Button) -> void:
	button.text = "Opening in %d..." % maxi(1, ceili(HOLD - hold_time)) if holding else "Grown-ups: hold"
	button.get_node("Fill").size.x = 158.0 * minf(1.0, hold_time / HOLD) if holding else 0.0

func _input(_event: InputEvent) -> void:
	since_input = 0.0

func _process(delta: float) -> void:
	since_input += delta
	Engine.max_fps = CALM_FPS if screen and screen.name in ["Home", "World", "Rest"] and since_input > CALM_AFTER else 0
	# Music only where there is nothing to listen for, and not in an empty room.
	Voice.tune = {"Home": "home", "World": "home", "Decorate": "decorate"}.get(str(screen.name), "") if since_input < MUSIC_STOPS_AFTER else ""
	if screen and screen.name in ["Quest", "Decorate", "Book", "Path"] and since_input < IDLE_AFTER:
		Save.play_time(delta)
	var playing: bool = screen != null and screen.name not in ["GrownUps", "Progress", "Rest", "Who"]
	if playing:
		Save.session_time(delta)
		if Save.in_session() and Save.time_is_up() and screen.name in ["Home", "World"]:
			rest()
	timer.visible = playing and Save.time_given() > 0.0
	if timer.visible:
		timer.show_time(Save.time_left(), Save.time_given())
	if screen and screen.has_node("GrownUpsButton"):
		screen.get_node("GrownUpsButton/Update").visible = Updates.state == Updates.FOUND
	if holding:
		hold_time += delta
		if hold_time > HOLD:
			grown_ups()
		elif screen.has_node("GrownUpsButton"):
			show_hold(screen.get_node("GrownUpsButton"))

func grown_ups() -> void:
	var page := preload("res://scripts/grownups.gd").new()
	page.closed.connect(home)
	page.progress.connect(show_progress)
	page.switched.connect(func():
		Look.use(Save.data["theme"])
		grown_ups())
	show_screen(page)

func show_progress() -> void:
	var page := preload("res://scripts/progress.gd").new()
	page.closed.connect(grown_ups)
	show_screen(page)

func my_book() -> void:
	if Save.time_is_up():
		rest()
		return
	var page := preload("res://scripts/book.gd").new()
	page.closed.connect(home)
	show_screen(page, "home")

## A dice game for two, along a path of numbers.
func path() -> void:
	if Save.time_is_up():
		rest()
		return
	var page := preload("res://scripts/path.gd").new()
	page.closed.connect(home)
	page.again.connect(path)
	show_screen(page)

func visit() -> void:
	var page := preload("res://scripts/visit.gd").new()
	page.closed.connect(func(): open_world(world_index))
	show_screen(page, "home")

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
	world_index = Content.WORLDS.find(Content.world_of(index))
	var numbers := index in Content.ALL_NUMBERS
	var kind := "patterns" if index == Content.PATTERN else "numbers" if numbers else "letters"
	var page: Control = load("res://scripts/%s_world.gd" % kind).new()
	page.stage_index = index
	page.closed.connect(func(): open_world(world_index))
	page.again.connect(play)
	# Number quests visit the same places as the letter quests.
	show_screen(page, "background_%d" % (5 if index == Content.PATTERN else index - Content.COUNT if numbers else Content.FIRST if index == Content.TALK else index))

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_ESCAPE:
			if screen.name in ["Quest", "Visit"]:
				open_world(world_index)
			elif screen.name == "Who":
				pass # somebody has to be chosen
			else:
				home()
		elif screen.name == "Home" and event.unicode >= KEY_1 and event.unicode < KEY_1 + Content.WORLDS.size():
			open_world(event.unicode - KEY_1)
		elif screen.name == "Home" and event.unicode == KEY_1 + Content.WORLDS.size():
			path()
		elif screen.name == "Who" and event.unicode >= KEY_1 and event.unicode < KEY_1 + Save.player_files().size():
			start_as(Save.player_files()[event.unicode - KEY_1])
		elif screen.name == "World" and event.unicode >= KEY_0 and event.unicode <= KEY_9:
			var order: Array = Content.WORLDS[world_index]["order"]
			var place := posmod(event.unicode - KEY_1, 10) # 0 is the tenth
			if place < order.size() and Save.unlocked(order[place]):
				play(order[place])
		elif event.keycode == KEY_F11:
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
