extends Node
## Plays the real game through its real keyboard and buttons, using a throwaway save file.
## Add `-- --shots=/some/folder` (with a display) to save a picture of every screen.

var failures := 0
var shots := ""
var part := "" # `--part=games` or `--part=quests` runs half of the tests, so both halves can run side by side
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

func forget_saves() -> void:
	for place in [Save.folder + "/removed", Save.folder]:
		if DirAccess.dir_exists_absolute(place):
			for file in DirAccess.get_files_at(place):
				DirAccess.remove_absolute(place + "/" + file)
			DirAccess.remove_absolute(place)
	DirAccess.remove_absolute(Save.last_file)
	for ending in ["", ".bak", ".new"]:
		DirAccess.remove_absolute(Save.path + ending)

func damaged_save() -> void:
	Save.data["stars"] = 7
	Save.store()
	Save.data["stars"] = 8
	Save.store()
	var file := FileAccess.open(Save.path, FileAccess.WRITE)
	file.store_string("{\"stars\": 8, \"let")
	file.close()
	Save.reload()
	check(int(Save.data["stars"]) == 7, "a half-written save falls back to the one before")
	Save.store()
	Save.reload()
	check(int(Save.data["stars"]) == 7, "saving works again after a damaged file")
	forget_saves()
	Save.reload()
	check(int(Save.data["stars"]) == 0, "no save at all starts fresh")
	var old := Save.defaults()
	old["rounds"] = [2, 2, 1, 1, 0]
	for key in ["capitals", "first", "missing", "read", "talk", "gaps", "visiting"]:
		old.erase(key)
	Save.data = old
	Save.store()
	Save.reload()
	check(Content.ORDER.all(func(stage): return Save.unlocked(stage)) and Save.data["read"] == {}, "a save from before the new quests keeps every quest open")
	forget_saves()
	Save.reload()

func _ready() -> void:
	OS.low_processor_usage_mode = false # so the tests run as fast as they can
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
		if arg.begins_with("--part="):
			part = arg.trim_prefix("--part=")
	Save.first = "user://test_progress.json"
	Save.folder = "user://test_players"
	Save.last_file = "user://test_last_player.txt"
	Save.path = Save.first
	Voice.folder = "user://test_recordings"
	Voice.made_folder = "user://test_generated"
	forget_saves()
	Save.reload()
	content()
	damaged_save()
	recordings()
	await get_tree().process_frame
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child(main)
	await shot("home")
	check(Save.unlocked(0) and not Save.unlocked(1), "only the first stage starts open")
	Engine.time_scale = 4.0 if shots else 8.0
	AudioServer.playback_speed_scale = Engine.time_scale # speech has to keep up, as the game waits for it
	if part == "games":
		await games()
		print("\n%d failed" % failures)
		forget_saves()
		get_tree().quit(failures)
		return
	for index in Content.STAGES.size():
		await quest(index)
	check(int(Save.data["stars"]) == Content.STAGES.size(), "every quest earns a star")
	check(Save.friends_met("princess").size() == mini(Content.STAGES.size(), Look.friends().size()), "each quest brings a new friend home")
	check(Save.entry("words_see", "princess")["right"] == 1, "she has typed princess, once")
	check(int(Save.data["gems"]) == Content.STAGES.size(), "every quest earns one crystal")
	await walking()
	await layouts()
	await patches()
	await ring()
	await her_name()
	story_pictures()
	await decorating()
	await time_limit()
	await endings()
	await pairs()
	no_repeats()
	await missing_letters()
	await sound_talk()
	await book()
	await friends_again()
	numbers()
	await sounds()
	await heard_to_the_end()
	await updates()
	await progress()
	main.home()
	await shot("choose")
	await press("2")
	check(main.screen.name == "World" and main.world_index == 1, "the 2 key opens the numbers")
	await shot("numbers")
	await press("1")
	check(main.screen.stage_index == Content.COUNT, "and 1 starts with counting")
	main._unhandled_key_input(escape())
	check(main.screen.name == "World", "Escape goes back to the numbers")
	main._unhandled_key_input(escape())
	check(main.screen.name == "Home", "and then to the castle")
	await press("1")
	await shot("letters")
	await press("2")
	check(main.screen.name.begins_with("Quest") and main.screen.stage_index == Content.ORDER[1], "the 2 key opens the second quest")
	check(Save.unlocked(3), "finishing a stage opens the next")
	var saved: Dictionary = Save.data.duplicate(true)
	Save.reload()
	saved = JSON.parse_string(JSON.stringify(saved)) # whole numbers come back from the file as 3.0
	var changed := saved.keys().filter(func(key): return key != "played" and JSON.stringify(saved[key]) != JSON.stringify(JSON.parse_string(JSON.stringify(Save.data[key]))))
	check(changed.is_empty(), "progress survives a restart %s" % [changed])
	for theme in Look.available():
		Look.use(theme)
		main.home()
		await get_tree().process_frame
		await shot("theme_" + theme)
	var button: Button = main.screen.get_node("GrownUpsButton")
	button.button_down.emit()
	check(await wait_until(func(): return button.text == "Opening in 1..."), "holding the grown-ups button counts down")
	button.button_up.emit()
	check(button.text == "Grown-ups: hold" and button.get_node("Fill").size.x == 0, "letting go starts again")
	button.button_down.emit()
	check(await wait_until(func(): return main.screen.name == "GrownUps"), "the grown-ups screen opens")
	check(main.screen.keys[0] == "sound_a" and main.screen.keys[1] == "sound_b" and main.screen.chips.has("name_z") and main.screen.chips.has("sound_nk") and main.screen.chips.has("num_90"), "letters are in alphabetical order, with their names")
	check(main.screen.index == 0, "recording starts at the first sound without one")
	await shot("grownups")
	main.home()
	if part == "":
		await games() # last, as it ends by clearing the save
	forget_saves()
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
	for key in Content.voice_keys(Look.theme_words()):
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
		for item in Look.decorations():
			if not Look.has_picture("deco_" + item["word"]) or Voice.stream_for("word_" + item["word"]) == null:
				missing.append(theme + "/deco_" + item["word"])
		for friend in Look.friends():
			if not Look.has_picture("friend_" + friend):
				missing.append(theme + "/friend_" + friend)
			if Look.leap(friend) == null:
				missing.append(theme + "/friend_" + friend + "_jump")
	Look.use("princess")
	check(missing.is_empty(), "every word, sound and theme picture exists %s" % [missing])
	var World := preload("res://scripts/letters_world.gd")
	check(World.gap_in("cat", "first") == 0 and World.gap_in("cat", "last") == 2 and World.gap_in("cat", "middle") == 1, "the gap can be first, last or middle")
	check(World.gap_in("duck", "last") == -1 and World.gap_in("shell", "first") == -1, "letters that share a sound are never left out")
	check(World.gap_in("ant", "middle") == -1 and World.gap_in("frog", "middle") == -1 and World.gap_in("ship", "middle") == 2, "a middle gap is always the vowel of a three-sound word")
	var gappy: Array = []
	for group in Content.gap_sets():
		check(group.size() > 0, "no set is without a letter to leave out")
		gappy.append_array(group)
	check(gappy.all(func(word): return World.gap_in(word, "first") >= 0 and World.gap_in(word, "last") >= 0), "either end of those words can be left out")
	for vowel in Content.FAR_VOWELS:
		check(vowel not in Content.FAR_VOWELS[vowel] and Content.FAR_VOWELS[vowel].size() == 2, "a middle %s has two other vowels beside it" % vowel)
	for group in Content.TALK_SETS:
		check(group.all(func(word): return word in Content.all_words() and Content.parts_of(word).size() == 3), "sound talk words have a picture and three sounds")
	check(Content.ORDER.size() + Content.ALL_NUMBERS.size() == Content.STAGES.size() and Content.STAGES.size() == Save.defaults()["rounds"].size(), "every quest has a place on the home screen and in the save")
	check(Content.sounds_in("egg") == ["sound_e", "sound_g"], "a doubled letter is one sound")
	check(Content.sounds_in("shell") == ["sound_sh", "sound_e", "sound_l"] and Content.sounds_in("duck")[-1] == "sound_k", "two letters can make one sound")
	for order in Content.ORDERS.values():
		var sorted: Array = order["letters"].duplicate()
		sorted.sort()
		check(sorted.size() == 26 and "".join(sorted) == "abcdefghijklmnopqrstuvwxyz", "letter order %s has every letter once" % order["title"])
	check(Content.voice_keys(Look.theme_words()).all(func(key): return ResourceLoader.exists("res://assets/audio/%s.wav" % key)), "everything that can be recorded has a computer voice until then")
	for lines in Content.STORIES.values():
		check(lines.size() == 6 and lines.all(func(text): return text.split(" ")[-1] in Content.all_words()), "a story has six lines that end in a word she can type")
	check(Save.sound_pool().size() == 26, "two-letter sounds wait until the letters are met")
	for letter in Content.LETTERS:
		Save.record("letters", letter, true)
	check(Save.sound_pool()[-1] == "sh" and Save.sound_pool().size() == 27, "then they arrive one at a time")
	Save.data["letters"] = {}
	Save.data["order"] = "masdt"
	check(Save.key_pool() == ["m", "a", "s", "d", "t", "i"], "keys follow the chosen letter order")
	Save.data["order"] = "satpin"
	check(Content.LETTERS.size() == 26, "all 26 letters are taught")
	Save.record("letters", "b", false)
	Save.record("letters", "c", true)
	check(Save.weight("letters", "b") > Save.weight("letters", "c"), "letters she misses come back more often")
	check(Save.key_pool().size() == 6, "keys start with a small group")
	check(Save.word_pool("words_see").size() == 7, "words start with the first set")
	check(Save.one_new_at_a_time("words_see", Look.treasure_words()) == ["princess"], "princess is the first treasure word")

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
	# A microphone that has not settled swings everything to one side.
	var swung := PackedByteArray()
	for i in 44100:
		swung.append_array([0, 0])
		swung.encode_s16(i * 2, int(9000.0 * exp(-i / 20000.0) + (4000.0 * sin(i * 0.05) if i > 15000 and i < 30000 else 0.0)))
	var level := Voice.without_rumble(swung, 1, 44100)
	var most := 0
	for i in range(4000, 14000):
		most = maxi(most, absi(level.decode_s16(i * 2)))
	check(most < 200, "the swing of a settling microphone is taken out (%d left)" % most)
	var silent := AudioStreamWAV.new()
	silent.format = AudioStreamWAV.FORMAT_16_BITS
	silent.data = PackedByteArray([0, 0, 0, 0])
	check(Voice.tidy(silent) == null, "a silent recording is refused")
	DirAccess.make_dir_recursive_absolute(Voice.folder)
	tidy.save_to_wav(Voice.recording_path("sound_s"))
	check(Voice.has_recording("sound_s") and Voice.stream_for("sound_s").get_length() < 0.8, "a recording replaces the computer voice")
	DirAccess.make_dir_recursive_absolute(Voice.made_folder)
	var stand_in: String = Voice.made_folder + "/sound_s.wav"
	DirAccess.copy_absolute(Voice.recording_path("sound_s"), stand_in)
	var recorded: float = Voice.stream_for("sound_s").get_length()
	DirAccess.remove_absolute(Voice.recording_path("sound_s"))
	check(not Voice.has_recording("sound_s") and is_equal_approx(Voice.stream_for("sound_s").get_length(), recorded), "a stand-in plays until there is a recording, but doesn't count as one")
	DirAccess.remove_absolute(stand_in)
	DirAccess.remove_absolute(Voice.made_folder)
	DirAccess.remove_absolute(Voice.folder)

