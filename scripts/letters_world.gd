extends "res://scripts/quest.gd"
## Letters and typing. A wrong key plays the sound again, and then a hint appears.

const KEY_HINT_SECONDS := 5.0
## Quests answered by choosing a card. The rest are typed.
const PICKING := [Content.KNOW, Content.CAPITAL, Content.FIRST, Content.READ]
## Quests where a whole word is typed, one letter at a time.
const SPELLING := [Content.SEE, Content.HEAR, Content.STORY]

var word := "" # the word around the target, where the target is only part of it
var gap := 0 # where the missing letter goes
var typed := 0
var word_mistakes := 0
var keyboard: Control
var card: Control
var listen: Button
var searching := 0.0 # seconds spent looking for this key. Only grown-ups ever see it.
var last_treasure := ""
var last_tricky := ""
var buffer := "" # letters typed so far towards a two-letter sound
var story := ""
var plan: Array = [] # the words for a whole quest, where they are chosen together
var line: Label

func get_ready() -> void:
	if stage_index not in PICKING:
		keyboard = preload("res://scripts/keyboard_view.gd").new()
		add_child(keyboard)
	if stage_index == Content.STORY:
		story = Save.next_story()
	if stage_index in [Content.FIRST, Content.MISSING]:
		plan = varied_words()

## Six different words can still have the same answer again and again: pin, pan and pig all start with p. So these
## quests are planned as a whole, keeping the plan with the most different letters and none twice running.
func varied_words() -> Array:
	var kind := "first" if stage_index == Content.FIRST else "missing"
	var pool := Save.word_pool(kind)
	if stage_index == Content.FIRST:
		# The words are only heard here, so later ones can be borrowed when there are too few first letters.
		for group in Content.WORD_SETS:
			if different(pool.map(func(text): return Content.parts_of(text)[0])) >= STEPS:
				break
			pool.append_array(group.filter(func(text): return text not in pool))
	var best: Array = []
	var fewest := INF
	for attempt in 80:
		var words: Array = []
		var answers: Array = []
		var repeats := 0
		for place in STEPS:
			var unused := pool.filter(func(text): return answer_in(text, place) not in answers)
			words.append(Save.pick(kind, unused if unused.any(func(text): return text not in words) else pool, words))
			var letter := answer_in(words[-1], place)
			if letter in answers:
				repeats += 10 if letter == answers[-1] else 1
			answers.append(letter)
		if repeats < fewest:
			fewest = repeats
			best = words
		if fewest == 0:
			break
	return best

static func different(letters: Array) -> int:
	var seen := {}
	for letter in letters:
		seen[letter] = true
	return seen.size()

## The letter or sound to find when this word is asked at this place in the quest.
func answer_in(text: String, place: int) -> String:
	return Content.parts_of(text)[0] if stage_index == Content.FIRST else text[gap_in(text, place / 2)]

func ask() -> void:
	start_question()
	typed = 0
	buffer = ""
	word_mistakes = 0
	searching = 0.0
	if keyboard:
		keyboard.clear()
	word = ""
	match stage_index:
		Content.KNOW: ask_know()
		Content.KEYS: ask_key()
		Content.STORY: ask_story()
		Content.CAPITAL: ask_capital()
		Content.FIRST: ask_first()
		Content.MISSING: ask_missing()
		Content.READ: ask_read()
		_: ask_word()
	busy = false
	var intro: Array = [Content.STAGES[stage_index]["say"]] if step == 0 else []
	# Sounding out is shown for the first two words of a quest, then she tries it herself.
	var quiet := (stage_index == 2 and not told_whole() and step >= 2) or stage_index == 4
	if quiet:
		# Then only the first sound, to start her off. A story waits for her to read it.
		Voice.say(intro + ([] if stage_index == 4 else [cue()]))
	else:
		Voice.say(intro + prompt())

func prompt() -> Array:
	# Words to read are sounded out, never simply told. The whole word is said once she has typed it.
	if stage_index == 4:
		return [line_key()]
	if stage_index == Content.SEE and not told_whole():
		return Content.sounds_in(target)
	if stage_index == Content.READ:
		return Content.sounds_in(target) # never the whole word: reading it is the point
	if word:
		return [Content.word_key(word)]
	return [Content.word_key(target)] if stage_index in SPELLING else [Content.sound_key(target)]

