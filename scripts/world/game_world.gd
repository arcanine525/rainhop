class_name GameWorld
extends Node2D

signal state_changed(game_state: int)
signal stats_updated(distance_m: float, run_fireflies: int)
signal aim_started()
signal aim_power_step(power_ratio: float)
signal jump_launched(power_ratio: float)
signal sink_warning(progress: float)
signal landed_feedback(zone: int, perfect_bonus: int, pickup_bonus: int, world_pos: Vector2)
signal run_ended(loss_reason: int, distance_m: float, run_fireflies: int)

const GameConfigScript := preload("res://scripts/core/game_config.gd")
const RainhopStateScript := preload("res://scripts/core/game_state.gd")
const BallisticsScript := preload("res://scripts/core/ballistics.gd")
const LevelGeneratorScript := preload("res://scripts/core/level_generator.gd")
const BackgroundScene := preload("res://scenes/world/background.tscn")
const FrogScene := preload("res://scenes/entities/frog.tscn")
const LilyPadScene := preload("res://scenes/entities/lily_pad.tscn")
const FontBold := preload("res://assets/fonts/BeVietnamPro-Bold.ttf")

const COLOR_DOT := Color("#ffe9a8")
const COLOR_DRAG := Color("#9adbc8")
const COLOR_GOLD := Color("#f5c451")
const COLOR_WATER_RIP := Color("#9adbc8")

const CAMERA_LEAD_X := 140.0 # Keeps frog ~24% from left edge on 540px portrait width
const SPAWN_AHEAD_PX := 1150.0
const RECYCLE_BEHIND_PX := 820.0

var state = RainhopStateScript.new()
var generator = LevelGeneratorScript.new()
var background: Node2D
var frog: Node2D
var camera: Camera2D
var pads: Array = []
var current_pad: Node2D = null

var start_x: float = 140.0
var max_reached_x: float = 140.0
var run_fireflies: int = 0
var hud_top_block_y: float = 104.0
var reduced_motion: bool = false

var _pad_pool: Array = []
var _active_pointer_id: int = -2 # -2 none, -1 mouse, >=0 touch index
var _drag_start_screen: Vector2 = Vector2.ZERO
var _drag_current_screen: Vector2 = Vector2.ZERO
var _last_power_bucket: int = 0
var _pending_launch_vel: Vector2 = Vector2.ZERO
var _pending_launch_power: float = 0.0
var _has_pending_launch: bool = false
var _preview_points: PackedVector2Array = PackedVector2Array()
var _pads_container: Node2D
var _camera_target_x: float = 280.0

# Lightweight capped visual feedback effects (zero Node allocation churn)
var _rings: Array = []
var _popups: Array = []
var _droplets: Array = []


func _ready() -> void:
	background = BackgroundScene.instantiate()
	add_child(background)

	_pads_container = Node2D.new()
	_pads_container.name = "Pads"
	_pads_container.z_index = 10
	add_child(_pads_container)

	frog = FrogScene.instantiate()
	add_child(frog)

	camera = Camera2D.new()
	camera.name = "GameCamera"
	camera.position = Vector2(start_x + CAMERA_LEAD_X, GameConfigScript.VIEWPORT_HEIGHT * 0.5)
	camera.enabled = true
	add_child(camera)

	z_index = 45 # Draw preview dots, drag vector & feedback rings cleanly above pads/frog
	reset_run()


func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled
	if background != null:
		background.reduced_motion = enabled
	if frog != null:
		frog.reduced_motion = enabled
	for pad in pads:
		if is_instance_valid(pad):
			pad.set_reduced_motion(enabled)


func apply_frog_skin(skin: Dictionary) -> void:
	if frog != null:
		frog.apply_skin(skin)


func set_biome_palette(palette: Dictionary, instant: bool = false) -> void:
	if background != null:
		background.set_target_palette(palette, instant)


