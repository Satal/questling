extends Control
## For grown-ups, in five parts: how long to play, recording your own voice, settings, who plays, and progress.
## Time, settings and progress belong to whoever is playing, so their name is at the top. Recordings are for everybody.

signal closed
signal progress
signal switched # somebody else is playing now

var keys: Array[String] = Content.voice_keys(Look.theme_words())
var index := 0
var microphone := AudioStreamPlayer.new()
var recorder: AudioEffectRecord
var warming_up := false

## Many microphones give a loud thump as they switch on, which would land in the first take.
const WARM_UP := 1.5

var bus := -1
var title: Label
var heading: Label
var removing := "" # the file of the child about to be removed, while we ask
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
var version_label: Label
var update_button: Button
var automatic_button: Button

const LIMITS: Array[int] = [0, 10, 15, 20, 30, 45, 60]

func _ready() -> void:
	name = "GrownUps"
	# Carry on from where recording stopped last time.
	for i in keys.size():
		if not Voice.has_recording(keys[i]):
			index = i
			break
	add_child(Ui.panel(Rect2(60, 20, 1160, 680)))
	title = Ui.label("", 44, Rect2(320, 26, 710, 64))
	title.clip_text = true
	add_child(title)
	add_child(Ui.button("Quit Questling", 24, Rect2(90, 32, 220, 60), func(): get_tree().quit(), Look.color("tile_0")))
	add_child(Ui.button("Done", 24, Rect2(1040, 32, 150, 60), func(): closed.emit(), Look.color("accent")))
	for i in TABS.size():
		var tab := Ui.button(TABS[i], 28, Rect2(90 + i * 221, 106, 212, 58), open_tab.bind(TABS[i]))
		tab.name = TABS[i]
		add_child(tab)
		if TABS[i] != "Progress": # which has a screen of its own
			pages[TABS[i]] = Control.new()
			add_child(pages[TABS[i]])
	time_page()
	voice_page()
	settings_page()
	children_page()
	add_child(Ui.label("Recordings and progress stay on this computer.   Questling by Satal: github.com/Satal/questling   (AGPL v3)", 18, Rect2(60, 654, 1160, 40)))
	open_tab(tab_open)

const TABS: Array[String] = ["Time", "Voice", "Settings", "Children", "Progress"]
static var tab_open := "Time" # stays on the last one used until the game is closed
var pages := {}
var page: Control # where the next things are added

func open_tab(which: String) -> void:
	if warming_up or (recorder and recorder.is_recording_active()):
		return
	if which == "Progress":
		progress.emit()
		return
	tab_open = which
	for each in pages:
		pages[each].visible = each == which
	for each in TABS:
		var fill := Look.color("accent") if each == which else Color("E8E2D6")
		get_node(each).add_theme_stylebox_override("normal", Ui.box(fill))
		get_node(each).add_theme_stylebox_override("hover", Ui.box(fill.lightened(0.35), 28, Ui.INK, 4))
	refresh()

func time_page() -> void:
	page = pages["Time"]
	title_line("Play now", "A set time for right now, whatever today's time says. It starts when you press Done.", 184)
	# 5 minutes less, start or end, 5 minutes more.
	setting(120, 276, 130, change_session.bind(-5), "tile_2").text = "- 5"
	session_button = setting(270, 276, 440, toggle_session, "accent")
	setting(730, 276, 130, change_session.bind(5), "tile_2").text = "+ 5"
	session_label = Ui.label("", 28, Rect2(880, 276, 300, 76))
	page.add_child(session_label)
	title_line("Every day", "Only time spent playing counts. A game is never cut short.", 410)
	limit_button = setting(120, 502, 380, next_limit, "tile_1")
	setting(520, 502, 340, more_time, "tile_1").text = "10 more minutes"
	played = Ui.label("", 24, Rect2(880, 502, 300, 76))
	page.add_child(played)

func voice_page() -> void:
	page = pages["Voice"]
	page.add_child(Ui.label("For letters, say the short sound (\"sss\", not \"ess\" or \"suh\"). Pick any one to record it again.", 22, Rect2(60, 176, 1160, 36)))
	add_row("Sounds", "sound_", 222)
	add_row("Names", "name_", 268)
	add_row("Numbers", "num_", 314)
	heading = Ui.label("", 40, Rect2(160, 366, 960, 60))
	count = Ui.label("", 22, Rect2(260, 432, 760, 30))
	status = Ui.label("", 24, Rect2(260, 462, 760, 36))
	page.add_child(heading)
	page.add_child(count)
	page.add_child(status)
	# Record and Next sit together, because recording is mostly those two, over and over.
	page.add_child(with_key("←", Ui.button("Back", 32, Rect2(100, 520, 150, 116), move.bind(-1), Look.color("tile_0"))))
	record_button = with_key("Space", Ui.button("Record", 36, Rect2(264, 520, 280, 116), toggle_record, Look.color("tile_1")))
	page.add_child(record_button)
	page.add_child(with_key("→", Ui.button("Next", 36, Rect2(558, 520, 240, 116), move.bind(1), Look.color("tile_0"))))
	page.add_child(with_key("Enter", Ui.button("Play", 32, Rect2(812, 520, 177, 116), play, Look.color("tile_2"))))
	page.add_child(Ui.button("Remove", 28, Rect2(1003, 520, 177, 116), remove, Look.color("tile_3")))

