extends Control
## Once every friend has been met, she can choose who waits at the end of her quests, or leave it as a surprise.

signal closed

func _ready() -> void:
	name = "Visit"
	add_child(Ui.panel(Rect2(90, 20, 1100, 684)))
	add_child(Ui.label("Who shall we visit?", 48, Rect2(90, 24, 1100, 76)))
	add_child(Ui.button("Back", 26, Rect2(110, 34, 120, 60), func(): closed.emit(), Look.color("accent")))
	var chosen: String = Save.data["visiting"].get(Look.id, "")
	var choices: Array = Save.friends_met(Look.id) + [""]
	for i in choices.size():
		var spot := Rect2(118 + (i % 5) * 210, 108 + (i / 5) * 198, 200, 188)
		var tile := Ui.button("" if choices[i] else "?", 80, spot, choose.bind(choices[i]), Look.color("tile_2" if choices[i] == chosen else "tile_%d" % [i % 2]))
		tile.name = choices[i] if choices[i] else "Surprise"
		if choices[i]:
			tile.add_child(Ui.picture(Look.picture("friend_" + choices[i]), Rect2(20, 14, 160, 160)))
		add_child(tile)
	Voice.say(["say_visit"])

func choose(friend: String) -> void:
	Save.visit(Look.id, friend)
	closed.emit()
