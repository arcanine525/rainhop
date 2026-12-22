class_name AudioManager
extends Node

const SFX_STREAMS := {
	"charge": preload("res://assets/audio/charge.wav"),
	"jump": preload("res://assets/audio/jump.wav"),
	"land_normal": preload("res://assets/audio/land_normal.wav"),
	"land_perfect": preload("res://assets/audio/land_perfect.wav"),
	"land_edge": preload("res://assets/audio/land_edge.wav"),
	"firefly_pickup": preload("res://assets/audio/firefly_pickup.wav"),
	"sink_warn": preload("res://assets/audio/sink_warn.wav"),
	"splash_lose": preload("res://assets/audio/splash_lose.wav"),
}

const RAIN_STREAM := preload("res://assets/audio/rain_ambient.wav")

var muted: bool = false
var _unlocked: bool = false
var _sfx_players: Array = []
var _next_player_idx: int = 0
var _rain_player: AudioStreamPlayer


func _ready() -> void:
	# Pool of 6 AudioStreamPlayers (Sample playback mode on Web single-thread avoids crackle)
	for _i in range(6):
		var p := AudioStreamPlayer.new()
		if OS.has_feature("web"):
			p.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE
		add_child(p)
		_sfx_players.append(p)

	_rain_player = AudioStreamPlayer.new()
	_rain_player.volume_db = -14.0
	if RAIN_STREAM is AudioStreamWAV:
		RAIN_STREAM.loop_mode = AudioStreamWAV.LOOP_FORWARD
		RAIN_STREAM.loop_begin = 0
		# 16-bit mono WAV: sample count = byte_size / 2
		RAIN_STREAM.loop_end = RAIN_STREAM.data.size() / 2
	_rain_player.stream = RAIN_STREAM
	add_child(_rain_player)

	# On native desktop/mobile, start ambient right away if unmuted; on Web wait for first user gesture.
	if not OS.has_feature("web"):
		unlock_audio()


func unlock_audio() -> void:
	if _unlocked:
		return
	_unlocked = true
	if not muted and not _rain_player.playing:
		_rain_player.play()


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, muted)
	if muted:
		if _rain_player != null and _rain_player.playing:
			_rain_player.stop()
	elif _unlocked and _rain_player != null and not _rain_player.playing:
		_rain_player.play()


func play_sfx(sfx_name: String, volume_db: float = -4.0, pitch_scale: float = 1.0) -> void:
	if muted:
		return
	if not _unlocked:
		unlock_audio()
	if not SFX_STREAMS.has(sfx_name) or _sfx_players.is_empty():
		return
	var player: AudioStreamPlayer = _sfx_players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _sfx_players.size()
	player.stop()
	player.stream = SFX_STREAMS[sfx_name]
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()
