class_name Ui
## Small helpers, so every screen shares the same big, soft shapes.

const INK := Color("3B2A20")
const CREAM := Color("FFF8EA")

static func box(fill: Color, radius := 28, border := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.set_border_width_all(width)
	style.border_color = border
	style.set_content_margin_all(12)
	return style

static func label(text: String, size: int, rect: Rect2, font: Font = null) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_override("font", font if font else Look.letter_font)
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", INK)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.position = rect.position
	node.size = rect.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

static func panel(rect: Rect2, fill := CREAM, radius := 28) -> Panel:
	var node := Panel.new()
	node.position = rect.position
	node.size = rect.size
	node.add_theme_stylebox_override("panel", box(fill, radius))
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

static func picture(texture: Texture2D, rect: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.position = rect.position
	node.size = rect.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

static func button(text: String, size: int, rect: Rect2, action: Callable, fill := CREAM, font: Font = null) -> Button:
	var node := Button.new()
	node.text = text
	node.position = rect.position
	node.size = rect.size
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_font_override("font", font if font else Look.letter_font)
	node.add_theme_font_size_override("font_size", size)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		node.add_theme_color_override(state, INK)
	node.add_theme_color_override("font_disabled_color", Color(INK, 0.35))
	node.add_theme_stylebox_override("normal", box(fill))
	node.add_theme_stylebox_override("hover", box(fill.lightened(0.35), 28, INK, 4))
	node.add_theme_stylebox_override("pressed", box(fill.darkened(0.1), 28, INK, 4))
	node.add_theme_stylebox_override("disabled", box(Color(fill, 0.55)))
	node.pressed.connect(Voice.effect.bind("tap"))
	node.pressed.connect(action)
	return node

## Lights up the part of a word being heard, then all of it when the whole word is said.
static func light(parts: Array, place: int) -> void:
	for i in parts.size():
		for node in parts[i]:
			if not is_instance_valid(node):
				continue # the word has left the screen while its sounds were still playing
			var on := place == i or place == parts.size()
			node.add_theme_color_override("font_color", Color("C2571A") if on else INK)
			if on:
				bounce(node, 1.2)

static func bounce(node: Control, amount := 1.15) -> void:
	node.pivot_offset = node.size / 2
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector2.ONE * amount, 0.1)
	tween.tween_property(node, "scale", Vector2.ONE, 0.15)

## Gentle movement for the home screen and celebrations. Nothing here is used beside a question, where it would distract.
static func breathe(node: Control) -> void:
	node.pivot_offset = Vector2(node.size.x / 2, node.size.y)
	var tween := node.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(node, "scale", Vector2(0.995, 1.012), 1.6)
	tween.tween_property(node, "scale", Vector2.ONE, 1.6)

static func fly(node: Control) -> void:
	node.pivot_offset = node.size / 2
	var home := node.position
	var tween := node.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	for move in [[Vector2(7, -9), 0.05], [Vector2(-5, 4), -0.05]]:
		tween.tween_property(node, "position", home + move[0], 2.2)
		tween.parallel().tween_property(node, "rotation", move[1], 2.2)

## A soft light around one place in a picture, given as parts of its width and height.
static func glow(node: Control, place: Vector2) -> void:
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.85, 0.4, 0.75))
	fade.set_color(1, Color(1.0, 0.85, 0.4, 0.0))
	var light := GradientTexture2D.new()
	light.gradient = fade
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	var width := node.size.y * 0.6
	var halo := picture(light, Rect2(node.size * place - Vector2.ONE * width / 2, Vector2.ONE * width))
	halo.name = "Glow"
	node.add_child(halo)
	var tween := halo.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(halo, "modulate:a", 0.45, 1.8)
	tween.tween_property(halo, "modulate:a", 1.0, 1.8)

## Touch somebody and they do something: a swing of the sword if they have one, a jump, a twirl, then a wiggle.
static func playful(node: TextureRect, leap: Texture2D = null, sword: Array[Texture2D] = []) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.gui_input.connect(touched.bind(node, leap, sword))

static func touched(event: InputEvent, node: TextureRect, leap: Texture2D, sword: Array[Texture2D]) -> void:
	if not (event is InputEventMouseButton and event.pressed) or node.has_meta("jumping"):
		return
	var turn: int = node.get_meta("turn", 3 if sword.size() == 4 else 0)
	node.set_meta("turn", (turn + 1) % (4 if sword.size() == 4 else 3))
	Voice.effect("swish" if turn == 3 else "tap")
	match turn:
		0: jump(node, 1, leap)
		1: twirl(node)
		2: wiggle(node)
		3: swing(node, sword)

