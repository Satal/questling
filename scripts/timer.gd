extends Control
## How long is left to play: a red circle that slowly empties, with the minutes and seconds underneath. It changes once a
## second, without a sound or a flash, and a quest is never cut short when it runs out.

const RED := Color("D9362B")
const SIZE := Vector2(84, 104)
const MIDDLE := Vector2(42, 38)
const RADIUS := 33.0

var shown := -1 # whole seconds, so it is only redrawn when they change
var full := 0.0
var digits: Label

func _ready() -> void:
	name = "Timer"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	digits = Ui.label("", 23, Rect2(0, 60, 84, 61)) # made here, once the font has loaded
	add_child(digits)

func show_time(left: float, total: float) -> void:
	var now := ceili(left)
	if now == shown and total == full:
		return
	shown = now
	full = total
	digits.text = words(now)
	queue_redraw()

static func words(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]

func part_left() -> float:
	return clampf(shown / full, 0.0, 1.0) if full > 0.0 else 0.0

func _draw() -> void:
	draw_circle(MIDDLE, RADIUS + 5, Ui.INK, true, -1.0, true)
	draw_circle(MIDDLE, RADIUS + 2, Ui.CREAM, true, -1.0, true)
	var part := part_left()
	if part >= 1.0:
		draw_circle(MIDDLE, RADIUS, RED, true, -1.0, true)
	elif part > 0.0:
		# The empty part grows the way a clock's hand turns, starting from the top.
		var wedge := PackedVector2Array([MIDDLE])
		var points := maxi(2, ceili(64 * part))
		for i in points + 1:
			wedge.append(MIDDLE + Vector2.UP.rotated(TAU * (1.0 - part + part * i / points)) * RADIUS)
		draw_colored_polygon(wedge, RED)
	draw_style_box(Ui.box(Ui.CREAM, 12), Rect2(0, 77, 84, 27))