func reset_run(seed_value: int = 0) -> void:
	state.reset()
	_clear_drag()
	_has_pending_launch = false
	_pending_launch_vel = Vector2.ZERO
	_pending_launch_power = 0.0
	_rings.clear()
	_popups.clear()
	_droplets.clear()

	for pad in pads:
		if is_instance_valid(pad):
			_recycle_pad_node(pad)
	pads.clear()
	current_pad = null

	start_x = 140.0
	max_reached_x = start_x
	run_fireflies = 0

	var start_spec: Dictionary = generator.reset(seed_value, Vector2(start_x, 560.0))
	var pad0: Node2D = _acquire_pad(start_spec)
	pads.append(pad0)
	current_pad = pad0
	frog.reset_on_pad(Vector2(pad0.position.x, pad0.get_surface_y()))

	_camera_target_x = start_x + CAMERA_LEAD_X
	camera.position = Vector2(_camera_target_x, GameConfigScript.VIEWPORT_HEIGHT * 0.5)
	if background != null:
		background.camera_x = camera.position.x
	_ensure_pads_ahead()

	state_changed.emit(state.game_state)
	stats_updated.emit(0.0, 0)
	queue_redraw()


func _acquire_pad(spec: Dictionary) -> Node2D:
	var pad: Node2D
	if not _pad_pool.is_empty():
		pad = _pad_pool.pop_back()
	else:
		pad = LilyPadScene.instantiate()
		pad.danger_pulse.connect(_on_pad_danger_pulse)
		_pads_container.add_child(pad)

	pad.set_reduced_motion(reduced_motion)
	pad.setup(
		spec["id"],
		spec["pos"],
		spec["width"],
		spec["is_safe_start"],
		spec["is_risky_branch"],
		spec["sink_duration"],
		spec["has_firefly"]
	)
	return pad


func _recycle_pad_node(pad: Node2D) -> void:
	pad.visible = false
	pad.is_sinking = false
	pad.is_sunk = true
	_pad_pool.append(pad)


func _ensure_pads_ahead() -> void:
	var target_x: float = camera.position.x + SPAWN_AHEAD_PX
	while generator.get_anchor_x() < target_x:
		var seg: Array = generator.generate_next_segment()
		for spec in seg:
			pads.append(_acquire_pad(spec))


func _cleanup_pads_behind() -> void:
	var cutoff_x: float = camera.position.x - RECYCLE_BEHIND_PX
	var kept: Array = []
	for pad in pads:
		if not is_instance_valid(pad):
			continue
		if pad != current_pad and pad.position.x + pad.pad_width < cutoff_x:
			_recycle_pad_node(pad)
		else:
			kept.append(pad)
	pads = kept


func cancel_active_drag() -> void:
	if state.frog_state == RainhopStateScript.FrogState.AIMING:
		state.cancel_aim()
		frog.clear_aim_state()
	_clear_drag()
	queue_redraw()


func pause_world() -> bool:
	cancel_active_drag()
	if state.pause():
		state_changed.emit(state.game_state)
		return true
	return false


func resume_world() -> bool:
	if state.resume():
		state_changed.emit(state.game_state)
		return true
	return false


func get_distance_meters() -> float:
	return maxf(0.0, (max_reached_x - start_x) / GameConfigScript.PIXELS_PER_METER)


func _clear_drag() -> void:
	_active_pointer_id = -2
	_drag_start_screen = Vector2.ZERO
	_drag_current_screen = Vector2.ZERO
	_last_power_bucket = 0
	_preview_points = PackedVector2Array()


func _unhandled_input(event: InputEvent) -> void:
	if state.game_state == RainhopStateScript.GameState.PAUSED or state.game_state == RainhopStateScript.GameState.GAME_OVER:
		return

	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_touch_drag(event)
	elif event is InputEventMouseButton:
		_handle_mouse_button(event)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event)


func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _active_pointer_id != -2:
			return
		if event.position.y < hud_top_block_y:
			return
		if not state.begin_aim():
			return
		_active_pointer_id = event.index
		_drag_start_screen = event.position
		_drag_current_screen = event.position
		aim_started.emit()
		_update_aim_preview()
	else:
		if event.index != _active_pointer_id:
			return
		if event.canceled:
			cancel_active_drag()
			return
		_commit_drag_release(event.position)


func _handle_touch_drag(event: InputEventScreenDrag) -> void:
	if event.index != _active_pointer_id:
		return
	_drag_current_screen = event.position
	_update_aim_preview()


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		if _active_pointer_id != -2:
			return
		if event.position.y < hud_top_block_y:
			return
		if not state.begin_aim():
			return
		_active_pointer_id = -1
		_drag_start_screen = event.position
		_drag_current_screen = event.position
		aim_started.emit()
		_update_aim_preview()
	else:
		if _active_pointer_id != -1:
			return
		_commit_drag_release(event.position)


