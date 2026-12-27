extends Control
## Spend crystals on the castle. She picks a thing, types its word, and it appears.
## Nothing can be lost: crystals are only spent once the word is finished, and Back is always there.

signal closed

const HINT_AFTER_WRONG := 2
const HINT_AFTER_SECONDS := 9.0

var castle: Control
var shelf := Control.new()
var desk := Control.new() # the word being typed and the keyboard
var card: Control
var keyboard: Control
var item := {}
var typed := 0
var mistakes := 0
var waited := 0.0

func _ready() -> void:
	name = "Decorate"
	castle = preload("res://scripts/castle.gd").new()
	add_child(castle)
	add_child(shelf)
	add_child(desk)
	add_child(Ui.button("Home", 26, Rect2(20, 20, 120, 60), leave))
	show_shelf()
	Voice.say(["say_choose"])

func leave() -> void:
	if item:
		show_shelf()
	else:
		closed.emit()

func empty(node: Control) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func can_have(thing: Dictionary) -> bool:
	return thing["word"] not in Save.placed(Look.id) and int(Save.data["gems"]) >= int(thing["cost"])

func show_shelf() -> void:
	item = {}
	empty(desk)
	empty(shelf)
	shelf.add_child(Ui.panel(Rect2(160, 16, 150, 72)))
	shelf.add_child(Ui.picture(Look.picture("reward"), Rect2(170, 24, 56, 56)))
	shelf.add_child(Ui.label(str(int(Save.data["gems"])), 38, Rect2(226, 20, 78, 64)))
	var things := Look.decorations()
	for i in things.size():
		var thing: Dictionary = things[i]
		var have: bool = thing["word"] in Save.placed(Look.id)
		var spot := Rect2(30 + (i % 4) * 148, 104 + (i / 4) * 206, 138, 196)
		var button := Ui.button("", 24, spot, choose.bind(thing), Look.color("tile_%d" % (i % 4)))
		button.name = thing["word"]
		button.disabled = not can_have(thing)
		var picture := Ui.picture(Look.picture("deco_" + thing["word"]), Rect2(14, 12, 110, 116))
		picture.modulate.a = 1.0 if can_have(thing) else 0.45
		button.add_child(picture)
		if have:
			button.add_child(Ui.label("✓", 44, Rect2(0, 134, 138, 54)))
		else:
			button.add_child(Ui.picture(Look.picture("reward"), Rect2(28, 142, 40, 40)))
			button.add_child(Ui.label(str(int(thing["cost"])), 32, Rect2(64, 136, 54, 52)))
		shelf.add_child(button)

func choose(thing: Dictionary) -> void:
	if not can_have(thing):
		return
	item = thing
	typed = 0
	mistakes = 0
	waited = 0.0
	empty(shelf)
	card = preload("res://scripts/word_card.gd").new()
	card.setup(thing["word"], Look.picture("deco_" + thing["word"]), true, thing["sounds"])
	desk.add_child(card)
	keyboard = preload("res://scripts/keyboard_view.gd").new()
	keyboard.position = Vector2(260, 506)
	desk.add_child(keyboard)
	Voice.say(["say_type", "word_" + thing["word"]])

func wanted() -> String:
	return item["word"][typed]

func _unhandled_key_input(event: InputEvent) -> void:
	if item.is_empty() or not event.is_pressed() or event.is_echo() or event.unicode == 0:
		return
	var letter := char(event.unicode).to_lower()
	if letter not in Content.LETTERS:
		return
	get_viewport().set_input_as_handled()
	keyboard.flash(letter)
	waited = 0.0
	if letter != wanted():
		mistakes += 1
		if mistakes >= HINT_AFTER_WRONG:
			keyboard.hint(wanted())
		Voice.effect("soft")
		Voice.say([Content.sound_at(item["word"], typed)] if item["sounds"] else ["word_" + item["word"]])
		return
	card.fill(typed)
	keyboard.clear()
	typed += 1
	mistakes = 0
	if typed < card.word.length():
		Voice.say([Content.sound_at(item["word"], typed - 1)] if item["sounds"] and Content.ends_sound(item["word"], typed - 1) else [])
	else:
		place()

func place() -> void:
	var done := item
	Save.place(Look.id, done["word"], int(done["cost"]))
	show_shelf()
	var node: TextureRect = castle.add_decoration(done)
	Ui.bounce(node, 1.6)
	Voice.effect("fanfare")
	Voice.say(["word_" + done["word"]])

func _process(delta: float) -> void:
	if item.is_empty():
		return
	waited += delta
	if waited > HINT_AFTER_SECONDS:
		waited = 0.0
		keyboard.hint(wanted())
		Voice.say(["word_" + item["word"]])
