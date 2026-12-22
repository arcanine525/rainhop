class_name LilyPad
extends Node2D

signal danger_pulse()

const GameConfigScript := preload("res://scripts/core/game_config.gd")
const BallisticsScript := preload("res://scripts/core/ballistics.gd")
const FireflyScene := preload("res://scenes/entities/firefly_pickup.tscn")

const COLOR_STEM := Color("#4da374")
const COLOR_STEM_RISKY := Color("#2f7d6d")
const COLOR_PAD := Color("#7fc98f")
const COLOR_PAD_RIM := Color("#b9e6c3")
const COLOR_WARN := Color("#e8896b")

var pad_id: int = 0
var base_position: Vector2 = Vector2.ZERO
var pad_width: float = GameConfigScript.PAD_WIDTH_SAFE
var is_safe_start: bool = false
var is_risky_branch: bool = false
var perfect_awarded: bool = false
var has_firefly: bool = false
var firefly_collected: bool = false
var reduced_motion: bool = false

var sink_duration: float = GameConfigScript.SINK_DURATION_BASE
var sink_elapsed: float = 0.0
var is_sinking: bool = false
var is_sunk: bool = false

var _bounce_offset: float = 0.0
var _bounce_vel: float = 0.0
var _tilt_angle: float = 0.0
var _danger_pulse_timer: float = 0.0
var _last_stage: int = 0
var _firefly_node: Node2D = null


func _ready() -> void:
	_ensure_firefly_node()


func _ensure_firefly_node() -> void:
	if _firefly_node == null:
		_firefly_node = FireflyScene.instantiate()
		_firefly_node.position = Vector2(0.0, -38.0)
		add_child(_firefly_node)


func setup(
	id: int,
	pos: Vector2,
	width: float,
	safe_start: bool = false,
	risky: bool = false,
	duration: float = GameConfigScript.SINK_DURATION_BASE,
	with_firefly: bool = false
) -> void:
	_ensure_firefly_node()
	pad_id = id
	base_position = pos
	position = pos
	pad_width = width
	is_safe_start = safe_start
	is_risky_branch = risky
	sink_duration = duration
	has_firefly = with_firefly
	firefly_collected = false
	perfect_awarded = false
	sink_elapsed = 0.0
	is_sinking = false
	is_sunk = false
	_bounce_offset = 0.0
	_bounce_vel = 0.0
	_tilt_angle = 0.0
	_danger_pulse_timer = 0.0
	_last_stage = 0
	visible = true

	if has_firefly:
		_firefly_node.reduced_motion = reduced_motion
		_firefly_node.reset_pickup(float(id) * 0.9)
	else:
		_firefly_node.visible = false
		_firefly_node.collected = true

	queue_redraw()


func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled
	if _firefly_node != null:
		_firefly_node.reduced_motion = enabled


func collect_firefly() -> int:
	if not has_firefly or firefly_collected:
		return 0
	firefly_collected = true
	if _firefly_node != null:
		_firefly_node.collect()
	return GameConfigScript.FIREFLIES_FAR_PAD_PICKUP


func on_frog_landed(zone: int, hit_x: float) -> void:
	_bounce_vel = 95.0 if zone != BallisticsScript.LandingZone.EDGE_SAVE else 145.0
	if zone == BallisticsScript.LandingZone.EDGE_SAVE:
		var side: float = 1.0 if hit_x >= position.x else -1.0
		_tilt_angle = side * 0.14
	else:
		_tilt_angle = 0.0
	if not is_safe_start and not is_sunk:
		is_sinking = true
	queue_redraw()


func on_frog_departed() -> void:
	_bounce_vel = -55.0
	queue_redraw()


func step_pad(dt: float) -> bool:
	if absf(_bounce_offset) > 0.05 or absf(_bounce_vel) > 0.05:
		var spring_k := 160.0
		var damping := 14.0
		var accel: float = -spring_k * _bounce_offset - damping * _bounce_vel
		_bounce_vel += accel * dt
		_bounce_offset += _bounce_vel * dt
	else:
		_bounce_offset = 0.0
		_bounce_vel = 0.0

	_tilt_angle = lerpf(_tilt_angle, 0.0, minf(dt * 5.0, 1.0))

	var sink_drop := 0.0
	var shake_x := 0.0
	if is_sinking and not is_sunk:
		sink_elapsed += dt
		var progress: float = get_sink_progress()
		if progress >= GameConfigScript.WARN_PHASE_2_RATIO:
			var sub: float = (progress - GameConfigScript.WARN_PHASE_2_RATIO) / (1.0 - GameConfigScript.WARN_PHASE_2_RATIO)
			sink_drop = sub * 28.0

		var stage: int = get_sink_stage()
		if stage == 3:
			if not reduced_motion:
				shake_x = sin(sink_elapsed * 42.0) * 2.5
			if _last_stage < 3:
				_danger_pulse_timer = 0.0
				danger_pulse.emit()
			else:
				_danger_pulse_timer += dt
				if _danger_pulse_timer >= 0.32:
					_danger_pulse_timer = 0.0
					danger_pulse.emit()
		_last_stage = stage

		if sink_elapsed >= sink_duration:
			sink_elapsed = sink_duration
			is_sunk = true
			position = Vector2(base_position.x, base_position.y + 32.0)
			queue_redraw()
			return true

	position = Vector2(base_position.x + shake_x, base_position.y + _bounce_offset + sink_drop)
	queue_redraw()
	return false


func get_sink_progress() -> float:
	if is_safe_start or sink_duration <= 0.001:
		return 0.0
	return clampf(sink_elapsed / sink_duration, 0.0, 1.0)


func get_sink_stage() -> int:
	if is_safe_start or not is_sinking:
		return 0
	var p: float = get_sink_progress()
	if p >= GameConfigScript.WARN_PHASE_3_RATIO:
		return 3
	if p >= GameConfigScript.WARN_PHASE_2_RATIO:
		return 2
	return 1


func get_surface_y() -> float:
	return position.y


func get_landing_anchor_x(hit_x: float, zone: int) -> float:
	var half_w: float = pad_width * 0.5
	if zone == BallisticsScript.LandingZone.EDGE_SAVE:
		var dir: float = 1.0 if hit_x >= position.x else -1.0
		return position.x + dir * (half_w * 0.76)
	return clampf(hit_x, position.x - half_w * 0.72, position.x + half_w * 0.72)


func _draw() -> void:
	var half_w: float = pad_width * 0.5
	var stem_bottom: float = GameConfigScript.WATER_Y - position.y + 36.0
	var stem_w: float = 4.0 if is_risky_branch else 6.5
	var stem_col: Color = COLOR_STEM_RISKY if is_risky_branch else COLOR_STEM
	draw_line(Vector2(0.0, 6.0), Vector2(0.0, maxf(stem_bottom, 16.0)), stem_col, stem_w)

	var pad_col: Color = COLOR_PAD
	if get_sink_stage() == 3:
		pad_col = COLOR_PAD.lerp(COLOR_WARN, 0.45)

	draw_rect(Rect2(-half_w, 0.0, pad_width, 14.0), pad_col)
	draw_line(Vector2(-half_w, 0.0), Vector2(half_w, 0.0), COLOR_PAD_RIM, 3.0)
	if get_sink_stage() == 3:
		draw_rect(Rect2(-half_w - 6.0, -4.0, pad_width + 12.0, 22.0), COLOR_WARN, false, 2.0)
