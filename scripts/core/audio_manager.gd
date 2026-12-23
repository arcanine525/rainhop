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
const MUSIC_STREAM := preload("res://assets/audio/pond_music.wav")

var muted: bool = false
var _unlocked: bool = false
var _players: Dictionary = {}
var _rain_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer


func _ready() -> void:
	# Dedicated pre-bound AudioStreamPlayer per SFX using PLAYBACK_TYPE_STREAM.
	for sfx_name in SFX_STREAMS.keys():
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%s" % sfx_name
		p.stream = SFX_STREAMS[sfx_name]
		p.max_polyphony = 4
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(p)
		_players[sfx_name] = p

	_rain_player = _create_loop_player("AmbientRain", RAIN_STREAM, -14.0, _on_rain_finished)
	_music_player = _create_loop_player("PondMusic", MUSIC_STREAM, -8.5, _on_music_finished)

	# Native desktop/mobile can start ambient + BGM right away; Web unlocks on first gesture.
	if not OS.has_feature("web"):
		unlock_audio()


func _create_loop_player(node_name: String, base_stream: AudioStream, vol_db: float, on_finish: Callable) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.volume_db = vol_db
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	var dup_stream: AudioStream = base_stream.duplicate()
	if dup_stream is AudioStreamWAV and dup_stream.data.size() > 0:
		var wav_stream: AudioStreamWAV = dup_stream
		wav_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav_stream.loop_begin = 0
		wav_stream.loop_end = int(wav_stream.data.size() / 2)
		player.stream = wav_stream
	else:
		player.stream = dup_stream
	player.finished.connect(on_finish)
	add_child(player)
	return player


func _input(event: InputEvent) -> void:
	if _unlocked:
		return
	if (
		(event is InputEventMouseButton and event.pressed)
		or (event is InputEventScreenTouch and event.pressed)
		or (event is InputEventKey and event.pressed)
	):
		unlock_audio()


func _on_rain_finished() -> void:
	if _unlocked and not muted and _rain_player != null and _rain_player.is_inside_tree():
		_rain_player.play()


func _on_music_finished() -> void:
	if _unlocked and not muted and _music_player != null and _music_player.is_inside_tree():
		_music_player.play()


func unlock_audio() -> void:
	_unlocked = true
	if muted:
		return
	if _rain_player != null and _rain_player.is_inside_tree() and not _rain_player.playing:
		_rain_player.play()
	if _music_player != null and _music_player.is_inside_tree() and not _music_player.playing:
		_music_player.play()


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, muted)
	if muted:
		if _rain_player != null and _rain_player.playing:
			_rain_player.stop()
		if _music_player != null and _music_player.playing:
			_music_player.stop()
	elif _unlocked:
		if _rain_player != null and _rain_player.is_inside_tree() and not _rain_player.playing:
			_rain_player.play()
		if _music_player != null and _music_player.is_inside_tree() and not _music_player.playing:
			_music_player.play()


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


func get_music_player() -> AudioStreamPlayer:
	return _music_player
