class_name AudioManager
extends Node

const SFX_STREAMS := {
	"charge": preload("res://assets/audio/charge.wav"),
	"charge_tick": preload("res://assets/audio/charge_tick.wav"),
	"jump": preload("res://assets/audio/jump.wav"),
	"land_normal": preload("res://assets/audio/land_normal.wav"),
	"land_perfect": preload("res://assets/audio/land_perfect.wav"),
	"land_edge": preload("res://assets/audio/land_edge.wav"),
	"firefly_pickup": preload("res://assets/audio/firefly_pickup.wav"),
	"sink_warn": preload("res://assets/audio/sink_warn.wav"),
	"splash_lose": preload("res://assets/audio/splash_lose.wav"),
	"ui_click": preload("res://assets/audio/ui_click.wav"),
	"new_record": preload("res://assets/audio/new_record.wav"),
}

const RAIN_STREAM := preload("res://assets/audio/rain_ambient.wav")

var muted: bool = false
var _unlocked: bool = false
var _players: Dictionary = {}
var _rain_player: AudioStreamPlayer


func _ready() -> void:
	# Dedicated pre-bound AudioStreamPlayer per SFX using PLAYBACK_TYPE_STREAM.
	# Avoids Godot 4.3 Web single-thread PLAYBACK_TYPE_SAMPLE silent/bus bugs and supports clean polyphony.
	for sfx_name in SFX_STREAMS.keys():
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%s" % sfx_name
		p.stream = SFX_STREAMS[sfx_name]
		p.max_polyphony = 4
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(p)
		_players[sfx_name] = p

	_rain_player = AudioStreamPlayer.new()
	_rain_player.name = "AmbientRain"
	_rain_player.volume_db = -10.5
	_rain_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	if RAIN_STREAM is AudioStreamWAV and RAIN_STREAM.data.size() > 0:
		RAIN_STREAM.loop_mode = AudioStreamWAV.LOOP_FORWARD
		RAIN_STREAM.loop_begin = 0
		RAIN_STREAM.loop_end = int(RAIN_STREAM.data.size() / 2)
	_rain_player.stream = RAIN_STREAM
	_rain_player.finished.connect(_on_rain_finished)
	add_child(_rain_player)

	# Native desktop/mobile can start ambient right away; Web waits for first pointer/touch gesture.
	if not OS.has_feature("web"):
		unlock_audio()


func _on_rain_finished() -> void:
	# Ironclad loop fallback in case a browser ignores AudioStreamWAV loop flags
	if _unlocked and not muted and _rain_player != null and _rain_player.is_inside_tree():
		_rain_player.play()


func unlock_audio() -> void:
	_unlocked = true
	if not muted and _rain_player != null and _rain_player.is_inside_tree() and not _rain_player.playing:
		_rain_player.play()


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, muted)
	if muted:
		if _rain_player != null and _rain_player.playing:
			_rain_player.stop()
	elif _unlocked and _rain_player != null and _rain_player.is_inside_tree() and not _rain_player.playing:
		_rain_player.play()


func play_sfx(sfx_name: String, volume_db: float = -2.0, pitch_scale: float = 1.0) -> void:
	if muted:
		return
	if not _unlocked:
		unlock_audio()
	if not _players.has(sfx_name):
		return
	var player: AudioStreamPlayer = _players[sfx_name]
	if not player.is_inside_tree():
		return
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()


func get_player(sfx_name: String) -> AudioStreamPlayer:
	return _players.get(sfx_name, null)
