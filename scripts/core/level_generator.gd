class_name LevelGenerator
extends RefCounted

const GameConfigScript := preload("res://scripts/core/game_config.gd")
const BallisticsScript := preload("res://scripts/core/ballistics.gd")

var rng := RandomNumberGenerator.new()
var _next_pad_id: int = 0
var _step_index: int = 0
var _start_x: float = 140.0
var _anchor_pos: Vector2 = Vector2(140.0, 560.0)
var _last_branch_step: int = -99


func reset(seed_value: int = 0, start_pos: Vector2 = Vector2(140.0, 560.0)) -> Dictionary:
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()

	_next_pad_id = 0
	_step_index = 0
	_start_x = start_pos.x
	_anchor_pos = start_pos
	_last_branch_step = -99

	return _make_pad_spec(
		start_pos,
		GameConfigScript.PAD_WIDTH_START,
		true,
		false,
		GameConfigScript.SINK_DURATION_BASE,
		false
	)


func get_anchor_x() -> float:
	return _anchor_pos.x


## Generates the next segment (either 1 regular pad, or a diamond safe/risky branch of 3 pads
## followed by updating the anchor to the converged end). Every pad is validated via Ballistics.can_reach_pad.
func generate_next_segment() -> Array:
	_step_index += 1

	# Safe onboarding: Steps 1 and 2 are always simple, wide, close single pads.
	if _step_index <= 2:
		return [_generate_opening_pad()]

	# Offer a Safe vs Risky (+2 firefly) branch every 2-3 segments after onboarding.
	var can_branch: bool = (_step_index - _last_branch_step) >= 2
	var wants_branch: bool = can_branch and (
		(_step_index == 3) or (rng.randf() < 0.55)
	)
	if wants_branch:
		var branched: Array = _try_generate_branch_segment()
		if not branched.is_empty():
			_last_branch_step = _step_index
			return branched

	return [_generate_single_pad()]


func _compute_sink_duration(pad_x: float) -> float:
	var dist_m: float = maxf(0.0, (pad_x - _start_x) / GameConfigScript.PIXELS_PER_METER)
	# Gentle, fair tightening from 3.0s down toward 2.35s over 70m (never below SINK_DURATION_MIN 2.2s)
	var tighten: float = clampf(dist_m / 70.0, 0.0, 1.0) * 0.65
	return maxf(GameConfigScript.SINK_DURATION_BASE - tighten, GameConfigScript.SINK_DURATION_MIN)


func _generate_opening_pad() -> Dictionary:
	var dx: float = rng.randf_range(155.0, 185.0)
	var dy: float = rng.randf_range(-40.0, 20.0)
	var target := Vector2(
		_anchor_pos.x + dx,
		clampf(_anchor_pos.y + dy, 460.0, 580.0)
	)
	var width: float = GameConfigScript.PAD_WIDTH_SAFE + 10.0
	if not BallisticsScript.can_reach_pad(_anchor_pos, target.x, target.y, width, 0.25, 0.78)["reachable"]:
		target = Vector2(_anchor_pos.x + 170.0, 530.0)
	_anchor_pos = target
	return _make_pad_spec(target, width, false, false, GameConfigScript.SINK_DURATION_BASE, false)


func _generate_single_pad() -> Dictionary:
	var width: float = rng.randf_range(GameConfigScript.PAD_WIDTH_SAFE - 10.0, GameConfigScript.PAD_WIDTH_SAFE + 8.0)
	for _attempt in range(16):
		var dx: float = rng.randf_range(165.0, 245.0)
		var dy: float = rng.randf_range(-95.0, 95.0)
		var candidate := Vector2(
			_anchor_pos.x + dx,
			clampf(_anchor_pos.y + dy, GameConfigScript.PAD_Y_MIN + 20.0, GameConfigScript.PAD_Y_MAX - 10.0)
		)
		var check: Dictionary = BallisticsScript.can_reach_pad(_anchor_pos, candidate.x, candidate.y, width, 0.28, 0.84)
		if check["reachable"]:
			_anchor_pos = candidate
			return _make_pad_spec(candidate, width, false, false, _compute_sink_duration(candidate.x), false)

	# Guaranteed deterministic fallback
	var fallback := Vector2(_anchor_pos.x + 185.0, clampf(_anchor_pos.y - 20.0, 420.0, 560.0))
	_anchor_pos = fallback
	return _make_pad_spec(fallback, GameConfigScript.PAD_WIDTH_SAFE, false, false, _compute_sink_duration(fallback.x), false)


