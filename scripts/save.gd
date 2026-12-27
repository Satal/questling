extends Node
## Progress and settings, kept in one small file on this computer. Nothing is ever sent anywhere.

var path := "user://progress.json"
var data := {}

func _ready() -> void:
	reload()

func defaults() -> Dictionary:
	return {"letters": {}, "keys": {}, "words_see": {}, "words_hear": {}, "rounds": [0, 0, 0, 0], "stars": 0, "unlock_all": false, "theme": "princess"}

func reload() -> void:
	data = defaults()
	if FileAccess.file_exists(path):
		var stored = JSON.parse_string(FileAccess.get_file_as_string(path))
		if stored is Dictionary:
			data.merge(stored, true)

func store() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))

func entry(kind: String, item: String) -> Dictionary:
	return data[kind].get(item, {"right": 0, "wrong": 0, "streak": 0})

## `clean` means right first time, without a hint.
func record(kind: String, item: String, clean: bool) -> void:
	var e := entry(kind, item)
	e["right" if clean else "wrong"] += 1
	e["streak"] = e["streak"] + 1 if clean else 0
	data[kind][item] = e
	store()

func finish_round(stage: int) -> void:
	data["rounds"][stage] += 1
	data["stars"] += 1
	store()

func unlocked(stage: int) -> bool:
	return stage == 0 or data["unlock_all"] or data["rounds"][stage - 1] >= 1

## Struggles come back most, new things often, and things she knows now and then.
func weight(kind: String, item: String) -> float:
	var e := entry(kind, item)
	if e["right"] + e["wrong"] == 0:
		return 3.0
	if e["streak"] == 0:
		return 5.0
	return 1.0 if e["streak"] >= 3 else 2.0

func pick(kind: String, pool: Array, avoid := "") -> String:
	var total := 0.0
	for item in pool:
		if item != avoid:
			total += weight(kind, item)
	var roll := randf() * total
	for item in pool:
		if item == avoid:
			continue
		roll -= weight(kind, item)
		if roll <= 0.0:
			return item
	return pool.back()

## Keys arrive a few at a time, so the keyboard is learnt in small bites.
func key_pool() -> Array:
	var size := 6
	while size < Content.LETTERS.size():
		for letter in Content.LETTERS.slice(0, size):
			if entry("keys", letter)["right"] == 0:
				return Content.LETTERS.slice(0, size)
		size += 4
	return Content.LETTERS

func word_pool(kind: String) -> Array:
	var pool := []
	for group in Content.WORD_SETS:
		pool.append_array(group)
		for word in group:
			if entry(kind, word)["right"] == 0:
				return pool
	return pool