func _handle_mouse_motion(event: InputEventMouseMotion) -> void:
	if _active_pointer_id != -1:
		return
	_drag_current_screen = event.position
	_update_aim_preview()


func _update_aim_preview() -> void:
	var drag_vec: Vector2 = _drag_current_screen - _drag_start_screen
	var vel: Vector2 = BallisticsScript.drag_to_velocity(drag_vec)
	if vel.length_squared() > 0.001:
		var power: float = BallisticsScript.drag_to_power_ratio(drag_vec)
		var bucket: int = int(floor(power * 5.0)) + 1
		if bucket != _last_power_bucket:
			_last_power_bucket = bucket
			aim_power_step.emit(power)
		frog.set_aim_state(power, vel)
		_preview_points = BallisticsScript.build_preview_points(frog.position, vel)
	else:
		_last_power_bucket = 0
		frog.set_aim_state(0.0)
		_preview_points = PackedVector2Array()
	queue_redraw()


func _commit_drag_release(release_pos: Vector2) -> void:
	var drag_vec: Vector2 = release_pos - _drag_start_screen
	var vel: Vector2 = BallisticsScript.drag_to_velocity(drag_vec)
	var power: float = BallisticsScript.drag_to_power_ratio(drag_vec)
	_clear_drag()
	if vel.length_squared() <= 0.001:
		state.cancel_aim()
		frog.clear_aim_state()
		queue_redraw()
		return
	_pending_launch_vel = vel
	_pending_launch_power = power
	_has_pending_launch = true
	queue_redraw()


func _on_pad_danger_pulse(progress: float) -> void:
	if state.game_state == RainhopStateScript.GameState.PLAYING:
		sink_warning.emit(progress)


func _spawn_ring(pos: Vector2, color: Color, max_r: float) -> void:
	if _rings.size() >= 12:
		_rings.pop_front()
	_rings.append({"pos": pos, "color": color, "t": 0.0, "dur": 0.52, "max_r": max_r})


func _spawn_popup(pos: Vector2, text: String, color: Color) -> void:
	if _popups.size() >= 8:
		_popups.pop_front()
	_popups.append({"pos": pos, "text": text, "color": color, "t": 0.0, "dur": 0.85})


func _spawn_splash(pos: Vector2, color: Color, count: int) -> void:
	if reduced_motion:
		return
	for i in range(count):
		if _droplets.size() >= 28:
			_droplets.pop_front()
		var frac: float = (float(i) + 0.5) / float(count)
		var ang: float = lerpf(-PI * 0.85, -PI * 0.15, frac)
		var spd: float = 120.0 + float((i * 43) % 130)
		_droplets.append({
			"pos": pos,
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd),
			"color": color,
			"t": 0.0,
			"dur": 0.55,
		})


func _step_effects(dt: float) -> void:
	var kept_rings: Array = []
	for r in _rings:
		r["t"] += dt
		if r["t"] < r["dur"]:
			kept_rings.append(r)
	_rings = kept_rings

	var kept_popups: Array = []
	for p in _popups:
		p["t"] += dt
		p["pos"].y -= 34.0 * dt
		if p["t"] < p["dur"]:
			kept_popups.append(p)
	_popups = kept_popups

	var kept_drops: Array = []
	for d in _droplets:
		d["t"] += dt
		d["vel"].y += 620.0 * dt
		d["pos"] += d["vel"] * dt
		if d["t"] < d["dur"]:
			kept_drops.append(d)
	_droplets = kept_drops


