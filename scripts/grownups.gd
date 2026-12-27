extends Control
## For grown-ups: record your own voice, unlock stages, change theme, quit.

signal closed
signal progress

var keys: Array[String] = Content.voice_keys(Look.theme_words(), Save.data["order"])
var index := 0
var microphone := AudioStreamPlayer.new()
var recorder: AudioEffectRecord
var bus := -1
var heading: Label
var status: Label
var count: Label
var record_button: Button
var unlock_button: Button
var theme_button: Button
var limit_button: Button
var order_button: Button
var played: Label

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
	add_child(Ui.button("Done", 28, Rect2(1040, 40, 150, 60), func(): closed.emit(), Look.color("accent")))
	add_child(Ui.label("Record your voice. For letters, say the short sound (\"sss\", not \"ess\" or \"suh\").", 24, Rect2(60, 110, 1160, 40)))
	add_child(Ui.button("Progress", 28, Rect2(90, 40, 170, 60), func(): progress.emit(), Look.color("accent")))
	heading = Ui.label("", 76, Rect2(260, 165, 760, 120))
	count = Ui.label("", 22, Rect2(260, 285, 760, 36))
	status = Ui.label("", 24, Rect2(260, 320, 760, 40))
	add_child(heading)
	add_child(count)
	add_child(status)
	add_child(Ui.button("Back", 28, Rect2(100, 190, 140, 80), move.bind(-1), Look.color("tile_0")))
	add_child(Ui.button("Next", 28, Rect2(1040, 190, 140, 80), move.bind(1), Look.color("tile_0")))
	record_button = Ui.button("Record", 32, Rect2(260, 380, 240, 90), toggle_record, Look.color("tile_1"))
	add_child(record_button)
	add_child(Ui.button("Play", 32, Rect2(520, 380, 240, 90), func(): Voice.say([keys[index]]), Look.color("tile_2")))
	add_child(Ui.button("Remove", 32, Rect2(780, 380, 240, 90), remove, Look.color("tile_3")))
	unlock_button = Ui.button("", 24, Rect2(100, 490, 260, 70), toggle_unlock, Look.color("tile_0"))
	theme_button = Ui.button("", 21, Rect2(373, 490, 260, 70), next_theme, Look.color("tile_0"))
	add_child(unlock_button)
	add_child(theme_button)
	add_child(Ui.button("Quit Questling", 24, Rect2(920, 490, 260, 70), func(): get_tree().quit(), Look.color("tile_0")))
	order_button = Ui.button("", 22, Rect2(646, 490, 261, 70), next_order, Look.color("tile_0"))
	add_child(order_button)
	limit_button = Ui.button("", 24, Rect2(100, 572, 340, 70), next_limit, Look.color("tile_1"))
	add_child(limit_button)
	add_child(Ui.button("10 more minutes today", 24, Rect2(470, 572, 340, 70), more_time, Look.color("tile_1")))
	played = Ui.label("", 24, Rect2(840, 572, 340, 70))
	add_child(played)
	add_child(Ui.label("Recordings and progress stay on this computer.   Questling by Satal: github.com/Satal/questling   (AGPL v3)", 18, Rect2(60, 650, 1160, 40)))
	refresh()

func refresh() -> void:
	var recorded := keys.filter(Voice.has_recording).size()
	heading.text = Content.voice_text(keys[index])
	heading.add_theme_font_size_override("font_size", 76 if heading.text.length() < 18 else 44)
	count.text = "%d of %d    Recorded so far: %d" % [index + 1, keys.size(), recorded]
	status.text = "Your voice" if Voice.has_recording(keys[index]) else "Computer voice for now"
	unlock_button.text = "All unlocked" if Save.data["unlock_all"] else "Unlock: in order"
	var limit := int(Save.data["limit_minutes"])
	limit_button.text = "Daily time: %d minutes" % limit if limit else "Daily time: no limit"
	var extra := int(Save.today()["extra"])
	played.text = "Played today: %d min" % roundi(Save.today()["seconds"] / 60.0) + ("\nTime today: %d min" % (limit + extra) if limit and extra else "")
	order_button.text = "Order: " + Content.ORDERS[Save.data["order"]]["title"]
	theme_button.text = "Theme: " + Look.info["title"]

func move(by: int) -> void:
	if recorder and recorder.is_recording_active():
		return
	index = posmod(index + by, keys.size())
	refresh()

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
	if recorder == null:
		open_microphone()
	if not recorder.is_recording_active():
		Voice.stop()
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

func next_order() -> void:
	var all := Content.ORDERS.keys()
	Save.data["order"] = all[(all.find(Save.data["order"]) + 1) % all.size()]
	Save.store()
	var current := keys[index]
	keys = Content.voice_keys(Look.theme_words(), Save.data["order"])
	index = keys.find(current)
	refresh()

func next_limit() -> void:
	Save.data["limit_minutes"] = LIMITS[(LIMITS.find(int(Save.data["limit_minutes"])) + 1) % LIMITS.size()]
	Save.store()
	refresh()

func more_time() -> void:
	Save.more_time(10)
	refresh()

func next_theme() -> void:
	var all := Look.available()
	Look.use(all[(all.find(Look.id) + 1) % all.size()])
	Save.data["theme"] = Look.id
	keys = Content.voice_keys(Look.theme_words(), Save.data["order"])
	index = mini(index, keys.size() - 1)
	Save.store()
	refresh()

func _exit_tree() -> void:
	if bus >= 0:
		microphone.stop()
		AudioServer.remove_bus(AudioServer.get_bus_index("Microphone"))
