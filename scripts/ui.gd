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
	node.pressed.connect(action)
	return node

static func bounce(node: Control, amount := 1.15) -> void:
	node.pivot_offset = node.size / 2
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector2.ONE * amount, 0.1)
	tween.tween_property(node, "scale", Vector2.ONE, 0.15)
