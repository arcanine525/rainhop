extends SceneTree

const GameConfigScript := preload("res://scripts/core/game_config.gd")
const RainhopStateScript := preload("res://scripts/core/game_state.gd")

var _failures: int = 0


func _init() -> void:
	print("Running Rainhop core sanity tests...")
	_test_game_config_invariants()
	_test_state_machine_guards()

	if _failures > 0:
		printerr("FAILED: %d assertion(s) failed." % _failures)
		quit(1)
	else:
		print("PASS: All Rainhop core sanity tests passed.")
		quit(0)


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("  [FAIL] %s" % msg)
	else:
		print("  [OK] %s" % msg)


func _test_game_config_invariants() -> void:
	_assert_true(
		GameConfigScript.VIEWPORT_WIDTH == 540.0 and GameConfigScript.VIEWPORT_HEIGHT == 960.0,
		"Viewport logic size locked at 540x960"
	)
	_assert_true(
		GameConfigScript.GRAVITY > 0.0 and GameConfigScript.FIXED_DT > 0.0,
		"Positive fixed-step physics parameters"
	)
	_assert_true(
		GameConfigScript.DRAG_MIN_PX > 0.0 and GameConfigScript.DRAG_MIN_PX < GameConfigScript.DRAG_MAX_PX,
		"Drag dead-zone strictly less than max drag"
	)
	_assert_true(
		GameConfigScript.LAUNCH_ANGLE_MIN_DEG < GameConfigScript.LAUNCH_ANGLE_MAX_DEG,
		"Valid launch angle range"
	)
	_assert_true(
		GameConfigScript.RATIO_PERFECT < GameConfigScript.RATIO_NORMAL
		and GameConfigScript.RATIO_NORMAL < GameConfigScript.RATIO_EDGE_SAVE,
		"Landing zone thresholds strictly ordered (Perfect < Normal < Edge)"
	)
	_assert_true(
		GameConfigScript.SINK_DURATION_BASE >= 2.5 and GameConfigScript.SINK_DURATION_BASE <= 3.5,
		"Sink duration hypothesis within 2.5-3.5s band"
	)
	_assert_true(
		GameConfigScript.FIREFLIES_PERFECT_BONUS == 1 and GameConfigScript.FIREFLIES_FAR_PAD_PICKUP == 2,
		"Locked firefly reward values (+1 Perfect, +2 Far Pad)"
	)


func _test_state_machine_guards() -> void:
	var sm = RainhopStateScript.new()

	_assert_true(sm.game_state == RainhopStateScript.GameState.READY, "Starts in READY")
	_assert_true(sm.frog_state == RainhopStateScript.FrogState.IDLE_ON_PAD, "Starts IDLE_ON_PAD")
	_assert_true(not sm.launch(), "Cannot launch without aiming first")
	_assert_true(sm.begin_aim(), "Can enter AIMING from READY")
	_assert_true(sm.cancel_aim(), "Can cancel AIMING back to IDLE_ON_PAD")
	_assert_true(sm.begin_aim() and sm.launch(), "Launch transitions READY -> PLAYING & AIRBORNE")
	_assert_true(sm.game_state == RainhopStateScript.GameState.PLAYING, "Now PLAYING after first jump")
	_assert_true(not sm.begin_aim(), "Cannot aim while AIRBORNE")
	_assert_true(not sm.launch(), "Cannot double-launch while AIRBORNE")

	_assert_true(sm.land_on_pad(), "Can land back on pad from AIRBORNE")
	_assert_true(sm.begin_aim() and sm.pause(), "Pausing cancels active aim safely")
	_assert_true(sm.frog_state == RainhopStateScript.FrogState.IDLE_ON_PAD, "Aim cleared on pause")
	_assert_true(not sm.launch(), "Cannot launch while PAUSED")
	_assert_true(sm.resume(), "Can resume back to PLAYING")

	_assert_true(sm.trigger_sink_loss(), "Sink triggers GAME_OVER while standing on pad")
	_assert_true(sm.game_state == RainhopStateScript.GameState.GAME_OVER, "Game is GAME_OVER")
	_assert_true(sm.loss_reason == RainhopStateScript.LossReason.PAD_SUNK, "Loss reason recorded as PAD_SUNK")
	_assert_true(not sm.begin_aim() and not sm.launch(), "No input accepted after GAME_OVER")

	sm.reset()
	_assert_true(
		sm.game_state == RainhopStateScript.GameState.READY
		and sm.frog_state == RainhopStateScript.FrogState.IDLE_ON_PAD
		and sm.loss_reason == RainhopStateScript.LossReason.NONE,
		"Reset restores clean initial state"
	)
