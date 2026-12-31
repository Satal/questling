extends Node
## Progress and settings, kept in one small file on this computer. None of it is ever sent anywhere.

## Each child has a file of their own, holding their name, progress and settings. The first child's is the one the game
## has always used. Only recordings are shared.
var first := "user://progress.json"
var folder := "user://players"
var last_file := "user://last_player.txt" # who played last, so the game opens on them
var path := first
var data := {}

const MOST_PLAYERS := 6

func _ready() -> void:
	var files := player_files()
	var last := FileAccess.get_file_as_string(last_file) if FileAccess.file_exists(last_file) else ""
	path = last if last in files else files[0]
	reload()

## Everybody's files. A new game has one child already, without a name. A file whose newest copy was lost still counts.
func player_files() -> Array[String]:
	var out: Array[String] = []
	var found := {}
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			if file.begins_with("player_") and file.trim_suffix(".bak").ends_with(".json"):
				found[file.trim_suffix(".bak")] = true
	if found.is_empty() or FileAccess.file_exists(first) or FileAccess.file_exists(first + ".bak"):
		out.append(first)
	var names := found.keys()
	names.sort_custom(func(one, two): return number_of(one) < number_of(two))
	for file in names:
		out.append(folder + "/" + file)
	return out

static func number_of(file: String) -> int:
	return file.get_file().trim_prefix("player_").to_int()

## Who can play: each one's file, name and picture.
func players() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var files := player_files()
	for i in files.size():
		var stored = data if files[i] == path else read(files[i])
		if stored == null:
			stored = read(files[i] + ".bak")
		if stored == null:
			stored = {}
		var face: String = stored.get("picture", "")
		if not ResourceLoader.exists("res://themes/%s.png" % face):
			face = "%s/hero_idle" % stored.get("theme", "princess")
		out.append({"file": files[i], "name": stored.get("name", "") if stored.get("name", "") else "Player %d" % (i + 1), "picture": face})
	return out

func player() -> Dictionary:
	var here := players().filter(func(one): return one["file"] == path)
	return here[0] if here else {"file": path, "name": "Player 1", "picture": "princess/hero_idle"}

## Changes who is playing. Everything so far is saved first.
func switch_to(file: String) -> void:
	if file == path:
		return
	store()
	open_file(file)

func open_file(file: String) -> void:
	path = file
	reload()
	var note := FileAccess.open(last_file, FileAccess.WRITE)
	if note:
		note.store_string(path)
		note.close()

## Starts somebody new, with a picture nobody else has. Whoever is playing now carries on.
func add_player() -> void:
	var files := player_files()
	if files.size() >= MOST_PLAYERS:
		return
	store()
	DirAccess.make_dir_recursive_absolute(folder)
	var number := 2
	for file in files:
		number = maxi(number, number_of(file) + 1)
	var taken := players().map(func(one): return one["picture"])
	var fresh := defaults()
	fresh["order"] = data["order"] # the same family is likely to use the same school
	for face in faces():
		if face not in taken:
			fresh["picture"] = face
			break
	var file := FileAccess.open("%s/player_%d.json" % [folder, number], FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(fresh, "\t"))
		file.close()

## Takes somebody off the list. Their file is kept in a "removed" folder, in case it was a mistake. The last one stays.
func remove_player(file: String) -> void:
	var files := player_files()
	if files.size() < 2 or file not in files:
		return
	if file == path:
		store()
		open_file(files.filter(func(other): return other != file)[0])
	var away := folder + "/removed"
	DirAccess.make_dir_recursive_absolute(away)
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	for ending in ["", ".bak"]:
		if FileAccess.file_exists(file + ending):
			DirAccess.rename_absolute(file + ending, "%s/%s-%s%s" % [away, stamp, file.get_file(), ending])

## Every picture a child can be shown by: the heroes, then the friends.
func faces() -> Array[String]:
	var out: Array[String] = []
	for ending in ["hero_idle", "friend_"]:
		for theme in DirAccess.get_directories_at("res://themes"):
			var info = JSON.parse_string(FileAccess.get_file_as_string("res://themes/%s/theme.json" % theme))
			for friend in info.get("friends", []) if ending == "friend_" else [""]:
				out.append("%s/%s%s" % [theme, ending, friend])
	return out

func defaults() -> Dictionary:
	return {"name": "", "picture": "", "letters": {}, "keys": {}, "words_see": {}, "words_hear": {}, "capitals": {}, "first": {}, "missing": {}, "read": {}, "talk": {}, "gaps": {}, "visiting": {}, "count": {}, "compare": {}, "change": {}, "next": {}, "tens": {}, "hundreds": {}, "bonds": {}, "add": {}, "take": {}, "pattern": {}, "rounds": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], "mixups": {}, "first_times": {}, "finding": {}, "stories": {}, "order": "satpin", "stars": 0, "gems": 0, "friends": {}, "castle": {}, "limit_minutes": 30, "played": {"day": "", "seconds": 0.0, "extra": 0}, "session": {"day": "", "length": 0.0, "left": 0.0}, "session_minutes": 15, "unlock_all": false, "music": false, "effects": true, "theme": "princess"}