func ask_know() -> void:
	# "a" turns up once in every quest, because its shapes are the confusing ones.
	target = "a" if step == 1 else next_from("letters", Save.sound_pool().filter(func(sound): return sound != "a"))
	add_listen_button(Rect2(540, 70, 200, 200))
	var shape: int = int(Save.entry("letters", "a")["right"]) % 3 if target == "a" else 0
	add_letter_cards(shape)

## The right answer among three others that are easy to muddle with it. Shape 1 is printed and 2 is capital.
func add_letter_cards(shape := 0) -> void:
	var options: Array = [target]
	var pair := target in Content.PAIRS
	var similar: Array = Content.LOOKALIKES.get(target, []).duplicate()
	similar.shuffle()
	options.append_array(similar.slice(0, 2))
	while options.size() < 4:
		var extra: String = (Content.PAIRS if pair else Content.LETTERS).pick_random()
		if extra not in options and not Content.same_sound(extra, target):
			options.append(extra)
	options.shuffle()
	for i in options.size():
		var letter: String = options[i]
		var face: Font = ThemeDB.fallback_font if shape == 1 else Look.letter_font
		var text := letter.to_upper() if shape == 2 else letter
		var choice := Ui.button(text, 96 if pair else 110, Rect2(250 + i * 205, 510, 180, 180), answer.bind(letter), Ui.CREAM, face)
		task.add_child(choice)
		cards[letter] = choice

## A small letter to match with its capital, a few at a time.
func ask_capital() -> void:
	target = next_from("capitals", Save.key_pool("capitals"))
	task.add_child(Ui.panel(Rect2(520, 40, 240, 240)))
	task.add_child(Ui.label(target, 170, Rect2(520, 20, 240, 250)))
	add_listen_button(Rect2(790, 110, 100, 100))
	add_letter_cards(2)

## Hearing the first sound in a word comes before reading or spelling the whole of it.
func ask_first() -> void:
	word = plan[step]
	target = answer_in(word, step)
	task.add_child(Ui.panel(Rect2(500, 30, 280, 270)))
	task.add_child(Ui.picture(Look.word_picture(word), Rect2(530, 50, 220, 230)))
	add_listen_button(Rect2(805, 115, 100, 100))
	add_letter_cards()

## One letter to find in a word that is spoken whole. First letters are easiest to hear, then last, then middle.
func ask_missing() -> void:
	word = plan[step]
	gap = gap_in(word, step / 2)
	target = answer_in(word, step)
	card = preload("res://scripts/word_card.gd").new()
	card.setup(word, Look.word_picture(word), true)
	card.picture.visible = false
	for i in word.length():
		card.slots[i].modulate.a = 1.0
	card.slots[gap].text = ""
	task.add_child(card)
	listen = add_listen_button(Rect2(card.left + 70, 110, 100, 100))

## Which letter to leave out: 0 for the first, 1 for the last, 2 for one in the middle. Letters that share a sound
## with a neighbour stay in, because one of them can't be heard alone.
static func gap_in(text: String, kind: int) -> int:
	var alone: Array[int] = []
	var at := 0
	for part in Content.parts_of(text):
		if part.length() == 1:
			alone.append(at)
		at += part.length()
	return alone[[0, alone.size() - 1, alone.size() / 2][kind]]

## A word to read, and three pictures. Nothing says the word until she has found it.
func ask_read() -> void:
	target = next_from("read", Save.word_pool("read"))
	var pitch := 120.0
	var wide := target.length() * pitch + 60
	task.add_child(Ui.panel(Rect2(640 - wide / 2, 60, wide, 190)))
	for i in target.length():
		task.add_child(Ui.label(target[i], 120, Rect2(640 - wide / 2 + 30 + i * pitch, 70, pitch, 160)))
	add_listen_button(Rect2(640 + wide / 2 + 20, 105, 100, 100))
	# One of the wrong pictures starts with the same letter when it can, so the whole word has to be read.
	var others: Array = Content.all_words().filter(func(other): return other != target and not Content.look_alike(other, target))
	others.shuffle()
	var twins: Array = others.filter(func(other): return other[0] == target[0])
	var options: Array = [target] + twins.slice(0, 1)
	for other in others:
		if options.size() < 3 and other not in options:
			options.append(other)
	options.shuffle()
	for i in options.size():
		var choice := Ui.button("", 30, Rect2(300 + i * 235, 505, 210, 195), answer.bind(options[i]), Ui.CREAM)
		choice.add_child(Ui.picture(Look.word_picture(options[i]), Rect2(25, 12, 160, 142)))
		choice.add_child(Ui.label(str(i + 1), 26, Rect2(0, 154, 210, 38)))
		task.add_child(choice)
		cards[options[i]] = choice

