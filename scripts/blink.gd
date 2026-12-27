extends Timer
## Put inside the hero's picture: she blinks every few seconds, but only while she is standing still.

const SHUT := 0.14

func _ready() -> void:
	one_shot = true
	timeout.connect(blink)
	start(randf_range(2.0, 4.0))

func blink() -> void:
	var hero: TextureRect = get_parent()
	var open := Look.picture("hero_idle")
	var shut := Look.picture("hero_blink")
	if hero.texture == open:
		hero.texture = shut
		start(SHUT)
		return
	if hero.texture == shut:
		hero.texture = open
	start(randf_range(3.0, 6.0))