func settings_page() -> void:
	page = pages["Settings"]
	title_line("Learning", "Open every quest at once, and match the letter order your school uses.", 184)
	unlock_button = setting(120, 276, 500, toggle_unlock, "tile_0")
	order_button = setting(660, 276, 500, next_order, "tile_0")
	title_line("Look and sound", "Music only plays between games, never during one.", 410)
	theme_button = setting(120, 502, 380, next_theme, "tile_1")
	music_button = setting(520, 502, 310, toggle.bind("music"), "tile_1")
	effects_button = setting(850, 502, 310, toggle.bind("effects"), "tile_1")
	version_label = Ui.label("", 22, Rect2(120, 594, 520, 52))
	version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	page.add_child(version_label)
	automatic_button = small("", Rect2(660, 594, 240, 52), func(): Updates.set_automatic(not Updates.automatic), "tile_2")
	page.add_child(automatic_button)
	update_button = small("", Rect2(920, 594, 240, 52), update, "accent")
	page.add_child(update_button)
	Updates.changed.connect(show_updates)
	show_updates()

## One button that does whatever comes next.
func update() -> void:
	if not Updates.can_install() or Updates.state == Updates.FAILED:
		OS.shell_open(Updates.PAGE)
	elif Updates.state == Updates.FOUND:
		Updates.install()
	else:
		Updates.look()

func show_updates() -> void:
	var here := "Questling " + Updates.version()
	var next := "Questling " + str(Updates.found.get("version", ""))
	automatic_button.visible = Updates.can_install()
	automatic_button.text = "Look by itself: %s" % ("on" if Updates.automatic else "off")
	update_button.text = "Look for updates"
	update_button.disabled = Updates.state in [Updates.LOOKING, Updates.FETCHING, Updates.INSTALLING]
	match Updates.state:
		Updates.LOOKING: version_label.text = here + ". Looking for a newer one..."
		Updates.NEWEST: version_label.text = here + " is the newest version."
		Updates.FOUND:
			version_label.text = next + " is ready. It takes a minute."
			update_button.text = "Update now"
		Updates.FETCHING: version_label.text = "Fetching %s: %d%%" % [next, int(Updates.part_fetched() * 100)]
		Updates.INSTALLING: version_label.text = "Installing. Questling will open again."
		Updates.FAILED:
			version_label.text = Updates.problem
			update_button.text = "Open its web page"
		_: version_label.text = here
	if not Updates.can_install():
		version_label.text = here + (". Move it to Applications to update it." if Updates.on_loan() else "")
		update_button.text = "See all versions"

## Everybody who plays. Built again after each change.
func children_page() -> void:
	page = pages["Children"]
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()
	var all := Save.players()
	title_line("Children", "Each has their own progress, time and theme. Recordings are shared.", 176)
	if all.size() < Save.MOST_PLAYERS:
		var add := Ui.button("+ Add a child", 24, Rect2(940, 188, 220, 52), add_child_player, Look.color("tile_1"))
		add.name = "Add"
		page.add_child(add)
	for i in all.size():
		var one: Dictionary = all[i]
		var top := 262.0 + i * 64
		var here: bool = one["file"] == Save.path
		var row := Ui.panel(Rect2(110, top, 1060, 60), Color(Look.color("accent"), 0.35) if here else Color("F3EBDC"), 16)
		row.name = "Row%d" % (i + 1)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		page.add_child(row)
		if one["file"] == removing:
			var ask := Ui.label("Remove %s and all their progress?" % one["name"], 24, Rect2(20, 0, 560, 60))
			ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			ask.clip_text = true
			row.add_child(ask)
			row.add_child(small("Keep", Rect2(600, 6, 200, 48), func(): removing = ""; children_page(), "tile_1"))
			row.add_child(small("Yes, remove", Rect2(820, 6, 220, 48), remove_child_player.bind(one["file"]), "tile_0"))
			continue
		# Only the one who is playing can be changed, so nothing is ever written to the wrong child.
		var face := small("", Rect2(16, 3, 76, 54), next_picture, "tile_2")
		face.name = "Face"
		face.disabled = not here
		face.add_child(Ui.picture(load("res://themes/%s.png" % one["picture"]), Rect2(8, 3, 60, 48)))
		row.add_child(face)
		if here:
			var box := LineEdit.new()
			box.name = "Name"
			box.text = Save.data["name"]
			box.placeholder_text = "Type a name"
			box.max_length = 16
			box.position = Vector2(108, 6)
			box.size = Vector2(420, 48)
			box.add_theme_font_override("font", Look.letter_font)
			box.add_theme_font_size_override("font_size", 22)
			box.add_theme_color_override("font_color", Ui.INK)
			box.add_theme_color_override("font_placeholder_color", Color(Ui.INK, 0.45))
			box.add_theme_color_override("caret_color", Ui.INK)
			for state in ["normal", "focus"]:
				var style := Ui.box(Color.WHITE, 12, Ui.INK, 2 if state == "focus" else 0)
				style.set_content_margin_all(3)
				style.content_margin_left = 14
				box.add_theme_stylebox_override(state, style)
			box.text_changed.connect(rename)
			box.text_submitted.connect(func(_text): box.release_focus())
			row.add_child(box)
			row.add_child(Ui.label("Playing now", 22, Rect2(600, 0, 200, 60)))
		else:
			var called := Ui.label(one["name"], 26, Rect2(122, 0, 460, 60))
			called.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			row.add_child(called)
			var choose := small("Switch to", Rect2(600, 6, 200, 48), switch_child.bind(one["file"]), "tile_1")
			choose.name = "Switch"
			row.add_child(choose)
		if all.size() > 1:
			var gone := small("Remove", Rect2(820, 6, 220, 48), func(): removing = one["file"]; children_page(), "tile_3")
			gone.name = "Remove"
			row.add_child(gone)

