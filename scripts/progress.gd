extends Control
## For grown-ups: what she knows, what she mixes up, and a practice sheet to print.

signal closed

const KNOWN := Color("A8D08D")
const LEARNING := Color("FBE3A1")
const TRICKY := Color("F2A98F")
const NEW := Color("E8E2D6")

var about := "letters"

func _ready() -> void:
	name = "Progress"
	show_page()

func show_other() -> void:
	about = "numbers" if about == "letters" else "letters"
	show_page()

func show_page() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	add_child(Ui.panel(Rect2(40, 16, 1200, 690)))
	var named: String = Save.data["name"]
	add_child(Ui.label(("%s: " % named if named else "Progress: ") + about, 40, Rect2(370, 20, 530, 60)))
	add_child(Ui.button("Back", 26, Rect2(1070, 28, 150, 54), func(): closed.emit(), Look.color("accent")))
	add_child(Ui.button("Letters" if about == "numbers" else "Numbers", 26, Rect2(905, 28, 150, 54), show_other, Look.color("tile_0")))
	if about == "numbers":
		show_numbers()
	else:
		show_letters()

const SCHOOL := {"count": "Reception", "pattern": "Reception", "compare": "Reception", "change": "Reception", "bonds": "Reception", "add": "Reception", "take": "Reception", "next": "Reception", "tens": "Years R to 2", "hundreds": "Year 2 and 3"}

## Every question in the number quests, coloured by how well she knows it.
func show_numbers() -> void:
	colour_key(84)
	for row in Content.ALL_NUMBERS.size():
		var stage: Dictionary = Content.STAGES[Content.ALL_NUMBERS[row]]
		var top := 126 + row * 57
		for part in [[stage["title"], 21, 0], [SCHOOL[stage["id"]] + first_try(stage["title"]), 15, 25]]:
			var text := Ui.label(part[0], part[1], Rect2(64, top + part[2], 230, 30))
			text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			add_child(text)
		var items := []
		for group in Content.NUMBER_SETS[stage["id"]]:
			items.append_array(group)
		for i in items.size():
			var wide := 2 if stage["id"] == "pattern" else 1 # those are drawn, so they need more room
			var spot := Rect2(290 + (i % (16 / wide)) * 58 * wide, top + (i / (16 / wide)) * 29, 58 * wide - 4, 26)
			add_child(Ui.panel(spot, state(stage["id"], items[i]), 6))
			if wide == 2:
				var parts: PackedStringArray = items[i].split(" ")
				for p in parts.size():
					add_child(preload("res://scripts/patterns_world.gd").thing(parts[p], Rect2(spot.get_center().x + (p - parts.size() / 2.0) * 28 + 2, spot.position.y + 1, 24, 24)))
				continue
			add_child(Ui.label(items[i].replace("v", " or ").replace("/", " to ").replace("-", "−"), 15, spot))

func first_try(title: String) -> String:
	var goes: Array = Save.data["first_times"].get(title, [])
	return ".  %d of 6 first time" % goes.back() if goes else ""

func colour_key(top: float) -> void:
	var key := [["Knows it", KNOWN], ["Learning", LEARNING], ["Tricky at the moment", TRICKY], ["Not met yet", NEW]]
	for i in key.size():
		add_child(Ui.panel(Rect2(64 + i * 250, top + 6, 26, 26), key[i][1], 6))
		var text := Ui.label(key[i][0], 20, Rect2(98 + i * 250, top, 210, 38))
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		add_child(text)

func show_letters() -> void:
	var letters := Save.letters().duplicate()
	letters.sort()
	add_child(Ui.button("Print a practice sheet", 24, Rect2(60, 28, 300, 54), print_sheet, Look.color("tile_1")))
	grid("Knows the sound", "letters", letters + Content.PAIRS, 92)
	grid("Finds the key", "keys", letters, 262)
	colour_key(424)
	paragraph("Mixed up most: " + mixups(), 456, 36)
	paragraph("Sounds put together by ear: " + words("talk"), 492, 64)
	paragraph("Missing letters found: " + gaps(), 556, 36)
	paragraph("Words read: " + words("words_see"), 592, 64)
	paragraph("Words spelt from sound: " + words("words_hear"), 656, 42)
	first_tries()
	finding_times()

## Out of six, for the latest go at each quest. She is never shown a score herself.
func first_tries() -> void:
	var done := []
	for stage in Content.ORDER:
		var goes: Array = Save.data["first_times"].get(Content.STAGES[stage]["title"], [])
		if goes:
			done.append("%s %d" % [Content.STAGES[stage]["title"], goes.back()])
	paragraph("Right first time, out of 6: " + (", ".join(done) if done else "nothing yet"), 458, 84, 720, 505, 15)

## One bar for each of the last days she played "Find the key". The small numbers on the letters above are averages over the last three.
func finding_times() -> void:
	var days: Array = Save.data["finding"].keys()
	days.sort()
	days = days.slice(-8)
	var heading := Ui.label("Seconds to find a key (shorter is quicker)", 22, Rect2(720, 542, 500, 30))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(heading)
	if days.is_empty():
		var none := Ui.label("Play \"Find the key\" to start this off", 20, Rect2(720, 584, 500, 40))
		none.modulate.a = 0.6
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		add_child(none)
		return
	var times := days.map(func(day): return Save.finding_time("", [day]))
	var tallest: float = maxf(times.max(), 5.0)
	for i in days.size():
		var height := maxf(6.0, 62.0 * times[i] / tallest)
		var x := 720 + i * 62
		var bar := Ui.panel(Rect2(x, 668 - height, 50, height), Look.color("accent"), 6)
		bar.name = "Day%d" % i
		add_child(bar)
		add_child(Ui.label("%.1f" % times[i], 18, Rect2(x - 6, 642 - height, 62, 26)))
		var date := Time.get_datetime_dict_from_datetime_string(days[i], false)
		add_child(Ui.label("%d/%d" % [date["day"], date["month"]], 16, Rect2(x - 6, 668, 62, 26)))

