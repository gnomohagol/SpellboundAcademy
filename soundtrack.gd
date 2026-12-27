extends Node
# The overworld and the Academy stay quiet. A region keeps its place across
# conversations, puzzles and battles. Only the current region is loaded.
const TRACKS = [
	"forest", "tower", "glacier", "volcano", "castle",
	"temple", "sky", "desert", "mushroom", "clockwork",
]
const AMBIENT_DB = -11.0
const SPEECH_DB = -28.0
const SILENT_DB = -55.0

var enabled = true
var region = -1
var player = AudioStreamPlayer.new()
var game
var _hold = 0.0

func setup(academy):
	game = academy
	player.volume_db = SILENT_DB
	# Web's sample backend does not support all stream controls.
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(player)
	set_process(false)

func play_region(zone: int):
	if zone < 0 or zone >= TRACKS.size():
		stop_music()
		return
	if region == zone and player.playing: return
	region = zone
	if not enabled: return
	var stream = load("res://music/%s.ogg" % TRACKS[zone]) as AudioStreamOggVorbis
	if not stream:
		stop_music()
		return
	stream.loop = true
	player.stream = stream
	player.volume_db = SILENT_DB
	player.play()
	set_process(true)

func _silence():
	player.stop()
	player.stream = null
	_hold = 0.0
	set_process(false)

func stop_music():
	region = -1
	_silence()

func toggle() -> bool:
	enabled = not enabled
	if not enabled: _silence()
	elif region >= 0: play_region(region)
	return enabled

func _process(delta):
	if game.forest.sound.playing or game.voice.playing or game.student.playing:
		_hold = 0.35
	else:
		_hold = maxf(0.0, _hold-delta)
	var target = SPEECH_DB if _hold > 0 else AMBIENT_DB
	if OS.has_feature("web"): target -= 7.0 # Compensate for WebBoost on streamed music.
	# Duck promptly for each dictation, return gently between sentences.
	var speed = 180.0 if target < player.volume_db else 29.0
	player.volume_db = move_toward(player.volume_db, target, delta*speed)