func time_limit() -> void:
	check(Save.today()["seconds"] > 0.0 and not Save.time_is_up(), "play time is counted")
	Save.data["limit_minutes"] = 10
	Save.today()["seconds"] = 1.0 # these tests run eight times too fast, so they may already have used it all
	main.play(0)
	await get_tree().process_frame
	Save.today()["seconds"] = 601.0
	await press("z")
	check(main.screen.name == "Quest", "running out of time does not interrupt a quest")
	main.home()
	check(main.screen.name == "Rest", "after that it is time to rest")
	await shot("rest")
	main.play(1)
	check(main.screen.name == "Rest", "and no new quest can start")
	main.grown_ups()
	main.screen.more_time()
	await shot("grownups_time")
	main.home()
	check(main.screen.name == "Home", "a grown-up can give ten more minutes")
	Save.today()["seconds"] = 1190.0
	check(not Save.time_is_up(), "ten more minutes really is ten")
	Save.today()["seconds"] = 1270.0
	check(Save.time_is_up(), "and then it ends again")
	Save.data["played"]["day"] = "2000-01-01"
	check(not Save.time_is_up(), "a new day starts fresh")
	Save.today()["seconds"] = 99999.0
	Save.data["limit_minutes"] = 0
	check(not Save.time_is_up(), "no limit means no limit")
	await get_tree().process_frame
	check(not main.timer.visible, "and no clock to show")
	Save.data["limit_minutes"] = 10
	main.grown_ups()
	main.screen.change_session(5)
	main.screen.change_session(-5)
	check(main.screen.session_button.text == "Give 15 minutes now", "a grown-up can choose how long to give")
	main.screen.toggle_session()
	await get_tree().process_frame
	await get_tree().process_frame
	check(Save.time_left() == 900.0 and not main.timer.visible, "a session waits until the grown-up is done")
	main.home()
	check(main.screen.name == "Home", "and lets her play even when today's time was used up")
	await get_tree().create_timer(0.5).timeout
	check(main.timer.visible and Save.time_left() < 900.0 and main.timer.full == 900.0, "then it counts down, on every screen")
	Save.data["session"]["left"] = 450.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(absf(main.timer.part_left() - 0.5) < 0.01 and main.timer.digits.text in ["7:30", "7:29"], "half the time is half a circle")
	Save.reload()
	check(Save.in_session(), "closing the game does not start the time again")
	Save.data["session"]["left"] = 60.0
	Save.more_time(10)
	check(Save.time_left() == 660.0, "ten more minutes go on the session")
	main.play(0)
	Save.data["session"]["left"] = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.screen.name == "Quest" and main.timer.digits.text == "0:00", "a session never cuts a quest short")
	main.home()
	check(main.screen.name == "Rest", "and then it is time to stop")
	Save.start_session(5)
	main.home()
	Save.data["session"]["left"] = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.screen.name == "Rest", "at the castle it stops by itself")
	Save.end_session()
	check(Save.time_is_up(), "ending a session goes back to the daily time")
	Save.start_session(5)
	Save.data["session"]["day"] = "2000-01-01"
	check(not Save.in_session(), "a session is only for today")
	Save.end_session()
	Save.data["limit_minutes"] = 0

