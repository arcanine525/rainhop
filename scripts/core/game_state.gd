class_name RainhopState
extends RefCounted

enum GameState {
	READY,
	PLAYING,
	PAUSED,
	GAME_OVER,
}

enum FrogState {
	IDLE_ON_PAD,
	AIMING,
	AIRBORNE,
	FALLING_WATER,
	SUNK,
}

enum LossReason {
	NONE,
	FELL_IN_WATER,
	PAD_SUNK,
}

var game_state: GameState = GameState.READY
var frog_state: FrogState = FrogState.IDLE_ON_PAD
var loss_reason: LossReason = LossReason.NONE
var _state_before_pause: GameState = GameState.READY


func reset() -> void:
	game_state = GameState.READY
	frog_state = FrogState.IDLE_ON_PAD
	loss_reason = LossReason.NONE
	_state_before_pause = GameState.READY


func can_start_aim() -> bool:
	return (
		(game_state == GameState.READY or game_state == GameState.PLAYING)
		and frog_state == FrogState.IDLE_ON_PAD
	)


func begin_aim() -> bool:
	if not can_start_aim():
		return false
	frog_state = FrogState.AIMING
	return true


func cancel_aim() -> bool:
	if frog_state != FrogState.AIMING:
		return false
	frog_state = FrogState.IDLE_ON_PAD
	return true


func launch() -> bool:
	if frog_state != FrogState.AIMING:
		return false
	if game_state != GameState.READY and game_state != GameState.PLAYING:
		return false
	if game_state == GameState.READY:
		game_state = GameState.PLAYING
	frog_state = FrogState.AIRBORNE
	return true


func land_on_pad() -> bool:
	if game_state != GameState.PLAYING or frog_state != FrogState.AIRBORNE:
		return false
	frog_state = FrogState.IDLE_ON_PAD
	return true


func trigger_water_loss() -> bool:
	if game_state == GameState.GAME_OVER or frog_state != FrogState.AIRBORNE:
		return false
	frog_state = FrogState.FALLING_WATER
	loss_reason = LossReason.FELL_IN_WATER
	game_state = GameState.GAME_OVER
	return true


func trigger_sink_loss() -> bool:
	if game_state != GameState.PLAYING:
		return false
	if frog_state != FrogState.IDLE_ON_PAD and frog_state != FrogState.AIMING:
		return false
	frog_state = FrogState.SUNK
	loss_reason = LossReason.PAD_SUNK
	game_state = GameState.GAME_OVER
	return true


func pause() -> bool:
	if game_state != GameState.READY and game_state != GameState.PLAYING:
		return false
	_state_before_pause = game_state
	if frog_state == FrogState.AIMING:
		frog_state = FrogState.IDLE_ON_PAD
	game_state = GameState.PAUSED
	return true


func resume() -> bool:
	if game_state != GameState.PAUSED:
		return false
	game_state = _state_before_pause
	return true