func _physics_process(delta: float) -> void:
	if state.game_state == RainhopStateScript.GameState.PAUSED:
		return

	_step_effects(delta)

	if state.game_state == RainhopStateScript.GameState.GAME_OVER:
		queue_redraw()
		return

	# Tie-breaker: queued launch wins over same-tick pad sink
	if _has_pending_launch:
		_has_pending_launch = false
		if state.launch():
			if current_pad != null:
				current_pad.on_frog_departed()
				_spawn_ring(Vector2(current_pad.position.x, current_pad.get_surface_y() + 6.0), COLOR_WATER_RIP, 54.0)
			frog.launch(_pending_launch_vel)
			jump_launched.emit(_pending_launch_power)
			state_changed.emit(state.game_state)
		_pending_launch_vel = Vector2.ZERO
		_pending_launch_power = 0.0

	var current_pad_just_sunk := false
	for pad in pads:
		if is_instance_valid(pad):
			var sunk_now: bool = pad.step_pad(delta)
			if sunk_now and pad == current_pad:
				current_pad_just_sunk = true

	if state.frog_state == RainhopStateScript.FrogState.AIRBORNE:
		var prev_pos: Vector2 = frog.position
		var next_pos: Vector2 = frog.step_flight(GameConfigScript.FIXED_DT)
		_camera_target_x = maxf(_camera_target_x, next_pos.x + CAMERA_LEAD_X)

		var best_pad: Node2D = null
		var best_res: Dictionary = {}
		var best_alpha: float = 2.0
		for pad in pads:
			if not is_instance_valid(pad) or pad.is_sunk:
				continue
			var res: Dictionary = BallisticsScript.check_landing_segment(
				prev_pos,
				next_pos,
				pad.position.x,
				pad.get_surface_y(),
				pad.pad_width
			)
			if res["hit"] and res["alpha"] < best_alpha:
				best_alpha = res["alpha"]
				best_pad = pad
				best_res = res

		if best_pad != null:
			_resolve_landing(best_pad, best_res)
		elif next_pos.y >= GameConfigScript.WATER_Y:
			if state.trigger_water_loss():
				frog.position.y = GameConfigScript.WATER_Y
				frog.on_splash()
				_spawn_ring(Vector2(frog.position.x, GameConfigScript.WATER_Y), COLOR_WATER_RIP, 74.0)
				_spawn_splash(Vector2(frog.position.x, GameConfigScript.WATER_Y), COLOR_WATER_RIP, 10)
				state_changed.emit(state.game_state)
				run_ended.emit(state.loss_reason, get_distance_meters(), run_fireflies)
	else:
		if current_pad != null and is_instance_valid(current_pad):
			frog.position.y = current_pad.get_surface_y()
			frog.step_idle(delta)
			if state.frog_state == RainhopStateScript.FrogState.AIMING and _active_pointer_id != -2:
				_update_aim_preview()
			if current_pad_just_sunk:
				cancel_active_drag()
				if state.trigger_sink_loss():
					frog.on_splash()
					_spawn_ring(frog.position, Color("#e8896b"), 72.0)
					_spawn_splash(frog.position, COLOR_WATER_RIP, 8)
					state_changed.emit(state.game_state)
					run_ended.emit(state.loss_reason, get_distance_meters(), run_fireflies)

	camera.position.x = lerpf(camera.position.x, _camera_target_x, minf(delta * 6.5, 1.0))
	camera.position.y = GameConfigScript.VIEWPORT_HEIGHT * 0.5
	if background != null:
		background.camera_x = camera.position.x

	_ensure_pads_ahead()
	_cleanup_pads_behind()
	queue_redraw()


func _resolve_landing(pad: Node2D, res: Dictionary) -> void:
	if not state.land_on_pad():
		return
	current_pad = pad
	var zone: int = res["zone"]
	var hit_x: float = res["hit_x"]
	var anchor_x: float = pad.get_landing_anchor_x(hit_x, zone)
	var anchor_pos := Vector2(anchor_x, pad.get_surface_y())

	frog.on_landed(anchor_pos, zone == BallisticsScript.LandingZone.EDGE_SAVE)
	pad.on_frog_landed(zone, hit_x)
	_camera_target_x = maxf(_camera_target_x, pad.position.x + CAMERA_LEAD_X)

	if pad.position.x > max_reached_x:
		max_reached_x = pad.position.x

	var perfect_bonus: int = 0
	if zone == BallisticsScript.LandingZone.PERFECT and not pad.perfect_awarded and not pad.is_safe_start:
		pad.perfect_awarded = true
		perfect_bonus = GameConfigScript.FIREFLIES_PERFECT_BONUS

	var pickup_bonus: int = pad.collect_firefly()
	var total_bonus: int = perfect_bonus + pickup_bonus
	if total_bonus > 0:
		run_fireflies += total_bonus

	# Visual feedback (never obscures next target pads ahead)
	if perfect_bonus > 0:
		_spawn_ring(anchor_pos + Vector2(0.0, 4.0), COLOR_GOLD, 64.0)
		_spawn_splash(anchor_pos, COLOR_GOLD, 6)
		_spawn_popup(anchor_pos + Vector2(0.0, -48.0), "CHUẨN! +%d" % total_bonus, COLOR_GOLD)
	elif pickup_bonus > 0:
		_spawn_ring(anchor_pos + Vector2(0.0, 4.0), COLOR_GOLD, 58.0)
		_spawn_popup(anchor_pos + Vector2(0.0, -48.0), "+%d" % pickup_bonus, COLOR_GOLD)
	elif zone == BallisticsScript.LandingZone.EDGE_SAVE:
		_spawn_ring(anchor_pos + Vector2(0.0, 4.0), COLOR_WATER_RIP, 46.0)
		_spawn_splash(anchor_pos, COLOR_WATER_RIP, 5)
		_spawn_popup(anchor_pos + Vector2(0.0, -44.0), "SUÝT!", COLOR_WATER_RIP)
	else:
		_spawn_ring(anchor_pos + Vector2(0.0, 5.0), COLOR_WATER_RIP, 42.0)

	stats_updated.emit(get_distance_meters(), run_fireflies)
	landed_feedback.emit(zone, perfect_bonus, pickup_bonus, anchor_pos)


