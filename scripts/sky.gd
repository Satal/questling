extends Control
## Clouds that drift slowly behind the castle on the home screen. The theme's `home_front` is `home` with its sky cut away.

## Which cloud, how high (part of the screen), how wide (part of the screen), and screens crossed each second.
const CLOUDS := [[1, 0.09, 0.30, 0.0050], [2, 0.31, 0.18, 0.0032], [1, 0.22, 0.22, 0.0040], [2, 0.05, 0.15, 0.0028]]
var clouds: Array[TextureRect] = []
var places: Array[float] = [0.08, 0.36, 0.66, 0.86]
var front := TextureRect.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	for cloud in CLOUDS:
		var node := Ui.picture(null, Rect2())
		clouds.append(node)
		add_child(node)
	front.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	front.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(front)
	front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func show_for(scene: String) -> void:
	visible = scene == "home" and Look.has_picture("home_front") and Look.has_picture("cloud_1") and Look.has_picture("cloud_2")
	if visible:
		front.texture = Look.picture("home_front")
		for i in clouds.size():
			clouds[i].texture = Look.picture("cloud_%d" % CLOUDS[i][0])
		drift(0.0)

func drift(seconds: float) -> void:
	for i in clouds.size():
		var width: float = CLOUDS[i][2]
		places[i] += CLOUDS[i][3] * seconds
		if places[i] > 1.0:
			places[i] = -width
		var picture := clouds[i].texture.get_size()
		clouds[i].size = Vector2(size.x * width, size.x * width * picture.y / picture.x)
		clouds[i].position = Vector2(size.x * places[i], size.y * CLOUDS[i][1])

func _process(delta: float) -> void:
	if visible:
		drift(delta)
