extends Control
## For grown-ups: record your own voice, unlock stages, change theme, quit.

signal closed
signal progress

var keys: Array[String] = Content.voice_keys(Look.theme_words())
var index := 0
var microphone := AudioStreamPlayer.new()
var recorder: AudioEffectRecord
var warming_up := false

## Many microphones give a loud thump as they switch on, which would land in the first take.
const WARM_UP := 1.5

var bus := -1
var heading: Label
var status: Label
var count: Label
var record_button: Button
var unlock_button: Button
var theme_button: Button
var limit_button: Button
var session_button: Button
var session_label: Label
var order_button: Button
var played: Label
var chips := {} # one small button for each letter sound and name
var music_button: Button
var effects_button: Button

const LIMITS: Array[int] = [0, 10, 15, 20, 30, 45, 60]

func _ready() -> void:
	name = "GrownUps"
	# Carry on from where recording stopped last time.
	for i in keys.size():
		if not Voice.has_recording(keys[i]):
			index = i
			break
	add_child(Ui.panel(Rect2(60, 20, 1160, 680)))
	add_child(Ui.label("Grown-ups", 44, Rect2(60, 26, 1160, 64)))
	add_child(Ui.button("Done", 28, Rect2(1040, 32, 150, 60), func(): closed.emit(), Look.color("accent")))
	add_child(Ui.label("Record your voice. For letters, say the short sound (\"sss\", not \"ess\" or \"suh\"). Pick any one to record it again.", 21, Rect2(60, 100, 1160, 36)))
	add_child(Ui.button("Progress", 28, Rect2(90, 32, 170, 60), func(): progress.emit(), Look.color("accent")))
	heading = Ui.label("", 36, Rect2(160, 246, 960, 50))
	count = Ui.label("", 22, Rect2(260, 298, 760, 30))
	status = Ui.label("", 24, Rect2(260, 324, 760, 36))
	add_child(heading)
	add_child(count)
	add_child(status)
	add_row("Sounds", "sound_", 134)
	add_row("Names", "name_", 174)
	add_row("Numbers", "num_", 214)
	# Record and Next sit together, because recording is mostly those two, over and over.
	add_child(with_key("←", Ui.button("Back", 32, Rect2(100, 372, 150, 104), move.bind(-1), Look.color("tile_0"))))
	record_button = with_key("Space", Ui.button("Record", 36, Rect2(264, 372, 280, 104), toggle_record, Look.color("tile_1")))
	add_child(record_button)
	add_child(with_key("→", Ui.button("Next", 36, Rect2(558, 372, 240, 104), move.bind(1), Look.color("tile_0"))))
	add_child(with_key("Enter", Ui.button("Play", 32, Rect2(812, 372, 177, 104), play, Look.color("tile_2"))))
	add_child(Ui.button("Remove", 28, Rect2(1003, 372, 177, 104), remove, Look.color("tile_3")))
	unlock_button = setting(100, 484, 260, toggle_unlock, "tile_0")
	theme_button = setting(373, 484, 260, next_theme, "tile_0")
	order_button = setting(646, 484, 261, next_order, "tile_0")
	setting(920, 484, 260, func(): get_tree().quit(), "tile_0").text = "Quit Questling"
	limit_button = setting(100, 540, 260, next_limit, "tile_1")
	setting(373, 540, 260, more_time, "tile_1").text = "10 more minutes"
	music_button = setting(646, 540, 125, toggle.bind("music"), "tile_1")
	effects_button = setting(782, 540, 125, toggle.bind("effects"), "tile_1")
	played = Ui.label("", 19, Rect2(920, 540, 260, 50))
	add_child(played)
	# A set time for right now: 5 minutes less, start or end, 5 minutes more.
	setting(100, 596, 80, change_session.bind(-5), "accent").text = "- 5"
	session_button = setting(192, 596, 349, toggle_session, "accent")
	setting(553, 596, 80, change_session.bind(5), "accent").text = "+ 5"
	session_label = Ui.label("", 19, Rect2(646, 596, 534, 50))
	add_child(session_label)
	add_child(Ui.label("Recordings and progress stay on this computer.   Questling by Satal: github.com/Satal/questling   (AGPL v3)", 18, Rect2(60, 650, 1160, 40)))
	refresh()

