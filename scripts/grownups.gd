extends Control
## For grown-ups: record your own voice, unlock stages, change theme, quit.

signal closed

var keys: Array[String] = Content.voice_keys(Look.treasure_words())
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
	unlock_button = Ui.button("", 24, Rect2(100, 540, 340, 80), toggle_unlock, Look.color("tile_0"))
	theme_button = Ui.button("", 24, Rect2(470, 540, 340, 80), next_theme, Look.color("tile_0"))
	add_child(unlock_button)
	add_child(theme_button)
	add_child(Ui.button("Quit Questling", 24, Rect2(840, 540, 340, 80), func(): get_tree().quit(), Look.color("tile_0")))
	add_child(Ui.label("Recordings and progress stay on this computer.", 20, Rect2(60, 640, 1160, 40)))
	refresh()

func refresh() -> void:
	var recorded := keys.filter(Voice.has_recording).size()
	heading.text = Content.voice_text(keys[index])
	heading.add_theme_font_size_override("font_size", 76 if heading.text.length() < 18 else 44)
	count.text = "%d of %d    Recorded so far: %d" % [index + 1, keys.size(), recorded]
	status.text = "Your voice" if Voice.has_recording(keys[index]) else "Computer voice for now"
	unlock_button.text = "All stages: unlocked" if Save.data["unlock_all"] else "Stages: unlock in order"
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

func next_theme() -> void:
	var all := Look.available()
	Look.use(all[(all.find(Look.id) + 1) % all.size()])
	Save.data["theme"] = Look.id
	keys = Content.voice_keys(Look.treasure_words())
	index = mini(index, keys.size() - 1)
	Save.store()
	refresh()

func _exit_tree() -> void:
	if bus >= 0:
		microphone.stop()
		AudioServer.remove_bus(AudioServer.get_bus_index("Microphone"))
