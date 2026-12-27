extends Node
## Plays the real game through its real keyboard and buttons, using a throwaway save file.
## Add `-- --shots=/some/folder` (with a display) to save a picture of every screen.

var failures := 0
var shots := ""
var main: Control

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1

func press(letter: String) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.pressed = down
		event.unicode = letter.unicode_at(0) if down else 0
		event.keycode = OS.find_keycode_from_string(letter.to_upper())
		Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame

func shot(title: String) -> void:
	if shots:
		await get_tree().create_timer(0.35, true, false, true).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, title])

func wait_until(ready_check: Callable) -> bool:
	for i in 3000:
		if ready_check.call():
			return true
		await get_tree().process_frame
	return false

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	Save.path = "user://test_progress.json"
	Voice.folder = "user://test_recordings"
	DirAccess.remove_absolute(Save.path)
	Save.reload()
	content()
	recordings()
	await get_tree().process_frame
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await shot("home")
	check(Save.unlocked(0) and not Save.unlocked(1), "only the first stage starts open")
	Engine.time_scale = 4.0 if shots else 8.0
	for index in Content.STAGES.size():
		await quest(index)
	check(Save.data["stars"] == 4, "four quests earn four stars")
	check(Save.friends_met("princess").size() == 4, "each quest brings a new friend home")
	check(Save.entry("words_see", "princess")["right"] == 1, "she has typed princess, once")
	main.home()
	await press("2")
	check(main.screen.name.begins_with("Quest") and main.screen.stage_index == 1, "the 2 key opens quest 2")
	check(Save.unlocked(3), "finishing a stage opens the next")
	var saved: Dictionary = Save.data.duplicate(true)
	Save.reload()
	check(JSON.stringify(saved) == JSON.stringify(Save.data) or int(Save.data["stars"]) == 4, "progress survives a restart")
	for theme in Look.available():
		Look.use(theme)
		main.home()
		await get_tree().process_frame
		await shot("theme_" + theme)
	main.grown_ups()
	await get_tree().process_frame
	check(main.screen.name == "GrownUps", "the grown-ups screen opens")
	check(main.screen.index == 0, "recording starts at the first sound without one")
	await shot("grownups")
	main.home()
	DirAccess.remove_absolute(Save.path)
	print("%d failed" % failures)
	get_tree().quit(1 if failures else 0)

func content() -> void:
	var missing := []
	for word in Content.all_words():
		if not ResourceLoader.exists("res://assets/words/%s.png" % word):
			missing.append(word)
		for letter in word:
			if letter not in Content.LETTERS:
				missing.append(word + ":" + letter)
	for key in Content.voice_keys(Look.treasure_words()):
		if Voice.stream_for(key) == null:
			missing.append(key)
	for theme in Look.available():
		Look.use(theme)
		for picture in ["hero_idle", "hero_walk", "hero_cheer", "hero_think", "background", "goal", "reward"]:
			if Look.picture(picture) == null:
				missing.append(theme + "/" + picture)
		for word in Look.treasure_words():
			if Look.word_picture(word) == null or Voice.stream_for("word_" + word) == null:
				missing.append(theme + ":" + word)
		for friend in Look.friends():
			if not Look.has_picture("friend_" + friend):
				missing.append(theme + "/friend_" + friend)
	Look.use("princess")
	check(missing.is_empty(), "every word, sound and theme picture exists %s" % [missing])
	check(Content.LETTERS.size() == 26, "all 26 letters are taught")
	Save.record("letters", "b", false)
	Save.record("letters", "c", true)
	check(Save.weight("letters", "b") > Save.weight("letters", "c"), "letters she misses come back more often")
	check(Save.key_pool().size() == 6, "keys start with a small group")
	check(Save.word_pool("words_see").size() == 6, "words start with the first set")
	check(Save.treasure_pool(Look.treasure_words()) == ["princess"], "princess is the first treasure word")

func recordings() -> void:
	var take := AudioStreamWAV.new()
	take.format = AudioStreamWAV.FORMAT_16_BITS
	take.mix_rate = 44100
	var bytes := PackedByteArray()
	bytes.resize(44100 * 2 * 2)
	for i in range(44100 / 2, 44100):
		bytes.encode_s16(i * 2, int(5000 * sin(i * 0.05)))
	take.data = bytes
	var tidy := Voice.tidy(take)
	check(tidy.get_length() > 0.5 and tidy.get_length() < 0.8, "quiet is trimmed from a recording (%.2fs of 2s left)" % tidy.get_length())
	# The button's own click at each end, a little hiss, and one word with a pause inside it.
	var clicky := AudioStreamWAV.new()
	clicky.format = AudioStreamWAV.FORMAT_16_BITS
	clicky.mix_rate = 44100
	for i in range(0, 88200):
		var level := 60.0
		if i < 900 or (i > 84000 and i < 84900):
			level = 3000.0
		elif (i > 30000 and i < 40000) or (i > 46000 and i < 48000):
			level = 6000.0
		bytes.encode_s16(i * 2, int(level * sin(i * 0.05)))
	clicky.data = bytes
	var clean := Voice.tidy(clicky).get_length()
	check(clean > 0.42 and clean < 0.6, "button clicks go and a pause inside a word stays (%.2fs left)" % clean)
	var silent := AudioStreamWAV.new()
	silent.format = AudioStreamWAV.FORMAT_16_BITS
	silent.data = PackedByteArray([0, 0, 0, 0])
	check(Voice.tidy(silent) == null, "a silent recording is refused")
	DirAccess.make_dir_recursive_absolute(Voice.folder)
	tidy.save_to_wav(Voice.recording_path("sound_s"))
	check(Voice.has_recording("sound_s") and Voice.stream_for("sound_s").get_length() < 0.8, "a recording replaces the computer voice")
	DirAccess.remove_absolute(Voice.recording_path("sound_s"))
	DirAccess.remove_absolute(Voice.folder)

func quest(index: int) -> void:
	main.play(index)
	await get_tree().process_frame
	var world = main.screen
	var title: String = Content.STAGES[index]["id"]
	await shot(title)
	# A wrong key must not move her on, and a second one brings help.
	var bad := "z" if world.wanted() != "z" else "x"
	await press(bad)
	check(world.step == 0, title + ": a wrong key does not move on")
	await press(bad)
	check(world.helped, title + ": help appears after two wrong keys")
	await shot(title + "_help")
	while world.step < world.STEPS:
		var before: int = world.step
		if index == 2 and world.step in [2, world.STEPS - 1]:
			check(world.is_treasure(), "see: step %d is a treasure word (%s)" % [world.step + 1, world.target])
			await shot("treasure_%d" % world.step)
		if index >= 2:
			for letter in world.target:
				await press(letter)
		else:
			await press(world.target)
		if world.step == before:
			check(false, title + ": the right answer moves on")
			return
		if (index == 0 and world.target == "a") or world.step == 2:
			await shot("%s_right_%d" % [title, world.step])
		if not await wait_until(func(): return not world.busy or int(Save.data["rounds"][index]) > 0):
			check(false, title + ": the next question arrives")
			return
	check(await wait_until(func(): return int(Save.data["rounds"][index]) == 1), title + ": the quest can be finished")
	await shot(title + "_done")
	if index < 3:
		await press(" ")
		check(main.screen.stage_index == index + 1, title + ": space carries on to the next quest")