func ask_key() -> void:
	target = next_from("keys", Save.key_pool())
	task.add_child(Ui.panel(Rect2(520, 40, 240, 240)))
	task.add_child(Ui.label(target, 170, Rect2(520, 20, 240, 250)))
	add_listen_button(Rect2(790, 110, 100, 100))

func ask_word() -> void:
	var kind := word_kind()
	var seen := stage_index == 2
	# Two treasure words in every quest: one part of the way along and one as the finale.
	if seen and step in [2, STEPS - 1] and Look.treasure_words():
		target = Save.pick(kind, Save.one_new_at_a_time(kind, Look.treasure_words()), [last_treasure])
		last_treasure = target
	elif seen and step == 4:
		target = Save.pick(kind, Save.one_new_at_a_time(kind, Content.TRICKY), [last_tricky])
		last_tricky = target
	else:
		target = next_from(kind, Save.word_pool(kind))
	card = preload("res://scripts/word_card.gd").new()
	card.setup(target, Look.picture("hero_cheer") if target in Content.TRICKY else Look.word_picture(target), seen, not told_whole())
	# The picture is always the reward for finishing the word, never a clue for guessing it.
	card.picture.visible = false
	task.add_child(card)
	listen = add_listen_button(Rect2(card.left + card.wide + 15, 110, 100, 100) if seen else Rect2(card.left + 55, 95, 130, 130))

## A line of a story with its last word missing. The picture says what is meant; reading the line says why.
func ask_story() -> void:
	var words: Array = Content.STORIES[story][step].split(" ")
	target = words.back()
	task.add_child(Ui.panel(Rect2(160, 14, 960, 84)))
	line = Ui.label(" ".join(words.slice(0, -1)) + " ...", 50, Rect2(160, 14, 960, 84))
	task.add_child(line)
	card = preload("res://scripts/word_card.gd").new()
	card.setup(target, Look.word_picture(target), false)
	card.picture.visible = true
	card.pivot_offset = Vector2(640, 0)
	card.scale = Vector2.ONE * 0.84
	card.position.y = 74
	task.add_child(card)
	listen = add_listen_button(Rect2(1140, 10, 92, 92))

func line_key() -> String:
	return "line_%s_%d" % [story, step]

func word_kind() -> String:
	return "words_see" if stage_index == 2 else "words_hear"

## In words like "princess" and "said" the letters don't make their usual sounds, so only the whole word is spoken.
func told_whole() -> bool:
	return (target in Look.treasure_words() and not Look.sounds_out(target)) or target in Content.TRICKY

## The next letter to type, spoken.
func cue() -> String:
	return Content.sound_key(target) if stage_index == Content.MISSING else Content.cue(target, typed, not told_whole())

func wanted() -> String:
	return target[typed].to_lower() if stage_index in SPELLING else target

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or event.unicode == 0:
		return
	if finished:
		if event.unicode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			onwards()
		return
	var letter := char(event.unicode).to_lower()
	if stage_index == Content.READ:
		# The pictures are numbered, so this quest can be played from the keyboard too.
		var number := letter.to_int() - 1
		if number >= 0 and number < cards.size() and not cards.values()[number].disabled:
			get_viewport().set_input_as_handled()
			answer(cards.keys()[number])
		return
	if letter in Content.LETTERS:
		get_viewport().set_input_as_handled()
		if keyboard:
			keyboard.flash(letter)
		if stage_index in PICKING and target.length() == 2:
			answer_pair(letter)
		else:
			answer(letter)

## Two-letter sounds can be typed as well as clicked.
func answer_pair(letter: String) -> void:
	buffer += letter
	if buffer in cards:
		var choice := buffer
		buffer = ""
		if not cards[choice].disabled:
			answer(choice)
	elif not cards.keys().any(func(choice): return choice.begins_with(buffer)):
		buffer = letter if cards.keys().any(func(choice): return choice.begins_with(letter)) else ""

