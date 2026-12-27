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

## Cuts the quiet from both ends and evens out the loudness, so recordings need no editing.
static func tidy(source: AudioStreamWAV) -> AudioStreamWAV:
	if source == null or source.format != AudioStreamWAV.FORMAT_16_BITS:
		return source
	var bytes := source.data
	var frame := 4 if source.stereo else 2
	var peak := 0
	for i in range(0, bytes.size() - 1, 2):
		peak = maxi(peak, absi(bytes.decode_s16(i)))
	if peak < 300:
		return null
	var gate := int(peak * 0.06)
	var first := 0
	while first < bytes.size() - 1 and absi(bytes.decode_s16(first)) < gate:
		first += 2
	var last := bytes.size() - 2
	while last > first and absi(bytes.decode_s16(last)) < gate:
		last -= 2
	var pad := int(source.mix_rate * 0.08) * frame
	first = maxi(0, first - first % frame - pad)
	last = mini(bytes.size(), last - last % frame + frame + pad)
	var cut := bytes.slice(first, last)
	var gain := minf(24000.0 / peak, 8.0)
	for i in range(0, cut.size() - 1, 2):
		cut.encode_s16(i, clampi(int(cut.decode_s16(i) * gain), -32768, 32767))
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = source.mix_rate
	out.stereo = source.stereo
	out.data = cut
	return out
