extends Node
## Plays a grown-up's recording when there is one, then a stand-in made on this computer, then the built-in computer voice.

signal started(place: int) # which of the things to say is being heard now, counting from 0

var folder := "user://recordings"
var made_folder := "user://generated" # lines made elsewhere, for example by a voice model. Optional.
var speaker := AudioStreamPlayer.new()
var effects := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()
var pause := Timer.new()
var queue: Array[String] = []
var last_played := ""
var tune := "" # the music this screen asks for
var playing_tune := ""
var places := {} # where each tune had got to, so it carries on rather than starting again
var effect_until := 0
var place := -1
var gap := 0.0 # quiet between one thing and the next

const MUSIC := -14.0 # decibels: well under the voice
const MUSIC_UNDER_VOICE := -24.0
const SILENT := -50.0
const FADE := 60.0 # decibels a second
const CLEAR := 0.45 # how much of a short effect is heard before the voice may start

func _ready() -> void:
	add_child(speaker)
	add_child(effects)
	add_child(music)
	add_child(pause)
	pause.one_shot = true
	pause.timeout.connect(_play)
	music.volume_db = SILENT
	effects.volume_db = -10.0
	speaker.finished.connect(_next)

func recording_path(key: String) -> String:
	return "%s/%s.wav" % [folder, key]

func has_recording(key: String) -> bool:
	return FileAccess.file_exists(recording_path(key))

func has_stand_in(key: String) -> bool:
	return FileAccess.file_exists("%s/%s.wav" % [made_folder, key])

func stream_for(key: String) -> AudioStream:
	if has_recording(key):
		return AudioStreamWAV.load_from_file(recording_path(key))
	if has_stand_in(key):
		return AudioStreamWAV.load_from_file("%s/%s.wav" % [made_folder, key])
	var built_in := "res://assets/audio/%s.wav" % key
	return load(built_in) if ResourceLoader.exists(built_in) else null

func say(keys: Array, quiet_between := 0.0) -> void:
	pause.stop()
	queue.assign(keys)
	place = -1
	gap = quiet_between
	_next()

func _play() -> void:
	speaker.play()
	started.emit(place)

func _next() -> void:
	if queue.is_empty():
		return
	last_played = queue.pop_front()
	place += 1
	var stream := stream_for(last_played)
	if stream == null:
		_next()
		return
	speaker.stream = stream
	# A sound effect never covers a letter or a word.
	var wait := maxf((effect_until - Time.get_ticks_msec()) / 1000.0, gap if place > 0 else 0.0)
	if wait > 0.0:
		pause.start(wait)
	else:
		_play()

func effect(key: String) -> void:
	if not Save.data["effects"]:
		return
	effects.stream = load("res://assets/audio/%s.wav" % key)
	effects.play()
	var length := effects.stream.get_length()
	effect_until = Time.get_ticks_msec() + int(1000 * (length if key == "finished" else minf(length, CLEAR)))

func stop() -> void:
	queue.clear()
	pause.stop()
	speaker.stop()

func talking() -> bool:
	return speaker.playing or not pause.is_stopped() or not queue.is_empty()

const BREATH := 0.35 # seconds of quiet after the last word, so its ending is heard before anything else is said

## Comes back once everything has been said. Recordings can be any length, so nothing should guess how long they take.
## The quiet has to be unbroken, as the player also looks idle for a moment between one sound and the next.
func quiet(breath := BREATH) -> void:
	var still := 0.0
	while talking() or still < breath:
		still = 0.0 if talking() else still + get_process_delta_time()
		await get_tree().process_frame

## A theme can bring its own `music_home.ogg` and `music_decorate.ogg`. An empty name means quiet.
func music_for(key: String) -> AudioStream:
	for file in ["res://themes/%s/music_%s.ogg" % [Look.id, key], "res://assets/audio/music_%s.ogg" % key]:
		if key and ResourceLoader.exists(file):
			return load(file)
	return null

## Fades between tunes, and dips under the voice. There is never music during a quest: she is listening for sounds.
func _process(delta: float) -> void:
	var wanted := tune if Save.data["music"] else ""
	if playing_tune != wanted:
		music.volume_db = move_toward(music.volume_db, SILENT, FADE * 2 * delta)
		if music.volume_db > SILENT and music.playing:
			return
		if playing_tune:
			places[playing_tune] = music.get_playback_position()
		music.stop()
		playing_tune = wanted
		music.stream = music_for(wanted)
		if music.stream:
			music.stream.loop = true
			music.volume_db = SILENT
			music.play(places.get(wanted, 0.0))
	elif music.playing:
		music.volume_db = move_toward(music.volume_db, MUSIC_UNDER_VOICE if talking() else MUSIC, FADE * delta)

const WINDOW := 0.01 # seconds
const BRIDGE := 0.45 # a pause shorter than this can be part of one word or phrase
const BUTTON := 0.25 # the click of the Record button can only be this close to either end
const CLICK := 0.06 # and it is never longer than this

## Takes out anything lower than a voice, such as the slow swing of a microphone settling down.
static func without_rumble(bytes: PackedByteArray, channels: int, rate: int) -> PackedByteArray:
	var out := bytes.duplicate()
	var keep := 1.0 / (1.0 + TAU * 50.0 / rate)
	for channel in channels:
		var before := float(bytes.decode_s16(channel * 2)) if bytes.size() >= channels * 2 else 0.0
		var level := 0.0
		for i in range(channel * 2, bytes.size() - 1, channels * 2):
			var now := float(bytes.decode_s16(i))
			level = keep * (level + now - before)
			before = now
			out.encode_s16(i, clampi(roundi(level), -32768, 32767))
	return out

## Cuts everything before and after the voice, including the button's own click, and evens out the
## loudness, so recordings need no editing. Returns null when nobody spoke.
static func tidy(source: AudioStreamWAV) -> AudioStreamWAV:
	if source == null or source.format != AudioStreamWAV.FORMAT_16_BITS:
		return source
	var frame := 4 if source.stereo else 2
	var bytes := without_rumble(source.data, 2 if source.stereo else 1, source.mix_rate)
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