func pairs() -> void:
	for letter in Content.LETTERS:
		Save.record("letters", letter, true)
	main.play(0)
	await get_tree().process_frame
	var world = main.screen
	# Ask for "sh" straight away rather than waiting for it to come up.
	var kept: Dictionary = Save.data["letters"]
	for i in 200:
		world.ask()
		if world.target == "sh":
			break
	check(world.target == "sh" and world.cards.size() == 4, "sh is asked with other two-letter sounds")
	await shot("pair")
	await press("s")
	check(world.step == 0 and world.mistakes == 0, "the first letter of sh is not a mistake")
	await press("h")
	check(world.step == 1, "typing s then h answers sh")
	Save.data["letters"] = kept

func no_repeats() -> void:
	var twice := []
	for stage in [Content.KNOW, Content.KEYS, Content.CAPITAL, Content.HEAR, Content.READ, Content.FIRST]:
		for game in 25:
			main.play(stage)
			var world = main.screen
			var seen := []
			for i in world.STEPS:
				world.step = i
				if i:
					world.ask()
				var question: String = world.word if world.word else world.target
				if question in seen:
					twice.append("%d:%s" % [stage, question])
				seen.append(question)
	check(twice.is_empty(), "nothing is asked twice in one quest %s" % [twice])
	# With only the first few words open, and then with every word.
	for kind in ["first", "missing"]:
		var kept: Dictionary = Save.data[kind]
		for words in [[], Content.all_words()]:
			Save.data[kind] = {}
			for text in words:
				Save.data[kind][text] = {"right": 1, "wrong": 0, "streak": 1}
			var same := []
			for game in 40:
				main.play(Content.FIRST if kind == "first" else Content.MISSING)
				var answers := []
				for i in main.screen.STEPS:
					main.screen.step = i
					if i:
						main.screen.ask()
					if main.screen.target in answers:
						same.append(main.screen.word)
					answers.append(main.screen.target)
			check(same.is_empty(), "%s: every answer in a quest is a different letter %s" % [kind, same])
		Save.data[kind] = kept
	main.home()

## First and last letters to begin with. A middle one only comes for a word whose ends she already knows.
func missing_letters() -> void:
	var kept: Dictionary = Save.data.duplicate(true)
	Save.data["missing"] = {}
	Save.data["gaps"] = {}
	var middles := func():
		var out := []
		for game in 30:
			main.play(Content.MISSING)
			out.append(main.screen.plan.filter(func(item): return item.ends_with(":middle")))
		return out
	check(middles.call().all(func(found): return found.is_empty()), "missing: no middle letters to start with")
	for word in ["pin", "map", "dog"]:
		for end in [":first", ":last"]:
			Save.record("gaps", word + end, true)
	var some: Array = middles.call()
	check(some.all(func(found): return found.size() == 2) and some.all(func(found): return found.all(func(item): return item.get_slice(":", 0) in ["pin", "map", "dog"])), "missing: then two middles, from words she knows both ends of")
	Save.record("gaps", "pin:middle", false)
	check(middles.call().all(func(found): return found.size() == 1), "missing: only one while a middle is still tricky")
	var fair := true
	for game in 30:
		main.play(Content.MISSING)
		for i in 6:
			main.screen.step = i
			if i:
				main.screen.ask()
			for other in main.screen.cards:
				fair = fair and (other == main.screen.target or other in Content.FAR_VOWELS.get(main.screen.target, []) or not Content.near(other, main.screen.target))
			fair = fair and main.screen.cards.size() == 3
	check(fair, "missing: the other letters never sound or look like the answer")
	main.play(Content.MISSING)
	main.screen.plan = ["pig:middle", "pig:last", "ant:last", "map:first", "dog:last", "tap:first"]
	main.screen.ask()
	await shot("middle")
	check(main.screen.target == "i" and "e" not in main.screen.cards, "missing: p_g asks for i, and never offers e")
	await press("z")
	check(main.screen.lit.slice(-3) == main.screen.card.sounds() and Voice.queue.back() == "word_pig", "missing: help sounds the word out, one box at a time")
	await get_tree().create_timer(2.0).timeout
	await shot("middle_help")
	await press("i")
	await shot("middle_right")
	check(main.screen.lit.size() == 3 and main.screen.card.slots[1].text == "i", "missing: the finished word is put together again")
	var letters: Array = main.screen.lit
	main.screen.finish()
	check(main.screen.lit.is_empty(), "missing: nothing is left to light up once the quest is over")
	await get_tree().process_frame
	await get_tree().process_frame
	Ui.light(letters, 0)
	check(not is_instance_valid(letters[0][0]), "and letters that have gone are left alone")

	main.home()
	Save.data = kept

func sound_talk() -> void:
	var kept: Dictionary = Save.data["talk"].duplicate(true)
	Save.data["talk"] = {}
	var easy := true
	for game in 30:
		main.play(Content.TALK)
		var target: String = main.screen.target
		easy = easy and target in Content.TALK_SETS[0] and main.screen.cards.keys().all(func(other): return other == target or (other[0] != target[0] and Content.parts_of(other)[1] != Content.parts_of(target)[1]))
	check(easy, "sound talk starts with stretchy sounds and three very different words")
	var world = main.screen
	check(Voice.gap > 0.0 and world.prompt() == Content.sounds_in(world.target), "the sounds come one at a time")
	var wrong: Array = world.cards.keys().filter(func(other): return other != world.target)
	world.answer(wrong[0])
	check(Voice.gap == 0.0 and "word_" + world.target not in Voice.queue, "after a mistake they run closer together")
	world.answer(wrong[1])
	check(Voice.queue.back() == "word_" + world.target and world.helped, "and then the word is said")
	Save.data["talk"] = kept
	main.home()

func book() -> void:
	main.my_book()
	await get_tree().process_frame
	var page = main.screen
	await shot("book_sounds")
	page.get_node("s").pressed.emit()
	check(page.lit.size() == 1, "touching a sound says it")
	page.turn(1)
	await shot("book_words")
	var words: Array = page.pages[page.page].filter(Save.in_book)
	check(words.size() > 0 and page.pages[page.page].all(func(word): return page.has_node(word) == Save.in_book(word)), "the book has only the words she has read")
	page.get_node(words[0]).pressed.emit()
	check(page.lit.size() == Content.sounds_in(words[0]).size() and Voice.queue.back() == Content.word_key(words[0]), "touching a word sounds it out and then says it")
	await get_tree().create_timer(1.0).timeout
	await shot("book_lit")
	var kept: Dictionary = Save.data.duplicate(true)
	for word in Content.all_words() + Look.treasure_words() + Content.TRICKY:
		Save.record("words_see", word, true)
	main.my_book()
	check(main.screen.pages.size() == Content.WORD_SETS.size() + 3, "a full book has a page for every set")
	for i in main.screen.pages.size() - 1:
		main.screen.turn(1)
		check(main.screen.get_children().filter(func(node): return node is Button).all(func(node): return Rect2(0, 0, 1280, 720).encloses(node.get_rect())), "every word fits on page %d" % i)
		await shot("book_full_%d" % i)
	main._unhandled_key_input(escape())
	check(main.screen.name == "Home", "Escape closes the book")
	Save.data = {}
	Save.data = kept

