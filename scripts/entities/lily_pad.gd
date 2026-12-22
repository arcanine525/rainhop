class_name LilyPad
extends Node2D

signal danger_pulse(progress: float)

const GameConfigScript := preload("res://scripts/core/game_config.gd")
const BallisticsScript := preload("res://scripts/core/ballistics.gd")
const FireflyScene := preload("res://scenes/entities/firefly_pickup.tscn")

const COLOR_STEM := Color("#4da374")
const COLOR_STEM_SHADOW := Color("#2f7d6d")
const COLOR_PAD_DARK := Color("#3c7f63")
const COLOR_PAD_MID := Color("#5aab7c")
const COLOR_PAD_TOP := Color("#7fc98f")
const COLOR_PAD_RIM := Color("#b9e6c3")
const COLOR_PAD_SINK := Color("#35684f")
const COLOR_WATER_LAP := Color("#9adbc8")
const COLOR_WARN := Color("#e8896b")
const COLOR_GOLD := Color("#f5c451")
const COLOR_CREAM := Color("#f2ead8")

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
var _time: float = 0.0
var _firefly_node: Node2D = null


func _ready() -> void:
	_ensure_firefly_node()


func _ensure_firefly_node() -> void:
	if _firefly_node == null:
		_firefly_node = FireflyScene.instantiate()
		_firefly_node.position = Vector2(0.0, -40.0)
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
	_time = 0.0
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
	_bounce_vel = 110.0 if zone != BallisticsScript.LandingZone.EDGE_SAVE else 160.0
	if zone == BallisticsScript.LandingZone.EDGE_SAVE:
		var side: float = 1.0 if hit_x >= position.x else -1.0
		_tilt_angle = side * 0.16
	else:
		_tilt_angle = 0.0
	if not is_safe_start and not is_sunk:
		is_sinking = true
	queue_redraw()


func on_frog_departed() -> void:
	_bounce_vel = -65.0
	queue_redraw()


func step_pad(dt: float) -> bool:
	_time += dt
	if absf(_bounce_offset) > 0.05 or absf(_bounce_vel) > 0.05:
		var spring_k := 170.0
		var damping := 13.0
		var accel: float = -spring_k * _bounce_offset - damping * _bounce_vel
		_bounce_vel += accel * dt
		_bounce_offset += _bounce_vel * dt
	else:
		_bounce_offset = 0.0
		_bounce_vel = 0.0

	_tilt_angle = lerpf(_tilt_angle, 0.0, minf(dt * 4.5, 1.0))

	var sink_drop := 0.0
	var shake_x := 0.0
	if is_sinking and not is_sunk:
		sink_elapsed += dt
		var progress: float = get_sink_progress()
		if progress >= GameConfigScript.WARN_PHASE_2_RATIO:
			var sub: float = (progress - GameConfigScript.WARN_PHASE_2_RATIO) / (1.0 - GameConfigScript.WARN_PHASE_2_RATIO)
			sink_drop = sub * 30.0

		var stage: int = get_sink_stage()
		if stage == 3:
			if not reduced_motion:
				shake_x = sin(sink_elapsed * 44.0) * 2.6
				_tilt_angle = sin(sink_elapsed * 18.0) * 0.055
			if _last_stage < 3:
				_danger_pulse_timer = 0.0
				danger_pulse.emit(progress)
			else:
				_danger_pulse_timer += dt
				if _danger_pulse_timer >= 0.34:
					_danger_pulse_timer = 0.0
					danger_pulse.emit(progress)
		_last_stage = stage

		if sink_elapsed >= sink_duration:
			sink_elapsed = sink_duration
			is_sunk = true
			position = Vector2(base_position.x, base_position.y + 34.0)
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


func _draw_ellipse_filled(center: Vector2, rx: float, ry: float, col: Color, segments: int = 24) -> void:
	var pts := PackedVector2Array()
	pts.resize(segments)
	for i in range(segments):
		var a: float = TAU * float(i) / float(segments)
		pts[i] = center + Vector2(cos(a) * rx, sin(a) * ry)
	draw_colored_polygon(pts, col)