func setting(left: float, top: float, width: float, action: Callable, colour: String) -> Button:
	var button := Ui.button("", 21, Rect2(left, top, width, 50), action, Look.color(colour))
	for state in ["normal", "hover", "pressed"]:
		button.get_theme_stylebox(state).set_content_margin_all(4)
	add_child(button)
	return button

## A small button for each letter: green once it is in your voice.
func add_row(title: String, start: String, top: float) -> void:
	add_child(Ui.label(title, 19, Rect2(66, top, 90, 36)))
	var row := keys.filter(func(key): return key.begins_with(start))
	if start == "num_":
		row = row.slice(0, 28) # the hundreds are a Next away
	for i in row.size():
		var chip := Ui.button(row[i].trim_prefix(start), 21 if start != "num_" else 17, Rect2(158 + i * 33.6, top, 31, 36), go_to.bind(row[i]))
		chips[row[i]] = chip
		add_child(chip)

func refresh() -> void:
	var recorded := keys.filter(Voice.has_recording).size()
	heading.text = Content.voice_text(keys[index])
	heading.add_theme_font_size_override("font_size", 36 if heading.text.length() < 40 else 30)
	count.text = "%d of %d    Recorded so far: %d" % [index + 1, keys.size(), recorded]
	for key in chips:
		var fill := Look.color("tile_1") if Voice.has_recording(key) else Color("E8E2D6")
		for state in ["normal", "hover", "pressed"]:
			var style := Ui.box(fill, 8, Ui.INK, 3 if key == keys[index] else 0)
			style.set_content_margin_all(0)
			chips[key].add_theme_stylebox_override(state, style)
	status.text = "Your voice" if Voice.has_recording(keys[index]) else "A made-up voice for now" if Voice.has_stand_in(keys[index]) else "Computer voice for now"
	unlock_button.text = "All unlocked" if Save.data["unlock_all"] else "Unlock: in order"
	var limit := int(Save.data["limit_minutes"])
	limit_button.text = "Daily time: %d minutes" % limit if limit else "Daily time: no limit"
	var extra := int(Save.today()["extra"])
	played.text = "Played today: %d min" % roundi(Save.today()["seconds"] / 60.0) + ("\nTime today: %d min" % (limit + extra) if limit and extra else "")
	var minutes := int(Save.data["session_minutes"])
	if Save.in_session() and not Save.time_is_up():
		session_button.text = "End this session"
		session_label.text = "%s left. It carries on when you press Done." % preload("res://scripts/timer.gd").words(ceili(Save.time_left()))
	else:
		session_button.text = "Give %d minutes now" % minutes
		session_label.text = "Starts when you press Done, whatever today's time says."
	music_button.text = "Music: on" if Save.data["music"] else "Music: off"
	effects_button.text = "Effects: on" if Save.data["effects"] else "Effects: off"
	order_button.text = "Order: " + Content.ORDERS[Save.data["order"]]["title"]
	theme_button.text = "Theme: " + Look.info["title"]

func go_to(key: String) -> void:
	move(keys.find(key) - index)

func move(by: int) -> void:
	if recorder and recorder.is_recording_active():
		return
	index = posmod(index + by, keys.size())
	refresh()

## Shows which key does the same job, small, under a button's own words.
func with_key(key: String, button: Button) -> Button:
	var hint := Ui.label(key, 17, Rect2(0, button.size.y - 32, button.size.x, 26))
	hint.modulate.a = 0.6
	button.add_child(hint)
	return button