func friends_again() -> void:
	var kept: Dictionary = Save.data.duplicate(true)
	Save.data["friends"] = {"princess": Look.friends().duplicate()}
	main.open_world(0)
	check(main.screen.has_node("Visiting"), "with every friend met, she can choose who to visit")
	await shot("world_visit")
	main.visit()
	await get_tree().process_frame
	await shot("visit")
	main.screen.get_node("owl").pressed.emit()
	check(main.screen.name == "World" and Save.visiting("princess") == "owl", "choosing the owl goes back to the quests")
	await shot("world_owl")
	main.play(0)
	check(main.screen.friend == "owl" and not main.screen.new_friend, "and the owl is waiting")
	Save.visit("princess", "")
	var seen := {}
	for i in 60:
		main.play(0)
		seen[main.screen.friend] = true
	check(seen.size() > 3, "or a surprise friend comes")
	Save.data["friends"] = {"princess": ["fox"]}
	main.open_world(0)
	check(not main.screen.has_node("Visiting"), "until then new friends come by themselves")
	main.home()
	Save.data = kept

func sounds() -> void:
	Save.data["music"] = true
	main.since_input = 0.0
	main.home()
	check(await wait_until(func(): return Voice.playing_tune == "home" and Voice.music.playing), "music plays on the home screen")
	main.since_input = main.CALM_AFTER + 1
	await get_tree().process_frame
	check(Engine.max_fps == main.CALM_FPS, "the home screen slows down when nobody is playing")
	main.play(0)
	await get_tree().process_frame
	check(Engine.max_fps == 0, "and quests never do")
	check(await wait_until(func(): return not Voice.music.playing), "and stops for a quest")
	Voice.stop()
	Voice.effect("chime")
	Voice.say(["sound_s"])
	check(not Voice.speaker.playing and Voice.talking(), "the voice waits for a sound effect")
	check(await wait_until(func(): return Voice.speaker.playing), "and then speaks")
	Voice.stop()
	Voice.effect_until = 0
	Save.data["effects"] = false
	Voice.effect("chime")
	Voice.say(["sound_s"])
	check(Voice.speaker.playing, "with effects off there is nothing to wait for")
	Voice.stop()
	Save.data["music"] = false
	main.home()
	for i in 30:
		await get_tree().process_frame
	check(not Voice.music.playing, "music can be turned off")
	main.grown_ups()
	check(main.screen.pages["Time"].visible and not main.screen.pages["Voice"].visible, "the grown-ups page opens on the time")
	main.screen.open_tab("Settings")
	check(main.screen.pages["Settings"].visible and not main.screen.pages["Time"].visible, "and shows one part at a time")
	await shot("grownups_settings")
	main.screen.open_tab("Voice")
	await get_tree().process_frame
	main.screen.toggle("music")
	main.screen.toggle("effects")
	var before: int = main.screen.index
	for key in [KEY_RIGHT, KEY_RIGHT, KEY_LEFT]:
		var event := InputEventKey.new()
		event.pressed = true
		event.keycode = key
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame
	check(main.screen.index == before + 1, "the arrow keys move between recordings")
	main.screen.chips["sound_r"].pressed.emit()
	check(main.screen.keys[main.screen.index] == "sound_r", "any letter can be picked to record again")
	await press("u")
	check(main.screen.keys[main.screen.index] == "sound_u", "a letter key jumps to its sound")
	await press("u")
	check(main.screen.keys[main.screen.index] == "name_u", "and then to its name")
	check(Save.data["music"] and Save.data["effects"], "the grown-ups switches turn both back on")
	main.home()

## The next question never talks over "n for nanny", however long the recording is.
func heard_to_the_end() -> void:
	for spoken in [0.3, 4.0]:
		var take := AudioStreamWAV.new()
		take.format = AudioStreamWAV.FORMAT_16_BITS
		take.mix_rate = 22050
		var bytes := PackedByteArray()
		bytes.resize(int(22050 * spoken) * 2)
		take.data = bytes
		DirAccess.make_dir_recursive_absolute(Voice.folder)
		main.play(Content.KNOW)
		await get_tree().process_frame
		var world = main.screen
		var words: Array = Content.letter_words(world.target)
		take.save_to_wav(Voice.recording_path(words[-1]))
		Voice.stop()
		var ended := [0]
		var note := func(): ended[0] += 1
		Voice.speaker.finished.connect(note)
		for letter in world.target:
			await press(letter)
		check(world.busy, "the right answer is celebrated")
		await wait_until(func(): return not world.busy)
		check(ended[0] == words.size(), "a %.1f second word is heard to the end before the next question" % spoken)
		Voice.speaker.finished.disconnect(note)
		DirAccess.remove_absolute(Voice.recording_path(words[-1]))
	main.home()

func updates() -> void:
	check(Updates.newer("v0.2", "0.1") and Updates.newer("0.10", "0.9.2") and Updates.newer("0.1.1", "0.1"), "a newer version is recognised")
	check(not Updates.newer("0.1", "0.1.0") and not Updates.newer("0.1", "0.2") and not Updates.newer("", "0.1"), "and the same or an older one is not")
	var from := "https://github.com/Satal/questling/releases/download/"
	var release := {"tag_name": "v9.0", "assets": []}
	for system in Updates.FILES:
		release["assets"].append({"name": Updates.FILES[system], "browser_download_url": from + "v9.0/" + Updates.FILES[system], "digest": "sha256:" + "a".repeat(64), "size": 5})
	for system in Updates.FILES:
		var one: Dictionary = Updates.read_release(release, system, "0.1", from)
		check(one["version"] == "9.0" and one["address"].ends_with(Updates.FILES[system]) and one["sum"].length() == 64, "an update is found for " + system)
	check(Updates.read_release(release, "Linux", "9.0", from) == {} and Updates.read_release(null, "Linux", "0.1", from) == {} and Updates.read_release({}, "Linux", "0.1", from) == {}, "nothing newer, or nonsense, is no update")
	release["assets"][2]["browser_download_url"] = "https://example.com/" + Updates.FILES["Linux"]
	release["assets"][0].erase("digest")
	check(Updates.read_release(release, "Linux", "0.1", from) == {} and Updates.read_release(release, "Windows", "0.1", from) == {}, "a file from elsewhere, or one that can't be checked, is refused")
	check(not Updates.can_install() and Updates.state == Updates.IDLE, "running from Godot never looks for updates")
	main.grown_ups()
	main.screen.open_tab("Settings")
	Updates.found = {"version": "9.0", "size": 100}
	for state in [Updates.LOOKING, Updates.NEWEST, Updates.FOUND, Updates.FETCHING, Updates.INSTALLING, Updates.IDLE]:
		Updates.become(state)
	check(main.screen.version_label.text.begins_with("Questling " + Updates.version()), "the grown-ups page shows the version")
	await shot("grownups_updates")
	main.home()
	check(not main.screen.get_node("GrownUpsButton/Update").visible, "no dot when there is nothing new")
	Updates.state = Updates.FOUND
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.screen.get_node("GrownUpsButton/Update").visible, "a dot when there is")
	await shot("home_update")
	Updates.state = Updates.IDLE
	Updates.found = {}

