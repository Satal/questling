extends Control
## The hero's home: the castle, everything she has added to it, and the friends who live there.

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not Look.has_picture("home"):
		add_child(Ui.picture(Look.picture("goal"), Rect2(730, 130, 530, 470)))
	for item in Look.decorations():
		if item["word"] in Save.placed(Look.id):
			add_decoration(item)
	var hero := Ui.picture(Look.picture("hero_idle"), Rect2(640, 400, 200, 300))
	hero.name = "Hero"
	hero.add_child(preload("res://scripts/blink.gd").new())
	add_child(hero)
	Ui.breathe(hero)
	var met: Array = Save.friends_met(Look.id)
	for i in met.size():
		var row := i / 6
		hop_when_clicked(met[i], "friend_" + met[i], Rect2(30 + (i % 6) * 102 + row * 40, 534 + row * 76, 94, 112))

func add_decoration(item: Dictionary) -> TextureRect:
	var spot: Array = item["spot"]
	var node := hop_when_clicked(item["word"], "deco_" + item["word"], Rect2(spot[0], spot[1], spot[2], spot[3]))
	if item.get("flies", false):
		Ui.fly(node)
	if item.has("glow"):
		Ui.glow(node, Vector2(item["glow"][0], item["glow"][1]))
	return node

func hop_when_clicked(title: String, picture: String, spot: Rect2) -> TextureRect:
	var node := Ui.picture(Look.picture(picture), spot)
	node.name = title
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			if picture.begins_with("friend_"):
				Ui.jump(node, 1, Look.leap(title))
			else:
				Ui.bounce(node, 1.3)
			Voice.effect("chime"))
	add_child(node)
	return node