func small(text: String, rect: Rect2, action: Callable, colour: String) -> Button:
	var button := Ui.button(text, 22, rect, action, Look.color(colour))
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style: StyleBoxFlat = button.get_theme_stylebox(state).duplicate()
		style.set_corner_radius_all(14)
		style.set_content_margin_all(2)
		button.add_theme_stylebox_override(state, style)
	return button

func rename(text: String) -> void:
	Save.data["name"] = text.strip_edges()
	Save.store()
	refresh()

func next_picture() -> void:
	var all := Save.faces()
	Save.data["picture"] = all[(all.find(Save.player()["picture"]) + 1) % all.size()]
	Save.store()
	children_page()

func add_child_player() -> void:
	removing = ""
	Save.add_player()
	# Straight on to the new one, ready for a name.
	switch_child(Save.player_files()[-1])

func switch_child(file: String) -> void:
	Save.switch_to(file)
	switched.emit()

func remove_child_player(file: String) -> void:
	removing = ""
	Save.remove_player(file)
	switched.emit()

## The name of a group of settings, and a line to explain it.
func title_line(words: String, about: String, top: float) -> void:
	for line in [[words, 30, top, 44], [about, 21, top + 44, 32]]:
		var text := Ui.label(line[0], line[1], Rect2(120, line[2], 1040, line[3]))
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		page.add_child(text)

func setting(left: float, top: float, width: float, action: Callable, colour: String) -> Button:
	var button := Ui.button("", 26, Rect2(left, top, width, 76), action, Look.color(colour))
	page.add_child(button)
	return button

## A small button for each letter: green once it is in your voice.
func add_row(words: String, start: String, top: float) -> void:
	page.add_child(Ui.label(words, 19, Rect2(66, top, 90, 36)))
	var row := keys.filter(func(key): return key.begins_with(start))
	if start == "num_":
		row = row.slice(0, 28) # the hundreds are a Next away
	for i in row.size():
		var chip := Ui.button(row[i].trim_prefix(start), 21 if start != "num_" else 17, Rect2(158 + i * 33.6, top, 31, 36), go_to.bind(row[i]))
		chips[row[i]] = chip
		page.add_child(chip)

func refresh() -> void:
	title.text = "Grown-ups: %s" % Save.player()["name"] if Save.data["name"] or Save.player_files().size() > 1 else "Grown-ups"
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
	unlock_button.text = "Quests: all open" if Save.data["unlock_all"] else "Quests: open one by one"
	var limit := int(Save.data["limit_minutes"])
	limit_button.text = "Daily time: %d minutes" % limit if limit else "Daily time: no limit"
	var extra := int(Save.today()["extra"])
	played.text = "Played today: %d min" % roundi(Save.today()["seconds"] / 60.0) + ("\nAllowed today: %d min" % (limit + extra) if limit and extra else "")
	var minutes := int(Save.data["session_minutes"])
	if Save.in_session() and not Save.time_is_up():
		session_button.text = "End this session"
		session_label.text = "%s left" % preload("res://scripts/timer.gd").words(ceili(Save.time_left()))
	else:
		session_button.text = "Give %d minutes now" % minutes
		session_label.text = "Not started"
	music_button.text = "Music: on" if Save.data["music"] else "Music: off"
	effects_button.text = "Effects: on" if Save.data["effects"] else "Effects: off"
	order_button.text = "Letter order: " + Content.ORDERS[Save.data["order"]]["title"]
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
	if not event.is_pressed() or event.is_echo() or tab_open != "Voice":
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