func progress() -> void:
	Save.data["letters"]["b"] = {"right": 1, "wrong": 2, "streak": 0}
	Save.mix_up("b", "d")
	var page = load("res://scripts/progress.gd")
	check("d for b (1)" in page.mixups(), "mix-ups are remembered")
	check(page.sheet_letters()[0] == "b", "the practice sheet starts with the hardest letter")
	var folder := "user://test_practice"
	page.write_sheet(folder)
	var html := FileAccess.get_file_as_string(folder + "/practice-sheet.html")
	check("Andika" in html and html.count("class=row") == 8, "the practice sheet has eight rows")
	if shots:
		DirAccess.make_dir_recursive_absolute(shots + "/sheet")
	for file in DirAccess.get_files_at(folder):
		if shots:
			DirAccess.copy_absolute(folder + "/" + file, shots + "/sheet/" + file)
		DirAccess.remove_absolute(folder + "/" + file)
	DirAccess.remove_absolute(folder)
	var kept: Dictionary = Save.data["finding"]
	check(Save.finding_time() >= 0.0, "finding keys in a quest is timed")
	Save.data["finding"] = {}
	Save.found_key("a", 4.0)
	Save.found_key("a", 2.0)
	Save.found_key("t", 90.0)
	check(is_equal_approx(Save.finding_time("a"), 3.0) and Save.finding_time("t") < 0, "times are averaged, and walking away is not counted")
	Save.data["finding"]["2026-01-05"] = {"a": [18.0, 2], "s": [7.5, 1]}
	Save.data["finding"]["2026-01-06"] = {"a": [6.0, 1], "p": [6.4, 1]}
	Save.store()
	Save.reload()
	main.show_progress()
	await get_tree().process_frame
	check(main.screen.name == "Progress", "the progress page opens")
	check(main.screen.has_node("Day2") and main.screen.get_node("Day0").size.y > main.screen.get_node("Day2").size.y, "a quicker day has a shorter bar")
	await shot("progress")
	Save.data["finding"] = kept

func walking() -> void:
	main.play(0)
	await get_tree().process_frame
	var world = main.screen
	var frames := Look.walk_frames()
	var seen := {}
	for i in 60:
		world.walk(1.0 + i / 60.0, frames)
		seen[world.hero.texture] = true
	check(seen.size() == frames.size(), "every walking picture is used in one step along the path (%d)" % frames.size())
	check(frames.all(func(f): return f.get_size() == frames[0].get_size()), "the walking pictures are all the same size")
	world.walk(2.0, frames)
	check(is_equal_approx(world.hero.position.x, 340.0), "she stops beside the crystal")
	var eyes = world.hero.get_children()[0]
	world.hero.texture = Look.picture("hero_idle")
	eyes.blink()
	check(world.hero.texture == Look.picture("hero_blink"), "she blinks")
	eyes.blink()
	check(world.hero.texture == Look.picture("hero_idle"), "and opens her eyes again")
	world.hero.texture = Look.picture("hero_cheer")
	eyes.blink()
	check(world.hero.texture == Look.picture("hero_cheer"), "she does not blink while cheering")

func layouts() -> void:
	var script = load("res://scripts/keyboard_view.gd")
	var silent := func(_place): return ""
	check(script.chart("English (UK)", silent) == script.UK and script.chart("English (US)", silent) == script.US, "UK and US keyboards are recognised")
	check(script.chart("Something else", silent) == script.US, "an unreadable layout still has every letter")
	var french := func(place): return {KEY_Q: "a", KEY_A: "q", KEY_W: "z", KEY_Z: "w", KEY_SEMICOLON: "m", KEY_M: ","}.get(place, char(place).to_lower() if place < 128 else "")
	var azerty: Array = script.chart("French", french)
	check(azerty[1][0] == "a" and azerty[2][9] == "m", "other layouts put the letters where that keyboard has them")
	for rows in [script.UK, script.US, azerty]:
		var board = script.new(rows)
		var caps: Array = board.keys.values() + board.others
		var tidy := true
		for i in caps.size():
			tidy = tidy and Rect2(Vector2.ZERO, board.size).encloses(caps[i].get_rect())
			for j in i:
				tidy = tidy and not caps[i].get_rect().intersects(caps[j].get_rect())
		check(board.keys.size() == 26 and tidy, "a full keyboard with %d keys, none overlapping" % caps.size())
		if shots:
			add_child(board)
			await shot("board_%d" % caps.size())
		board.free()

func patches() -> void:
	var board = load("res://scripts/keyboard_view.gd").new()
	add_child(board)
	var fair := true
	for letter in Content.LETTERS:
		for i in 10:
			board.clear()
			board.narrow(letter)
			var wide: Array = board.lit.duplicate()
			board.narrow(letter)
			var small: Array = board.lit.duplicate()
			board.narrow(letter)
			fair = fair and letter in small and small.size() > 2 and small.size() < wide.size() and small.all(func(key): return key in wide) and board.lit == [letter]
	check(fair, "for every key the lit patch shrinks around it, then only the key is left")
	board.free()

func ring() -> void:
	var kept: Dictionary = Save.data.duplicate(true)
	main.play(2)
	await get_tree().process_frame
	var world = main.screen
	Save.data["words_see"] = {}
	for word in Look.treasure_words():
		Save.data["words_see"][word] = {"right": 9, "wrong": 0, "streak": 9}
	world.step = 2
	for i in 500:
		world.ask()
		if world.target == "ring":
			break
	check(world.target == "ring" and world.prompt() == ["sound_r", "sound_i", "sound_ng"], "ring is sounded out")
	check(Voice.last_played == "sound_r", "and starts with its first sound")
	await shot("ring_before")
	for letter in "rin":
		await press(letter)
	check(not world.card.picture.visible, "ring shows no picture before it is finished")
	check(Voice.last_played == "sound_ng", "the next sound is spoken after each letter")
	Voice.stop()
	world.waited = 5.1
	await get_tree().process_frame
	check(world.keyboard.level == 1 and "g" in world.keyboard.lit, "waiting lights a wide patch")
	await shot("ring_waiting")
	await press("g")
	check(world.card.picture.visible, "then the ring appears")
	await shot("ring_after")
	main.home()
	Save.data = kept

func story_pictures() -> void:
	for story in Content.STORIES:
		if "Wren" in " ".join(Content.STORIES[story]) or story == "sock":
			check(Look.story_picture(story) != null, "the story '%s' has a picture" % story)
	check(Look.story_picture("") == null and Look.story_picture("pig") == null, "other quests and stories do without one")

func her_name() -> void:
	var kept: Dictionary = Save.data["words_see"].duplicate(true)
	main.play(2)
	await get_tree().process_frame
	var world = main.screen
	world.step = 4
	world.last_tricky = "the"
	world.ask()
	check(world.target == "Wren" and world.prompt() == ["word_wren"], "Wren's name is spoken whole")
	for letter in "wren":
		await press(letter)
	check(world.step == 5 and world.word_mistakes == 0, "small letter keys type her name")
	Save.data["words_see"] = kept