func play() -> void:
	if not (recorder and recorder.is_recording_active()):
		Voice.say([keys[index]])

## Space records and stops, the arrows move, Enter plays. Pressing a letter goes to its sound, and pressing it again goes to its name.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_SPACE: toggle_record()
		KEY_LEFT: move(-1)
		KEY_RIGHT: move(1)
		KEY_ENTER, KEY_KP_ENTER: play()
	if event.unicode == 0:
		return
	var letter := char(event.unicode).to_lower()
	if letter in Content.LETTERS:
		var sound := keys.find("sound_" + letter)
		move((keys.find("name_" + letter) if index == sound else sound) - index)

func open_microphone() -> void:
	AudioServer.add_bus()
	bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "Microphone")
	AudioServer.set_bus_mute(bus, true)
	recorder = AudioEffectRecord.new()
	recorder.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(bus, recorder)
	microphone.stream = AudioStreamMicrophone.new()
	microphone.bus = "Microphone"
	add_child(microphone)
	microphone.play()

func toggle_record() -> void:
	if warming_up:
		return
	if recorder == null:
		warming_up = true
		status.text = "Switching the microphone on..."
		record_button.text = "Wait..."
		open_microphone()
		await get_tree().create_timer(WARM_UP).timeout
		if not is_inside_tree():
			return
		warming_up = false
	if not recorder.is_recording_active():
		Voice.stop()
		Voice.effects.stop() # or the button's own sound is recorded too
		recorder.set_recording_active(true)
		record_button.text = "Stop"
		status.text = "Listening..."
		return
	recorder.set_recording_active(false)
	record_button.text = "Record"
	var take := Voice.tidy(recorder.get_recording())
	if take == null or take.data.is_empty():
		status.text = "I couldn't hear anything. Is the microphone on?"
		return
	DirAccess.make_dir_recursive_absolute(Voice.folder)
	take.save_to_wav(Voice.recording_path(keys[index]))
	refresh()
	Voice.say([keys[index]])

func remove() -> void:
	if Voice.has_recording(keys[index]):
		DirAccess.remove_absolute(Voice.recording_path(keys[index]))
	refresh()

func toggle_unlock() -> void:
	Save.data["unlock_all"] = not Save.data["unlock_all"]
	Save.store()
	refresh()

## Turns "music" or "effects" on or off.
func toggle(what: String) -> void:
	Save.data[what] = not Save.data[what]
	Save.store()
	refresh()

func next_order() -> void:
	var all := Content.ORDERS.keys()
	Save.data["order"] = all[(all.find(Save.data["order"]) + 1) % all.size()]
	Save.store()
	refresh()

func next_limit() -> void:
	Save.data["limit_minutes"] = LIMITS[(LIMITS.find(int(Save.data["limit_minutes"])) + 1) % LIMITS.size()]
	Save.store()
	refresh()

func toggle_session() -> void:
	if Save.in_session() and not Save.time_is_up():
		Save.end_session()
	else:
		Save.start_session(int(Save.data["session_minutes"]))
	refresh()

## Changes the time that is left if a session is running, or else how long the next one will be.
func change_session(minutes: int) -> void:
	if Save.in_session() and not Save.time_is_up():
		Save.change_session(minutes)
	else:
		Save.data["session_minutes"] = clampi(int(Save.data["session_minutes"]) + minutes, 5, 120)
		Save.store()
	refresh()

func more_time() -> void:
	Save.more_time(10)
	refresh()

func next_theme() -> void:
	var all := Look.available()
	Look.use(all[(all.find(Look.id) + 1) % all.size()])
	Save.data["theme"] = Look.id
	keys = Content.voice_keys(Look.theme_words())
	index = mini(index, keys.size() - 1)
	Save.store()
	refresh()

func _exit_tree() -> void:
	if bus >= 0:
		microphone.stop()
		AudioServer.remove_bus(AudioServer.get_bus_index("Microphone"))