static func state(kind: String, item: String) -> Color:
	var e := Save.entry(kind, item)
	if e["right"] + e["wrong"] == 0:
		return NEW
	if e["streak"] == 0:
		return TRICKY
	return KNOWN if e["streak"] >= 3 else LEARNING

func grid(title: String, kind: String, items: Array, top: float) -> void:
	var heading := Ui.label(title, 24, Rect2(64, top, 600, 36))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(heading)
	for i in items.size():
		var spot := Rect2(64 + (i % 17) * 68, top + 38 + (i / 17) * 62, 62, 56)
		add_child(Ui.panel(spot, state(kind, items[i]), 12))
		add_child(Ui.label(items[i], 30, spot))
		var seconds: float = Save.finding_time(items[i], Save.recent_finding_days()) if kind == "keys" else -1.0
		if seconds >= 0:
			add_child(Ui.label("%.0fs" % seconds, 13, Rect2(spot.position + Vector2(30, 36), Vector2(32, 20))))

func paragraph(text: String, top: float, height: float, left := 64.0, width := 630.0, size := 20) -> void:
	var node := Ui.label(text, size, Rect2(left, top, width, height))
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	node.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_constant_override("line_spacing", -6)
	node.clip_text = true
	add_child(node)
	node.size = Vector2(width, height) # it grew to fit one long line before it could wrap

static func mixups() -> String:
	var all := []
	for wanted in Save.data["mixups"]:
		for chosen in Save.data["mixups"][wanted]:
			all.append([int(Save.data["mixups"][wanted][chosen]), "%s for %s" % [chosen, wanted]])
	all.sort_custom(func(a, b): return a[0] > b[0])
	if all.is_empty():
		return "nothing yet"
	return ",   ".join(all.slice(0, 6).map(func(m): return "%s (%d)" % [m[1], m[0]]))

## How many first, last and middle letters she has found. Middles are the hardest, and come last.
static func gaps() -> String:
	return ",   ".join(["first", "last", "middle"].map(func(kind): return "%s %d" % [kind, Save.data["gaps"].keys().filter(func(item): return item.ends_with(":" + kind) and Save.entry("gaps", item)["right"] > 0).size()]))

static func words(kind: String) -> String:
	var known: Array = Save.data[kind].keys().filter(func(word): return Save.entry(kind, word)["right"] > 0)
	return "none yet" if known.is_empty() else "%d    %s" % [known.size(), ", ".join(known)]

## Letters she finds hard first, then ones she is learning.
static func sheet_letters() -> Array:
	var all: Array = Save.letters().duplicate()
	var rank := {TRICKY: 0, LEARNING: 1, KNOWN: 2, NEW: 3}
	var order := {}
	for i in all.size():
		order[all[i]] = rank[state("letters", all[i])] * 100 + i
	all.sort_custom(func(a, b): return order[a] < order[b])
	return all.slice(0, 4)

static func sheet_words() -> Array:
	var pool: Array = Save.word_pool("words_see").filter(func(word): return word in Content.all_words())
	return pool.slice(-4)

## Makes a page and opens it in the web browser, where it can be printed. It is a file on this computer.
static func write_sheet(folder: String) -> String:
	DirAccess.make_dir_recursive_absolute(folder)
	# From the loaded font, as an installed game no longer has the file itself.
	var font := FileAccess.open(folder + "/Andika-R.ttf", FileAccess.WRITE)
	font.store_buffer(load("res://fonts/Andika-R.ttf").data)
	font.close()
	Look.picture("hero_idle").get_image().save_png(folder + "/hero.png")
	var rows := ""
	for letter in sheet_letters():
		rows += "<div class=row><b>%s</b>%s</div>" % [letter, ("<i>%s</i>" % letter).repeat(5)]
	for word in sheet_words():
		Look.word_picture(word).get_image().save_png("%s/%s.png" % [folder, word])
		rows += "<div class=row><img src='%s.png'><b>%s</b><i>%s</i></div>" % [word, word, word]
	var page := """<!DOCTYPE html><html lang=en-GB><meta charset=utf-8><title>Questling practice sheet</title><style>
@font-face{font-family:Andika;src:url(Andika-R.ttf)} @page{size:A4;margin:12mm} *{box-sizing:border-box}
body{font-family:Andika,sans-serif;color:#3b2a20;max-width:186mm;margin:auto} header{display:flex;align-items:center;gap:6mm}
header img{height:30mm} h1{font-size:24pt;margin:0} p{margin:1mm 0 0}
.row{height:29mm;display:flex;align-items:center;gap:9mm;font-size:44pt;line-height:29mm;overflow:hidden;break-inside:avoid;
position:relative} .row::before{content:"";position:absolute;left:0;right:0;top:20.7mm;border-top:.4mm solid #8aa}
.row img{height:17mm} b{font-weight:normal} i{font-style:normal;color:#c9c9c9}
</style><header><img src=hero.png><div><h1>Time to write</h1><p>Trace the grey ones, then write your own on the line.</p></div></header>%s</html>""" % rows
	var path := folder + "/practice-sheet.html"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(page)
	return ProjectSettings.globalize_path(path)

func print_sheet() -> void:
	OS.shell_open(write_sheet("user://practice"))