func reload() -> void:
	data = defaults()
	var stored = read(path)
	if stored == null:
		stored = read(path + ".bak")
	if stored != null:
		data.merge(stored, true)
		while data["rounds"].size() < Content.STAGES.size():
			data["rounds"].append(0)
		# Saves from before crystals could be spent: six for every quest finished.
		if not stored.has("gems"):
			data["gems"] = int(data["stars"]) * 6

## The saved progress, or null if the file is missing or damaged.
func read(file: String) -> Variant:
	if not FileAccess.file_exists(file):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
		return null
	return json.data

## Written beside the old save and then swapped in, so a flat battery halfway through never loses her progress.
func store() -> void:
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null or not file.store_string(JSON.stringify(data, "\t")):
		return
	file.close()
	if read(path) != null:
		DirAccess.rename_absolute(path, path + ".bak")
	DirAccess.rename_absolute(path + ".new", path)

func entry(kind: String, item: String) -> Dictionary:
	return data[kind].get(item, {"right": 0, "wrong": 0, "streak": 0})

## `clean` means right first time, without a hint.
func record(kind: String, item: String, clean: bool) -> void:
	var e := entry(kind, item)
	e["right" if clean else "wrong"] += 1
	e["streak"] = e["streak"] + 1 if clean else 0
	data[kind][item] = e
	store()

## Remembers which letter was chosen by mistake, so a grown-up can see what gets confused.
func mix_up(wanted: String, chosen: String) -> void:
	var seen: Dictionary = data["mixups"].get(wanted, {})
	seen[chosen] = int(seen.get(chosen, 0)) + 1
	data["mixups"][wanted] = seen
	store()

func letters() -> Array:
	return Content.ORDERS[data["order"]]["letters"]

func tried(kind: String, item: String) -> bool:
	var e := entry(kind, item)
	return e["right"] + e["wrong"] > 0

## Single letters first. Two-letter sounds join in, one at a time, once all the letters have been met.
func sound_pool() -> Array:
	var pool := letters().duplicate()
	if pool.all(func(letter): return tried("letters", letter)):
		pool.append_array(one_new_at_a_time("letters", Content.PAIRS))
	return pool

func next_story() -> String:
	var best := ""
	for story in Content.STORIES:
		if best == "" or int(data["stories"].get(story, 0)) < int(data["stories"].get(best, 0)):
			best = story
	return best

## `first_times` is how many of the questions were right at the first try. Only the grown-ups' page shows it.
func finish_round(stage: int, first_times := 0) -> void:
	var goes: Array = data["first_times"].get(Content.STAGES[stage]["title"], [])
	data["first_times"][Content.STAGES[stage]["title"]] = (goes + [first_times]).slice(-10)
	data["rounds"][stage] += 1
	data["stars"] += 1
	store()

## The friends met so far in one theme.
func friends_met(theme_id: String) -> Array:
	return data["friends"].get(theme_id, [])

func meet(theme_id: String, friend: String) -> void:
	if friend not in friends_met(theme_id):
		data["friends"][theme_id] = friends_met(theme_id) + [friend]
		store()

## Words she has read or spelt by herself belong in her book.
func in_book(word: String) -> bool:
	return ["words_see", "words_hear", "read"].any(func(kind): return entry(kind, word)["right"] > 0)

## Who waits at the end of a quest once everybody has been met: the friend she chose, or a surprise.
func visiting(theme_id: String) -> String:
	var met := friends_met(theme_id)
	var chosen: String = data["visiting"].get(theme_id, "")
	return chosen if chosen in met else met.pick_random() if met else ""

func visit(theme_id: String, friend: String) -> void:
	data["visiting"][theme_id] = friend
	store()

## Middle letters are the hardest to hear, so a word's middle waits until its first and last letters have been found.
func middle_ready(word: String) -> bool:
	return entry("gaps", word + ":first")["streak"] > 0 and entry("gaps", word + ":last")["streak"] > 0

## Play time for today. It starts again at midnight by this computer's clock.
## How long she took to find a letter on the keyboard, kept as a total and a count for each letter and day.
func found_key(letter: String, seconds: float) -> void:
	if seconds > WALKED_AWAY:
		return
	var day := Time.get_date_string_from_system()
	var times: Dictionary = data["finding"].get_or_add(day, {})
	var so_far: Array = times.get(letter, [0.0, 0])
	times[letter] = [snappedf(so_far[0] + seconds, 0.01), so_far[1] + 1]

const WALKED_AWAY := 60.0