func _draw_ellipse_outline(center: Vector2, rx: float, ry: float, col: Color, width: float, segments: int = 28) -> void:
	var pts := PackedVector2Array()
	pts.resize(segments + 1)
	for i in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		pts[i] = center + Vector2(cos(a) * rx, sin(a) * ry)
	draw_polyline(pts, col, width, true)


func _draw() -> void:
	var half_w: float = pad_width * 0.5
	var water_local_y: float = GameConfigScript.WATER_Y - position.y
	var stage: int = get_sink_stage()
	var progress: float = get_sink_progress()

	# 1. Organic slightly curved lotus stem down into the water
	# Thicker stem for safe/wide pads; slimmer stem for risky narrow pads
	var stem_w: float = 4.2 if is_risky_branch else 7.2
	var curve_dir: float = -1.0 if (pad_id % 2 == 0) else 1.0
	var curve_x: float = curve_dir * (8.0 if is_risky_branch else 11.0)
	var stem_end_y: float = maxf(water_local_y + 28.0, 26.0)
	var stem_pts := PackedVector2Array()
	for i in range(9):
		var t: float = float(i) / 8.0
		var y: float = lerpf(8.0, stem_end_y, t)
		var x: float = sin(t * PI) * curve_x
		stem_pts.append(Vector2(x, y))
	draw_polyline(stem_pts, COLOR_STEM_SHADOW, stem_w + 2.0, true)
	draw_polyline(stem_pts, COLOR_STEM, stem_w, true)

	# Water entry ripple where stem meets water plane
	if water_local_y > 16.0:
		var rip_rx: float = (18.0 if is_risky_branch else 24.0) + (0.0 if reduced_motion else sin(_time * 2.5 + float(pad_id)) * 3.0)
		_draw_ellipse_outline(Vector2(curve_x * 0.25, water_local_y), rip_rx, 4.0, Color(COLOR_WATER_LAP.r, COLOR_WATER_LAP.g, COLOR_WATER_LAP.b, 0.28), 1.6)

	# Apply gentle tilt transform to leaf crown
	draw_set_transform(Vector2.ZERO, _tilt_angle, Vector2.ONE)

	# 2. Dimensional leaf base shadow + sculpted top body
	var base_col: Color = COLOR_PAD_DARK
	var top_col: Color = COLOR_PAD_TOP
	if stage == 2:
		var sub: float = clampf((progress - 0.45) / 0.30, 0.0, 1.0)
		top_col = COLOR_PAD_TOP.lerp(COLOR_PAD_SINK, sub * 0.55)
	elif stage == 3:
		top_col = COLOR_PAD_SINK.lerp(COLOR_WARN, 0.24)
		base_col = COLOR_PAD_SINK.darkened(0.25)

	# Drop shadow beneath pad
	_draw_ellipse_filled(Vector2(0.0, 13.0), half_w * 0.98, 9.0, Color("#071e21", 0.52))
	# Rounded thickness underside
	_draw_ellipse_filled(Vector2(0.0, 9.5), half_w, 9.5, base_col)
	# Main sunlit pad top surface (top edge aligns cleanly with y = 0!)
	_draw_ellipse_filled(Vector2(0.0, 6.0), half_w, 7.5, COLOR_PAD_MID)
	_draw_ellipse_filled(Vector2(0.0, 4.5), half_w * 0.94, 5.5, top_col)

	# Crisp top landing surface highlight rim (--pad-100) so landing Y is unmistakable
	draw_line(
		Vector2(-half_w * 0.88, 1.0),
		Vector2(half_w * 0.88, 1.0),
		COLOR_PAD_RIM if stage < 3 else COLOR_WARN.lightened(0.25),
		2.6,
		true
	)

	# Leaf veins radiating from center
	var vein_col := Color(COLOR_STEM_SHADOW.r, COLOR_STEM_SHADOW.g, COLOR_STEM_SHADOW.b, 0.55)
	draw_line(Vector2(0.0, 6.0), Vector2(-half_w * 0.68, 3.0), vein_col, 1.3)
	draw_line(Vector2(0.0, 6.0), Vector2(half_w * 0.68, 3.0), vein_col, 1.3)
	draw_line(Vector2(0.0, 6.0), Vector2(-half_w * 0.34, 2.0), vein_col, 1.2)
	draw_line(Vector2(0.0, 6.0), Vector2(half_w * 0.34, 2.0), vein_col, 1.2)

	# Subtle center dewdrop glint (signals Perfect landing sweet spot without crude bullseye)
	if not is_safe_start and not perfect_awarded:
		draw_circle(Vector2(0.0, 2.5), 3.4, Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.35))
		draw_circle(Vector2(0.0, 2.5), 1.7, Color(COLOR_CREAM.r, COLOR_CREAM.g, COLOR_CREAM.b, 0.85))

	# Small decorative white lotus on safe wide pads (visual rhythm from mockup)
	if not is_risky_branch and not is_safe_start and pad_id % 3 == 1:
		var lx: float = half_w * 0.58
		draw_circle(Vector2(lx, -1.5), 4.5, COLOR_CREAM)
		draw_circle(Vector2(lx - 4.0, -0.5), 3.2, COLOR_CREAM.darkened(0.08))
		draw_circle(Vector2(lx + 4.0, -0.5), 3.2, COLOR_CREAM.darkened(0.08))
		draw_circle(Vector2(lx, -2.5), 1.6, COLOR_GOLD)

	# 3. Direct-on-leaf sinking cues (Stages 1 -> 2 -> 3, zero UI bar)
	if stage == 1:
		var r_wave: float = fmod(_time * 24.0, 18.0)
		var r_alpha: float = (1.0 - r_wave / 18.0) * 0.35
		_draw_ellipse_outline(Vector2(0.0, 10.0), half_w + r_wave, 8.0 + r_wave * 0.25, Color(COLOR_WATER_LAP.r, COLOR_WATER_LAP.g, COLOR_WATER_LAP.b, r_alpha), 1.6)
	elif stage == 2:
		# Water lapping over the edges of the leaf
		var wash_pts := PackedVector2Array([
			Vector2(-half_w * 0.92, 6.0),
			Vector2(-half_w * 0.45, 3.0),
			Vector2(0.0, 5.5),
			Vector2(half_w * 0.45, 2.5),
			Vector2(half_w * 0.92, 6.0),
		])
		draw_polyline(wash_pts, Color(COLOR_WATER_LAP.r, COLOR_WATER_LAP.g, COLOR_WATER_LAP.b, 0.65), 2.8, true)
		var r2: float = fmod(_time * 42.0, 24.0)
		_draw_ellipse_outline(Vector2(0.0, 9.0), half_w + r2, 9.0 + r2 * 0.28, Color(COLOR_WATER_LAP.r, COLOR_WATER_LAP.g, COLOR_WATER_LAP.b, (1.0 - r2 / 24.0) * 0.55), 2.0)
	elif stage == 3:
		# Heavy water overlay + 2 expanding coral warning rings (#e8896b)
		_draw_ellipse_filled(Vector2(0.0, 5.0), half_w * 0.92, 6.0, Color("#0f3f40", 0.42))
		var pulse_a: float = 0.85 if reduced_motion else 0.55 + 0.40 * absf(sin(_time * 9.0))
		var ring_exp: float = 8.0 if reduced_motion else fmod(_time * 48.0, 22.0)
		_draw_ellipse_outline(Vector2(0.0, 7.0), half_w + 6.0 + ring_exp * 0.45, 11.0 + ring_exp * 0.2, Color(COLOR_WARN.r, COLOR_WARN.g, COLOR_WARN.b, pulse_a), 2.4)
		_draw_ellipse_outline(Vector2(0.0, 7.0), half_w + 18.0 + ring_exp, 15.0 + ring_exp * 0.3, Color(COLOR_WARN.r, COLOR_WARN.g, COLOR_WARN.b, pulse_a * 0.48), 1.8)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