func _try_generate_branch_segment() -> Array:
	# Diamond branch layout visible simultaneously on 540x960 portrait screen:
	# - Near safe pad 1: ~+170px, lower Y, wide (120px)
	# - Risky far pad (+2 fireflies): ~+325px, higher Y (at least 110px above near_pad_2), narrow (80px)
	# - Near safe pad 2: ~+340px, lower Y, wide (120px)
	# Both near_pad_2 and risky_pad converge smoothly into the next anchor!
	var safe_w: float = GameConfigScript.PAD_WIDTH_SAFE
	var risky_w: float = GameConfigScript.PAD_WIDTH_RISKY

	for _attempt in range(14):
		var near1_x: float = _anchor_pos.x + rng.randf_range(160.0, 182.0)
		var near1_y: float = clampf(
			maxf(_anchor_pos.y + rng.randf_range(10.0, 55.0), 535.0),
			525.0,
			GameConfigScript.PAD_Y_MAX
		)
		var near1 := Vector2(near1_x, near1_y)

		var risky_x: float = _anchor_pos.x + rng.randf_range(312.0, 348.0)
		var risky_y: float = clampf(
			rng.randf_range(GameConfigScript.PAD_Y_MIN + 20.0, 445.0),
			GameConfigScript.PAD_Y_MIN + 20.0,
			near1_y - 105.0
		)
		var risky := Vector2(risky_x, risky_y)

		var near2_x: float = near1_x + rng.randf_range(162.0, 185.0)
		var near2_y: float = clampf(
			rng.randf_range(550.0, GameConfigScript.PAD_Y_MAX),
			risky_y + 115.0,
			GameConfigScript.PAD_Y_MAX
		)
		var near2 := Vector2(near2_x, near2_y)

		var rejoin_x: float = maxf(risky_x, near2_x) + rng.randf_range(168.0, 195.0)
		var rejoin_y: float = rng.randf_range(470.0, 540.0)
		var rejoin := Vector2(rejoin_x, rejoin_y)

		var ok_near1: bool = BallisticsScript.can_reach_pad(_anchor_pos, near1.x, near1.y, safe_w, 0.25, 0.78)["reachable"]
		if not ok_near1:
			continue
		var ok_near2: bool = BallisticsScript.can_reach_pad(near1, near2.x, near2.y, safe_w, 0.25, 0.78)["reachable"]
		if not ok_near2:
			continue
		var ok_risky: bool = BallisticsScript.can_reach_pad(_anchor_pos, risky.x, risky.y, risky_w, 0.50, 0.92)["reachable"]
		if not ok_risky:
			continue
		var ok_rejoin_from_near2: bool = BallisticsScript.can_reach_pad(near2, rejoin.x, rejoin.y, safe_w, 0.25, 0.84)["reachable"]
		var ok_rejoin_from_risky: bool = BallisticsScript.can_reach_pad(risky, rejoin.x, rejoin.y, safe_w, 0.25, 0.84)["reachable"]
		if not (ok_rejoin_from_near2 and ok_rejoin_from_risky):
			continue

		_anchor_pos = rejoin
		return [
			_make_pad_spec(near1, safe_w, false, false, _compute_sink_duration(near1.x), false),
			_make_pad_spec(risky, risky_w, false, true, _compute_sink_duration(risky.x), true),
			_make_pad_spec(near2, safe_w, false, false, _compute_sink_duration(near2.x), false),
			_make_pad_spec(rejoin, safe_w, false, false, _compute_sink_duration(rejoin.x), false),
		]

	return []


func _make_pad_spec(
	pos: Vector2,
	width: float,
	safe_start: bool,
	risky: bool,
	duration: float,
	with_firefly: bool
) -> Dictionary:
	var spec := {
		"id": _next_pad_id,
		"pos": pos,
		"width": width,
		"is_safe_start": safe_start,
		"is_risky_branch": risky,
		"sink_duration": duration,
		"has_firefly": with_firefly,
	}
	_next_pad_id += 1
	return spec