## Ready, back, swing, back, swing, and hold it high. The pictures share one scale with the standing one, feet in the same place.
static func swing(node: TextureRect, sword: Array[Texture2D]) -> void:
	node.set_meta("jumping", true)
	var art := node.texture.get_size()
	var fit := minf(node.size.x / art.x, node.size.y / art.y)
	var size := sword[0].get_size() * fit
	var pose := picture(sword[0], Rect2(Vector2(node.size.x / 2 - size.x / 2, (node.size.y + art.y * fit) / 2 - size.y), size))
	pose.name = "Sword"
	node.add_child(pose)
	node.self_modulate.a = 0.0
	node.z_index = 1 # the sword passes in front of the paper beside her
	var tween := node.create_tween()
	for step in [[0, 0.25], [1, 0.3], [2, 0.3], [1, 0.25], [2, 0.3], [3, 1.1]]:
		tween.tween_callback(func(): pose.texture = sword[step[0]])
		tween.tween_interval(step[1])
	tween.tween_callback(func():
		pose.queue_free()
		node.self_modulate.a = 1.0
		node.z_index = 0
		node.remove_meta("jumping"))

## Twice round on the spot, like a coin, with a little hop.
static func twirl(node: Control) -> void:
	node.set_meta("jumping", true)
	node.pivot_offset = node.size / 2
	var ground := node.position.y
	var tween := node.create_tween().set_trans(Tween.TRANS_SINE)
	for side in [-1.0, 1.0, -1.0, 1.0]:
		tween.tween_property(node, "scale:x", side, 0.2)
	tween.parallel().tween_property(node, "position:y", ground - 24, 0.1)
	tween.tween_property(node, "position:y", ground, 0.15)
	tween.tween_callback(func(): node.remove_meta("jumping"))

static func wiggle(node: Control) -> void:
	node.set_meta("jumping", true)
	node.pivot_offset = Vector2(node.size.x / 2, node.size.y)
	var tween := node.create_tween().set_trans(Tween.TRANS_SINE)
	for lean in [0.12, -0.12, 0.09, -0.09, 0.0]:
		tween.tween_property(node, "rotation", lean, 0.13)
	tween.tween_callback(func(): node.remove_meta("jumping"))

## A real jump: crouch, spring up, hang, land with a squash. If there is a drawing of the leap, it shows while in the air.
static func jump(node: TextureRect, times := 3, leap: Texture2D = null) -> void:
	if node.has_meta("jumping"):
		return # a second tap mid-air would leave the friend floating
	node.set_meta("jumping", true)
	# The picture is centred in its box, so find where the feet really are: everything squashes towards them.
	var art := node.texture.get_size()
	var fit := minf(node.size.x / art.x, node.size.y / art.y)
	var drawn := art * fit
	var feet := Vector2(node.size.x / 2, (node.size.y + drawn.y) / 2)
	node.pivot_offset = feet
	var ground := node.position.y
	var highest := minf(drawn.y * 0.42, maxf(ground + feet.y - drawn.y * 1.12, 20.0))
	var air: TextureRect = null
	if leap:
		var size := leap.get_size() * fit
		air = picture(leap, Rect2(Vector2(feet.x - size.x / 2, feet.y - size.y), size))
		air.mouse_filter = Control.MOUSE_FILTER_IGNORE
		air.visible = false
		node.add_child(air)
	var show_leap := func(up: bool):
		if air:
			air.visible = up
			node.self_modulate.a = 0.0 if up else 1.0
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector2(1.12, 0.82), 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for i in times:
		var height := highest * (1.0 if i == times - 1 else 0.6)
		var rise := 0.3 if i == times - 1 else 0.23
		var lean := 0.07 if i % 2 == 0 else -0.05
		tween.tween_callback(show_leap.bind(true))
		tween.tween_property(node, "position:y", ground - height, rise).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(node, "scale", Vector2(0.92, 1.1), rise * 0.4)
		tween.parallel().tween_property(node, "scale", Vector2.ONE, rise * 0.6).set_delay(rise * 0.4)
		tween.parallel().tween_property(node, "rotation", lean, rise)
		tween.tween_property(node, "position:y", ground, rise * 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(node, "scale", Vector2(0.95, 1.07), rise * 0.9)
		tween.parallel().tween_property(node, "rotation", 0.0, rise * 0.9)
		tween.tween_callback(show_leap.bind(false))
		tween.tween_property(node, "scale", Vector2(1.16, 0.8), 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func():
		if air:
			air.queue_free()
		node.remove_meta("jumping"))