func _draw() -> void:
	# 1. Expanding rings
	for r in _rings:
		var frac: float = r["t"] / r["dur"]
		var rad: float = lerpf(14.0, r["max_r"], frac)
		var alpha: float = (1.0 - frac) * 0.75
		var c: Color = r["color"]
		var pts := PackedVector2Array()
		for i in range(25):
			var a: float = TAU * float(i) / 24.0
			pts.append(r["pos"] + Vector2(cos(a) * rad, sin(a) * rad * 0.30))
		draw_polyline(pts, Color(c.r, c.g, c.b, alpha), 2.2, true)

	# 2. Splash droplets
	for d in _droplets:
		var frac: float = d["t"] / d["dur"]
		var c: Color = d["color"]
		draw_circle(d["pos"], lerpf(3.8, 1.4, frac), Color(c.r, c.g, c.b, (1.0 - frac) * 0.85))

	# 3. Short trajectory preview dots (~30% initial arc, never full path)
	var count: int = _preview_points.size()
	for i in range(count):
		var t: float = float(i) / maxf(float(count - 1), 1.0)
		var radius: float = lerpf(5.2, 2.4, t)
		var alpha: float = lerpf(0.95, 0.25, t)
		draw_circle(_preview_points[i], radius + 2.5, Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, alpha * 0.22))
		draw_circle(_preview_points[i], radius, Color(COLOR_DOT.r, COLOR_DOT.g, COLOR_DOT.b, alpha))

	# 4. Pull-back drag guide (anchor dot -> pulled finger ring with arrowhead)
	if _active_pointer_id != -2:
		var inv: Transform2D = get_canvas_transform().affine_inverse()
		var start_w: Vector2 = inv * _drag_start_screen
		var curr_w: Vector2 = inv * _drag_current_screen
		var vec: Vector2 = curr_w - start_w
		var clamped_len: float = minf(vec.length(), GameConfigScript.DRAG_MAX_PX)
		var tip_w: Vector2 = start_w + vec.normalized() * clamped_len if vec.length() > 1.0 else start_w

		draw_circle(start_w, 5.0, COLOR_DRAG)
		if clamped_len >= 6.0:
			draw_line(start_w, tip_w, COLOR_DRAG, 3.0, true)
			var dir: Vector2 = (tip_w - start_w).normalized()
			var perp := Vector2(-dir.y, dir.x)
			var tri := PackedVector2Array([
				tip_w,
				tip_w - dir * 10.0 + perp * 5.5,
				tip_w - dir * 10.0 - perp * 5.5,
			])
			draw_colored_polygon(tri, COLOR_DRAG)
		draw_arc(tip_w, 16.0, 0.0, TAU, 24, Color(COLOR_DRAG.r, COLOR_DRAG.g, COLOR_DRAG.b, 0.65), 2.0, true)

	# 5. Floating feedback text popups (+1 / +2 / SUÝT!)
	for p in _popups:
		var frac: float = p["t"] / p["dur"]
		var alpha: float = 1.0 if frac < 0.55 else 1.0 - (frac - 0.55) / 0.45
		var c: Color = p["color"]
		draw_string(
			FontBold,
			p["pos"] + Vector2(-32.0, 0.0),
			p["text"],
			HORIZONTAL_ALIGNMENT_CENTER,
			64.0,
			16,
			Color(c.r, c.g, c.b, alpha)
		)