func decorating() -> void:
	main.decorate()
	await get_tree().process_frame
	var page = main.screen
	await shot("decorate")
	page.choose(Look.decorations()[0])
	await press("z")
	check(int(Save.data["gems"]) == Content.STAGES.size(), "crystals are not spent until the word is typed")
	await press("f")
	await shot("decorate_typing")
	for letter in "lag":
		await press(letter)
	check(Save.placed("princess") == ["flag"] and int(Save.data["gems"]) == Content.STAGES.size() - 2, "typing the word buys it")
	page.choose(Look.decorations()[0])
	check(page.item.is_empty(), "nothing can be bought twice")
	Save.data["gems"] = 1
	page.choose(Look.decorations()[1])
	check(page.item.is_empty(), "she needs enough crystals")
	Save.data["gems"] = 30
	page.show_shelf()
	await shot("decorate_after")
	var before: Dictionary = Save.data.duplicate(true)
	Save.data["castle"] = {"princess": Look.decorations().map(func(item): return item["word"])}
	Save.data["friends"] = {"princess": Look.friends()}
	main.home()
	await get_tree().process_frame
	await shot("full_castle")
	var pal := Ui.picture(Look.picture("friend_fox"), Rect2(100, 300, 94, 112))
	main.add_child(pal)
	Ui.jump(pal, 1, Look.leap("fox"))
	check(await wait_until(func(): return pal.position.y < 290), "a friend leaves the ground when it jumps")
	Ui.jump(pal, 1, Look.leap("fox"))
	await wait_until(func(): return not pal.has_meta("jumping"))
	check(is_equal_approx(pal.position.y, 300) and pal.scale.is_equal_approx(Vector2.ONE) and pal.self_modulate.a == 1.0, "and lands where it started, even when tapped twice")
	pal.queue_free()
	var cloud: Control = main.sky.clouds[0]
	var was := cloud.position.x
	main.sky.drift(5.0)
	check(main.sky.visible and cloud.position.x > was, "clouds drift behind the castle")
	main.sky.drift(400.0)
	main.sky.drift(400.0)
	check(cloud.position.x < main.size.x, "and come round again")
	main.play(0)
	check(not main.sky.visible, "no moving clouds during a quest")
	main.home()
	await get_tree().process_frame
	Save.data = before

## The left or right arrow, for the side to choose.
func arrow(side: int) -> void:
	var event := InputEventKey.new()
	event.keycode = [KEY_LEFT, KEY_RIGHT][side]
	event.pressed = true
	main.screen._unhandled_key_input(event)
	await get_tree().process_frame

## What happens on the last page of a quest.
func endings() -> void:
	main.home()
	await press("3")
	check(main.screen.name == "World" and main.world_index == 2 and main.screen.has_node("Stage%d" % Content.ADD), "sums have a page of their own")
	main.play(Content.CHANGE)
	await get_tree().process_frame
	check(main.screen.prompt()[0] in ["say_more", "say_less"] and main.screen.prompt()[1].begins_with("num_"), "it asks what is one more than a number")
	main.play(Content.COMPARE)
	await get_tree().process_frame
	var world = main.screen
	var words: Array = world.find_children("*", "Label", true, false).filter(func(node): return node.text.is_valid_int())
	check(words.is_empty(), "more and fewer shows no figures to choose")
	var crystals := int(Save.data["gems"])
	world.step = world.STEPS - 2
	await arrow(1 - world.cards.keys().find(world.target))
	await arrow(world.cards.keys().find(world.target))
	await wait_until(func(): return not world.busy)
	await arrow(world.cards.keys().find(world.target))
	await wait_until(func(): return world.finished)
	await get_tree().process_frame
	check(int(Save.data["gems"]) == crystals + 1, "one crystal for a whole quest")
	check(Save.data["first_times"][Content.STAGES[Content.COMPARE]["title"]].back() == 1, "right first times are kept for the grown-ups")
	var touch := InputEventMouseButton.new()
	touch.pressed = true
	for who in ["Hero", "Met"]:
		var node = world.get_node(who)
		await wait_until(func(): return not node.has_meta("jumping"))
		var start: Vector2 = node.position
		for i in 4:
			node.gui_input.emit(touch)
			check(node.has_node("Sword") == (who == "Hero" and i == 0), who + ": Wren swings her wooden sword first (%d)" % i)
			check(node.has_meta("jumping"), who + " does something when touched (%d)" % i)
			node.gui_input.emit(touch)
			await wait_until(func(): return not node.has_meta("jumping"))
		check(node.position.is_equal_approx(start) and node.scale.is_equal_approx(Vector2.ONE) and is_zero_approx(node.rotation), who + " ends where it began")
	main.home()

func escape() -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	return event

func numbers() -> void:
	var World := load("res://scripts/numbers_world.gd")
	check(Content.number_keys(342) == ["num_300", "num_and", "num_40", "num_2"] and Content.number_keys(100) == ["num_100"] and Content.number_keys(13) == ["num_13"] and Content.number_keys(20) == ["num_20"], "any number can be spoken")
	var wrong := []
	for stage in Content.ALL_NUMBERS.filter(func(which): return which != Content.PATTERN):
		for group in Content.NUMBER_SETS[Content.STAGES[stage]["id"]]:
			for item in group:
				main.play(stage)
				var world = main.screen
				Save.data["unlock_all"] = true
				world.start_question()
				world.things.clear()
				world.worth.clear()
				world.item = item
				world.call("ask_" + world.kind)
				var right := sum_of(stage, item, world)
				var counted := 0
				for value in world.worth.slice(0, world.things.size()):
					counted += value
				if world.target != str(right) or not world.cards.has(world.target) or world.cards.size() != (2 if stage == Content.COMPARE else 4):
					wrong.append("%s %s: %s" % [world.kind, item, world.cards.keys()])
				# What she counts must come to the answer, or counting would teach her the wrong thing.
				if world.things and counted != right:
					wrong.append("%s %s counts to %d" % [world.kind, item, counted])
				for thing in world.things:
					if not Rect2(250, 0, 780, 320).encloses(Rect2(thing.position, thing.size)):
						wrong.append("%s %s spills out" % [world.kind, item])
						break
				for key in world.question + world.ending:
					if Voice.stream_for(key) == null:
						wrong.append(key)
	Save.data["unlock_all"] = false
	check(wrong.is_empty(), "every number question is right, and counts up to its answer %s" % [wrong.slice(0, 8)])
	var muddled := []
	for number in range(0, 1000):
		for stage in [Content.COUNT, Content.TENS, Content.HUNDREDS]:
			if (stage == Content.COUNT and number > 20) or (stage == Content.TENS and (number < 10 or number > 100)) or (stage == Content.HUNDREDS and number < 100):
				continue
			var options: Array = World.choices(number, stage)
			var begins := options.any(func(one): return options.any(func(two): return one != two and str(two).begins_with(str(one))))
			if options.size() != 4 or options.count(number) != 1 or begins:
				muddled.append([number, options])
	check(muddled.is_empty(), "there are always four different numbers to choose from %s" % [muddled.slice(0, 5)])
	main.home()