func answer(letter: String) -> void:
	if busy:
		return
	waited = 0.0
	if letter != wanted():
		wrong(letter)
	elif stage_index in SPELLING:
		right_in_word()
	elif stage_index not in [Content.KNOW, Content.KEYS]:
		right_in_new()
	else:
		if stage_index == Content.KEYS:
			Save.found_key(target, searching)
		Save.record("letters" if stage_index == 0 else "keys", target, mistakes == 0 and not helped)
		if stage_index == 0 and target == "a":
			show_shapes()
			celebrate(["say_shapes"], 2.4)
		else:
			celebrate([])

func wrong(letter: String) -> void:
	mistakes += 1
	word_mistakes += 1
	hero.texture = Look.picture("hero_think")
	if stage_index == 0:
		Save.mix_up(target, letter)
	if letter in cards:
		cards[letter].disabled = true
	if keyboard or mistakes >= HINT_AFTER_WRONG:
		help()
	Voice.effect("soft")
	Voice.say([cue()] if typing_a_word() else prompt())

func typing_a_word() -> bool:
	return stage_index in SPELLING or stage_index == Content.MISSING

func help() -> void:
	if keyboard:
		if keyboard.narrow(wanted()):
			helped = true
			if stage_index == Content.MISSING:
				card.slots[gap].text = target
				card.slots[gap].modulate.a = 0.3
			elif stage_index >= 3:
				card.slots[typed].text = wanted()
	elif target in cards:
		helped = true
		Ui.bounce(cards[target], 1.25)

func right_in_new() -> void:
	var kind: String = {Content.CAPITAL: "capitals", Content.FIRST: "first", Content.MISSING: "missing", Content.READ: "read"}[stage_index]
	Save.record(kind, word if word else target, mistakes == 0 and not helped)
	for choice in cards:
		if choice != target:
			cards[choice].visible = false
	match stage_index:
		Content.CAPITAL:
			Ui.bounce(cards[target], 1.25)
			celebrate([Content.sound_key(target)], 1.6)
		Content.FIRST:
			Ui.bounce(cards[target], 1.25)
			celebrate([Content.sound_key(target), Content.word_key(word)], 1.6)
		Content.MISSING:
			card.fill(gap)
			keyboard.clear()
			card.picture.visible = true
			listen.visible = false
			Ui.bounce(card.picture, 1.3)
			celebrate([Content.word_key(word)], 1.6)
		Content.READ:
			Ui.bounce(cards[target], 1.25)
			celebrate([Content.word_key(target)], 1.6)

func right_in_word() -> void:
	card.fill(typed)
	typed += 1
	mistakes = 0
	keyboard.clear()
	if typed < target.length():
		Voice.say([cue()])
		return
	Save.record(word_kind(), target, word_mistakes == 0 and not helped)
	card.picture.visible = true
	listen.visible = stage_index != 3 # there the picture takes its place
	Ui.bounce(card.picture, 1.3)
	if stage_index == 4:
		line.text = Content.STORIES[story][step] + "."
		celebrate([line_key()], 2.8)
	else:
		celebrate([Content.word_key(target)], 1.6)

## All three faces of "a" side by side: handwritten, printed and capital.
func show_shapes() -> void:
	for letter in cards:
		cards[letter].visible = false
	task.add_child(Ui.panel(Rect2(370, 510, 540, 180)))
	task.add_child(Ui.label("a", 120, Rect2(370, 510, 180, 180)))
	task.add_child(Ui.label("a", 120, Rect2(550, 510, 180, 180), ThemeDB.fallback_font))
	task.add_child(Ui.label("A", 120, Rect2(730, 510, 180, 180)))

func before_finish() -> void:
	keyboard = null
	if story:
		Save.data["stories"][story] = int(Save.data["stories"].get(story, 0)) + 1

func end_scene() -> Texture2D:
	return Look.story_picture(story)

func to_write() -> String:
	return word if word else (target.to_upper() + target if stage_index == Content.CAPITAL else target)

func _process(delta: float) -> void:
	if not busy and not finished and Voice.queue.is_empty(): # not while the quest is being explained
		searching += delta
	if busy or finished or (keyboard.level == keyboard.EXACT if keyboard else helped):
		return
	waited += delta
	if waited > (KEY_HINT_SECONDS if keyboard and (typed > 0 or keyboard.level > 0) else HINT_AFTER_SECONDS):
		waited = 0.0
		if stage_index not in PICKING:
			help()
		Voice.say([cue()] if typing_a_word() else prompt())