## Average seconds to find a key, for one letter or all of them, on one day or over the last few played. -1 if there are none.
func finding_time(letter := "", days: Array = []) -> float:
	var total := 0.0
	var count := 0
	for day in days if days else data["finding"].keys():
		for key in data["finding"].get(day, {}):
			if letter in ["", key]:
				total += data["finding"][day][key][0]
				count += int(data["finding"][day][key][1])
	return total / count if count else -1.0

func recent_finding_days() -> Array:
	var days: Array = data["finding"].keys()
	days.sort()
	return days.slice(-3)

func today() -> Dictionary:
	var day := Time.get_date_string_from_system()
	if data["played"]["day"] != day:
		data["played"] = {"day": day, "seconds": 0.0, "extra": 0}
	return data["played"]

func play_time(seconds: float) -> void:
	today()["seconds"] += seconds

## A length of time a grown-up has given for right now. It stands in for the daily time until it is ended or the day is
## over, and unlike the daily time it runs all the while, as a kitchen timer would.
func in_session() -> bool:
	return data["session"]["length"] > 0.0 and data["session"]["day"] == Time.get_date_string_from_system()

func start_session(minutes: int) -> void:
	data["session"] = {"day": Time.get_date_string_from_system(), "length": minutes * 60.0, "left": minutes * 60.0}
	store()

func end_session() -> void:
	data["session"] = defaults()["session"]
	store()

## Gives more or less time to the session that is running. It never goes below a minute: ending it is a separate button.
func change_session(minutes: int) -> void:
	var session: Dictionary = data["session"]
	session["left"] = maxf(60.0, session["left"] + minutes * 60.0)
	session["length"] = maxf(session["length"], session["left"])
	store()

func session_time(seconds: float) -> void:
	if in_session():
		data["session"]["left"] = maxf(0.0, data["session"]["left"] - seconds)

## All the seconds there are to play, or 0 for no limit.
func time_given() -> float:
	if in_session():
		return data["session"]["length"]
	var limit := int(data["limit_minutes"])
	return (limit + int(today()["extra"])) * 60.0 if limit > 0 else 0.0

func time_left() -> float:
	return data["session"]["left"] if in_session() else maxf(0.0, time_given() - today()["seconds"])

func time_is_up() -> bool:
	return time_given() > 0.0 and time_left() <= 0.0

func more_time(minutes: int) -> void:
	if in_session():
		change_session(minutes)
		return
	# Counted from now, so ten more minutes always means ten.
	var used := ceili(today()["seconds"] / 60.0)
	today()["extra"] = maxi(int(today()["extra"]), used - int(data["limit_minutes"])) + minutes
	store()

func earn(count: int) -> void:
	data["gems"] += count
	store()

func placed(theme_id: String) -> Array:
	return data["castle"].get(theme_id, [])

func place(theme_id: String, word: String, cost: int) -> void:
	if word in placed(theme_id):
		return
	data["gems"] -= cost
	data["castle"][theme_id] = placed(theme_id) + [word]
	store()

func unlocked(stage: int) -> bool:
	return stage not in Content.NEEDS or data["unlock_all"] or data["rounds"][Content.NEEDS[stage]] >= 1

## Struggles come back most, new things often, and things she knows now and then.
func weight(kind: String, item: String) -> float:
	var e := entry(kind, item)
	if e["right"] + e["wrong"] == 0:
		return 3.0
	if e["streak"] == 0:
		return 5.0
	return 1.0 if e["streak"] >= 3 else 2.0

## Chooses what to ask next, tricky ones more often. `avoid` holds what this quest has asked already, oldest first.
func pick(kind: String, pool: Array, avoid: Array = []) -> String:
	var fresh := pool.filter(func(item): return item not in avoid)
	if fresh.is_empty() and avoid:
		fresh = pool.filter(func(item): return item != avoid.back())
	if fresh.is_empty():
		fresh = pool
	var total := 0.0
	for item in fresh:
		total += weight(kind, item)
	var roll := randf() * total
	for item in fresh:
		roll -= weight(kind, item)
		if roll <= 0.0:
			return item
	return fresh.back()

## Keys arrive a few at a time, so the keyboard is learnt in small bites.
func key_pool(kind := "keys") -> Array:
	var size := 6
	while size < letters().size():
		for letter in letters().slice(0, size):
			if entry(kind, letter)["right"] == 0:
				return letters().slice(0, size)
		size += 4
	return letters()

## Everything tried so far, plus one new one.
func one_new_at_a_time(kind: String, items: Array) -> Array:
	var pool := []
	for item in items:
		pool.append(item)
		if not tried(kind, item):
			break
	return pool

func word_pool(kind: String) -> Array:
	return open_sets(kind, Content.WORD_SETS)

func number_pool(kind: String) -> Array:
	return open_sets(kind, Content.NUMBER_SETS[kind])

func open_sets(kind: String, sets: Array) -> Array:
	var pool := []
	for group in sets:
		pool.append_array(group)
		for word in group:
			if entry(kind, word)["right"] == 0:
				return pool
	return pool