## The answer, worked out separately from the game.
func sum_of(stage: int, item: String, world) -> int:
	var parts := item.replace("v", " ").replace("/", " ").replace("+", " ").replace("-", " ").split(" ", false)
	var a := int(parts[0])
	var b := int(parts[1]) if parts.size() > 1 else 1
	match stage:
		Content.COMPARE: return mini(a, b) if "say_fewer" in world.question else maxi(a, b)
		Content.CHANGE: return a + 1 if "+" in item else a - 1
		Content.BONDS: return b - a
		Content.ADD: return a + b
		Content.TAKE: return a - b
	return a

## A wrong choice is named, so that a mistake teaches something too.
func games() -> void:
	await reasons()
	patterns()
	await path_game()
	await children()

func reasons() -> void:
	Save.data["unlock_all"] = true
	Save.data["limit_minutes"] = 0
	main.play(Content.KNOW)
	await get_tree().process_frame
	var world = main.screen
	world.step = 2
	world.target = "n"
	check(world.why("m") == ["say_thats", "sound_m", "say_looking"], "know: a wrong letter is named")
	world.target = "c"
	check(world.why("k") == [], "know: but not when it sounds just the same")
	world.ask()
	var wanted: String = world.target
	world.answer(wanted)
	check(world.task.has_node("Remember") and world.step == 3, "know: the right letter brings a picture to remember it by (%s)" % wanted)
	await shot("remember")
	for letter in Content.LETTER_WORDS:
		var word: String = Content.LETTER_WORDS[letter]
		var part: String = Content.parts_of(word)[-1 if letter in Content.SOUND_LAST else 0]
		if Look.word_picture(word) == null or Content.sound_key(part) != Content.sound_key(letter):
			check(false, "%s for %s has a picture and the right sound" % [letter, word])
	main.play(Content.FIRST)
	await get_tree().process_frame
	check("say_looking" not in main.screen.why("z" if main.screen.target != "z" else "b"), "first: the answer is not given away")
	main.play(Content.COUNT)
	await get_tree().process_frame
	check(main.screen.that_is("4") == ["say_thats", "num_4"], "count: a wrong number is named")
	Save.data["unlock_all"] = false
	main.home()

func patterns() -> void:
	var words := []
	for group in Content.NUMBER_SETS["pattern"]:
		for item in group:
			for word in item.split(" "):
				if Voice.stream_for("word_" + word) == null or (word not in Content.PATTERN_WORDS and Look.word_picture(word) == null):
					words.append(word)
			if "red" in item.split(" ") and "green" in item.split(" "):
				words.append(item)
	check(words.is_empty(), "every pattern can be drawn and said %s" % [words])

func pattern_quest() -> void:
	var world = main.screen
	await shot("pattern")
	var wrong := []
	while world.step < world.STEPS:
		var before: int = world.step
		var size: int = world.unit.size()
		if world.target != world.line[world.line.size() - size] or world.target not in world.cards or world.line.size() < size * 2:
			wrong.append(world.line)
		if "red" in world.cards and "green" in world.cards:
			wrong.append(world.cards.keys())
		if before == 0:
			for i in world.cards.size():
				if world.cards.keys()[i] != world.target:
					await press(str(i + 1))
			check(world.step == 0 and world.helped, "pattern: wrong choices don't move on, and help comes")
			await shot("pattern_help")
		await press(str(world.cards.keys().find(world.target) + 1))
		if world.step == before:
			check(false, "pattern: the right number key answers it")
			return
		if world.step == 5:
			await shot("pattern_right")
		if not await wait_until(func(): return not world.busy or int(Save.data["rounds"][Content.PATTERN]) > 0):
			check(false, "pattern: the next question arrives")
			return
	check(wrong.is_empty(), "pattern: the answer always carries the pattern on %s" % [wrong])
	check(await wait_until(func(): return int(Save.data["rounds"][Content.PATTERN]) == 1), "pattern: the quest can be finished")
	await shot("pattern_done")

## Brothers and sisters never share or lose progress.
func children() -> void:
	main.home()
	check(not main.screen.has_node("Player") and Save.player_files() == [Save.first], "children: with one child nothing asks who is playing")
	Save.data["gems"] = 41
	Save.data["order"] = "masdt"
	Save.data["limit_minutes"] = 20
	Save.today()["seconds"] = 1.0
	main.grown_ups()
	main.screen.open_tab("Children")
	main.screen.rename("Robin")
	main.screen.add_child_player()
	await get_tree().process_frame
	check(main.screen.name.begins_with("GrownUps") and Save.players().size() == 2 and Save.path != Save.first, "children: a new child is ready to be named")
	check(int(Save.data["gems"]) == 0 and Save.data["letters"] == {} and int(Save.data["limit_minutes"]) == 30 and Save.data["order"] == "masdt", "children: and starts from the beginning, with the same letter order")
	main.screen.rename("Ash")
	main.screen.next_theme()
	var theme: String = Look.id
	Save.earn(3)
	check(Save.players().map(func(one): return one["name"]) == ["Robin", "Ash"] and Save.players()[0]["picture"] != Save.players()[1]["picture"], "children: each has a name and a different picture")
	await shot("children")
	main.who()
	await shot("who")
	main._unhandled_key_input(escape())
	check(main.screen.name == "Who", "children: Escape does not skip choosing")
	await press("1")
	check(main.screen.name == "Home" and Save.data["name"] == "Robin" and int(Save.data["gems"]) == 41 and int(Save.data["limit_minutes"]) == 20 and Look.id == "princess", "children: the first child's things are just as they were")
	check(main.screen.has_node("Player"), "children: and there is a picture to touch to change over")
	await shot("home_two")
	main.start_as(Save.player_files()[1])
	check(int(Save.data["gems"]) == 3 and Look.id == theme, "children: so are the second's, with their own theme")
	# One child's time running out never stops the other.
	Save.data["limit_minutes"] = 10
	Save.today()["seconds"] = 700.0
	main.home()
	check(main.screen.name == "Rest" and main.screen.has_node("Player"), "children: one can run out of time")
	main.start_as(Save.first)
	check(main.screen.name == "Home", "children: while the other still has some")
	# The game opens on whoever played last.
	main.start_as(Save.player_files()[1])
	Save.path = Save.first
	Save._ready()
	check(Save.data["name"] == "Ash", "children: whoever played last is remembered")
	# A new copy of the game's screen asks who it is.
	var again: Control = load("res://main.tscn").instantiate()
	get_tree().root.add_child(again)
	check(again.screen.name == "Who", "children: with two children the game opens by asking")
	again.queue_free()
	# A damaged file falls back to its spare, and keeps its place in the list.
	Save.store()
	var second: String = Save.path
	main.start_as(Save.first)
	DirAccess.remove_absolute(second)
	check(Save.players().size() == 2 and Save.players()[1]["name"] == "Ash", "children: a lost file is found again from its spare")
	main.start_as(second)
	main.grown_ups()
	main.screen.open_tab("Children")
	main.screen.removing = second
	main.screen.children_page()
	await shot("children_remove")
	check(Save.players().size() == 2, "children: removing asks first")
	main.screen.remove_child_player(second)
	check(Save.player_files() == [Save.first] and Save.data["name"] == "Robin" and int(Save.data["gems"]) == 41, "children: then only that child goes")
	check(DirAccess.get_files_at(Save.folder + "/removed").size() > 0, "children: and their file is kept, just in case")
	Save.remove_player(Save.first)
	check(Save.player_files() == [Save.first], "children: the last one can't be removed")
	Save.add_player()
	Save.switch_to(Save.player_files()[1])
	check(int(Save.data["gems"]) == 0, "children: a new child never picks up an old one's progress")
	for i in 9:
		Save.add_player()
	check(Save.players().size() == Save.MOST_PLAYERS, "children: there is room for six")
	main.who()
	await shot("who_six")
	main.grown_ups()
	main.screen.open_tab("Children")
	await shot("children_six")
	Save.switch_to(Save.first)
	main.screen.tab_open = "Time"
	forget_saves()
	Save.reload()
	Look.use("princess")
	main.home()

