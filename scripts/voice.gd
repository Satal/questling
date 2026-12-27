extends Node
## Plays a grown-up's recording when there is one, and the built-in computer voice when there isn't.

var folder := "user://recordings"
var speaker := AudioStreamPlayer.new()
var effects := AudioStreamPlayer.new()
var queue: Array[String] = []
var last_played := ""

func _ready() -> void:
	add_child(speaker)
	add_child(effects)
	effects.volume_db = -10.0
	speaker.finished.connect(_next)

func recording_path(key: String) -> String:
	return "%s/%s.wav" % [folder, key]

func has_recording(key: String) -> bool:
	return FileAccess.file_exists(recording_path(key))

func stream_for(key: String) -> AudioStream:
	if has_recording(key):
		return AudioStreamWAV.load_from_file(recording_path(key))
	var built_in := "res://assets/audio/%s.wav" % key
	return load(built_in) if ResourceLoader.exists(built_in) else null

func say(keys: Array) -> void:
	queue.assign(keys)
	_next()

func _next() -> void:
	if queue.is_empty():
		return
	last_played = queue.pop_front()
	var stream := stream_for(last_played)
	if stream == null:
		_next()
		return
	speaker.stream = stream
	speaker.play()

func effect(key: String) -> void:
	effects.stream = load("res://assets/audio/%s.wav" % key)
	effects.play()

func stop() -> void:
	queue.clear()
	speaker.stop()

const WINDOW := 0.01 # seconds
const BRIDGE := 0.45 # a pause shorter than this can be part of one word or phrase
const BUTTON := 0.25 # the click of the Record button can only be this close to either end
const CLICK := 0.06 # and it is never longer than this

## Cuts everything before and after the voice, including the button's own click, and evens out the
## loudness, so recordings need no editing. Returns null when nobody spoke.
static func tidy(source: AudioStreamWAV) -> AudioStreamWAV:
	if source == null or source.format != AudioStreamWAV.FORMAT_16_BITS:
		return source
	var bytes := source.data
	var frame := 4 if source.stereo else 2
	var step := int(source.mix_rate * WINDOW) * frame
	var loud: Array[float] = []
	for start in range(0, bytes.size() - step + 1, step):
		var total := 0.0
		for i in range(start, start + step, 2):
			total += pow(bytes.decode_s16(i), 2)
		loud.append(sqrt(total / (step / 2.0)))
	if loud.is_empty() or loud.max() < 100.0:
		return null
	var ordered := loud.duplicate()
	ordered.sort()
	var room: float = ordered[ordered.size() / 5]
	var gate := clampf(room * 2.0, loud.max() * 0.015, loud.max() * 0.25)

	# Stretches of sound, leaving out button clicks.
	var runs: Array[Vector2i] = []
	for i in loud.size():
		if loud[i] < gate:
			continue
		if runs and i - runs[-1].y <= 3:
			runs[-1].y = i
		else:
			runs.append(Vector2i(i, i))
	var near_end := int(BUTTON / WINDOW)
	var spoken := runs.filter(func(run: Vector2i) -> bool:
		var short := (run.y - run.x + 1) * WINDOW <= CLICK
		return not (short and (run.y < near_end or run.x >= loud.size() - near_end)))
	if spoken.is_empty():
		spoken = runs

	# Grow outwards from the loudest stretch, across the short pauses inside words and phrases.
	var main := 0
	var best := 0.0
	for r in spoken.size():
		var energy := 0.0
		for i in range(spoken[r].x, spoken[r].y + 1):
			energy += loud[i] * loud[i]
		if energy > best:
			best = energy
			main = r
	var first := main
	while first > 0 and (spoken[first].x - spoken[first - 1].y) * WINDOW < BRIDGE:
		first -= 1
	var last := main
	while last < spoken.size() - 1 and (spoken[last + 1].x - spoken[last].y) * WINDOW < BRIDGE:
		last += 1
	var from: int = maxi(0, spoken[first].x - 4) * step
	var to: int = mini(loud.size(), spoken[last].y + 9) * step
	var cut := bytes.slice(from, to)

	var peak := 1
	for i in range(0, cut.size() - 1, 2):
		peak = maxi(peak, absi(cut.decode_s16(i)))
	var gain := minf(24000.0 / peak, 8.0)
	var fade_in := int(source.mix_rate * 0.01) * frame
	var fade_out := int(source.mix_rate * 0.04) * frame
	for i in range(0, cut.size() - 1, 2):
		var fade := minf(1.0, minf(float(i) / fade_in, float(cut.size() - i) / fade_out))
		cut.encode_s16(i, clampi(int(cut.decode_s16(i) * gain * fade), -32768, 32767))
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = source.mix_rate
	out.stereo = source.stereo
	out.data = cut
	return out