func path_game() -> void:
	Save.data["limit_minutes"] = 0
	for go in [[10, "Two"], [20, "One"]]:
		main.home()
		await press("4")
		check(main.screen.name == "Path", "path: it opens from the home page")
		var game = main.screen
		game.get_node("To%d" % go[0]).pressed.emit()
		await get_tree().process_frame
		await shot("path_choose")
		game.get_node(go[1]).pressed.emit()
		await get_tree().process_frame
		var gems := int(Save.data["gems"])
		var turns := [0, 0]
		var seen := -1
		var checked := false
		for i in 60000:
			if game.state == game.DONE:
				break
			if game.state == game.ROLL and not game.friend_moves():
				if seen != game.turn:
					turns[game.turn] += 1
				seen = game.turn
				if go[1] == "Two" and turns == [1, 0]:
					await shot("path_start")
				await press(" ")
			elif game.state == game.HOP and not game.friend_moves():
				if not checked:
					checked = true
					var before: Array = game.places.duplicate()
					game.choose_square(go[0])
					check(game.places == before and "say_looking" in [Voice.last_played] + Voice.queue, "path: a wrong square is named and nobody moves")
				game.choose_square(game.next_square())
				if game.places.max() == 7:
					await shot("path_%d" % go[0])
			await get_tree().process_frame
		check(game.state == game.DONE and game.places == [go[0], go[0]], "path: everybody gets to %d" % go[0])
		check(int(Save.data["gems"]) == gems + 1, "path: one crystal for the game")
		await shot("path_done")
	main.home()

func number_quest(index: int) -> void:
	var world = main.screen
	var title: String = Content.STAGES[index]["id"]
	await shot(title)
	if world.things:
		var touch := InputEventMouseButton.new()
		touch.pressed = true
		world.things[0].gui_input.emit(touch)
		check(world.counted.size() == 1 and Voice.last_played.begins_with("num_"), title + ": touching something counts it")
	for text in world.cards.keys():
		if text != world.target and world.mistakes < 2:
			if index == Content.COMPARE:
				await arrow(world.cards.keys().find(text))
			else:
				for figure in text:
					await press(figure)
	check(world.step == 0 and world.helped, title + ": wrong numbers don't move on, and help comes")
	await shot(title + "_help")
	while world.step < world.STEPS:
		var before: int = world.step
		if index == Content.COMPARE:
			await arrow(world.cards.keys().find(world.target))
		else:
			for figure in world.target:
				await press(figure)
		if world.step == before:
			check(false, title + ": typing %s answers it" % world.target)
			return
		if world.step in [2, 3]:
			await shot("%s_right_%d" % [title, world.step])
		if not await wait_until(func(): return not world.busy or int(Save.data["rounds"][index]) > 0):
			check(false, title + ": the next question arrives")
			return
	check(await wait_until(func(): return int(Save.data["rounds"][index]) == 1), title + ": the quest can be finished")
	await shot(title + "_done")

func quest(index: int) -> void:
	main.play(index)
	await get_tree().process_frame
	var world = main.screen
	var title: String = Content.STAGES[index]["id"]
	if index == Content.PATTERN:
		await pattern_quest()
		return
	if index in Content.ALL_NUMBERS:
		await number_quest(index)
		return
	await shot(title)
	if index in [Content.READ, Content.TALK]:
		check(world.prompt().all(func(key): return key.begins_with("sound_")), title + ": the word is sounded out, never told")
		check(world.cards.size() == 3 and world.cards.has(world.target), title + ": three pictures, one of them right")
	if index == Content.MISSING:
		check(world.cards.size() == 3 and world.cards.has(world.target), "missing: three letters to choose from")
		check(world.card.slots[world.gap].text == "" and not world.card.picture.visible, "missing: one letter is left out")
	if index == 2:
		check(not world.card.picture.visible and world.prompt()[0].begins_with("sound_"), "see: the picture and the word are not given away")
	# A wrong key must not move her on, and a second one brings help.
	var bad := "z" if world.wanted() != "z" else "x"
	if index in [Content.READ, Content.TALK]:
		# Here the choices are numbered pictures.
		for i in world.cards.size():
			if world.cards.keys()[i] != world.target:
				await press(str(i + 1))
	else:
		await press(bad)
		check(world.step == 0, title + ": a wrong key does not move on")
		await press(bad)
	check(world.step == 0, title + ": wrong answers do not move on")
	if world.keyboard:
		var small: Array = world.keyboard.lit.duplicate()
		check(world.wanted() in small and small.size() > 1 and not world.helped, title + ": two wrong keys light a small patch (%d keys)" % small.size())
		await shot(title + "_help")
		await press(bad)
		check(world.keyboard.lit == [world.wanted()], title + ": a third lights only the right key")
	check(world.helped, title + ": help appears after wrong keys")
	await shot(title + "_help_last")
	while world.step < world.STEPS:
		var before: int = world.step
		if index == 2 and world.step in [2, world.STEPS - 1]:
			check(world.target in Look.treasure_words(), "see: step %d is a treasure word (%s)" % [world.step + 1, world.target])
			check(not world.card.picture.visible, "see: a treasure word keeps its picture for the end")
			await shot("treasure_%d" % world.step)
		if index in [Content.READ, Content.TALK]:
			await press(str(world.cards.keys().find(world.target) + 1))
		elif index in world.PICKING and index != Content.KNOW:
			for letter in world.target:
				await press(letter)
		elif index in world.SPELLING:
			if index == 2 and world.step == 4:
				check(world.target == "the" and world.prompt() == ["word_the"], "see: a tricky word is spoken whole")
				await shot("tricky")
			for i in world.target.length():
				await press(world.target[i].to_lower())
				if i < world.target.length() - 1 and Voice.last_played != Content.cue(world.target, i + 1, not world.told_whole()):
					check(false, title + ": the next letter of %s is spoken" % world.target)
			if index == 2:
				check(world.card.picture.visible, "see: the picture arrives once %s is typed" % world.target)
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
	check(world.has_node("Finished") and world.has_node("Again"), title + ": she can always choose to stop")
	if world.next_stage() >= 0:
		var names: Array = world.get_node("Next").get_children().map(func(part): return part.text)
		check(Content.STAGES[world.next_stage()]["title"] in names, title + ": the next game is named on its button")
	if index == Content.STORY:
		world.get_node("Finished").pressed.emit()
		await get_tree().process_frame
		check(main.screen.name == "World" and main.world_index == 0, "Finished goes back to the letters")
	if index != Content.STORY:
		await press(" ")
		check(main.screen.stage_index == Content.ORDER[Content.ORDER.find(index) + 1] or not Save.unlocked(Content.ORDER[Content.ORDER.find(index) + 1]), title + ": space carries on to the next quest")
