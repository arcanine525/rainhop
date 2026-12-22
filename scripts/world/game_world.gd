class_name GameWorld
extends Node2D

signal state_changed(game_state: int)
signal stats_updated(distance_m: float, run_fireflies: int)
signal aim_started()
signal jump_launched(power_ratio: float)
signal sink_warning()
signal landed_feedback(zone: int, perfect_bonus: int, pickup_bonus: int, world_pos: Vector2)
signal run_ended(loss_reason: int, distance_m: float, run_fireflies: int)

const GameConfigScript := preload("res://scripts/core/game_config.gd")
const RainhopStateScript := preload("res://scripts/core/game_state.gd")
const BallisticsScript := preload("res://scripts/core/ballistics.gd")
const LevelGeneratorScript := preload("res://scripts/core/level_generator.gd")
const FrogScene := preload("res://scenes/entities/frog.tscn")
const LilyPadScene := preload("res://scenes/entities/lily_pad.tscn")

const COLOR_SKY := Color("#071e21")
const COLOR_WATER := Color("#0f3f40")
const COLOR_WATER_LINE := Color("#9adbc8", 0.35)
const COLOR_DOT := Color("#ffe9a8")
const COLOR_DRAG := Color("#9adbc8")

const CAMERA_LEAD_X := 140.0 # Keeps frog ~24% from left on 540px portrait width
const SPAWN_AHEAD_PX := 1150.0
const RECYCLE_BEHIND_PX := 820.0

var state = RainhopStateScript.new()
var generator = LevelGeneratorScript.new()
var frog: Node2D
var camera: Camera2D
var pads: Array = []
var current_pad: Node2D = null

var start_x: float = 140.0
var max_reached_x: float = 140.0
var run_fireflies: int = 0
var hud_top_block_y: float = 96.0
var reduced_motion: bool = false

var _pad_pool: Array = []
var _active_pointer_id: int = -2 # -2 none, -1 mouse, >=0 touch index
var _drag_start_screen: Vector2 = Vector2.ZERO
var _drag_current_screen: Vector2 = Vector2.ZERO
var _pending_launch_vel: Vector2 = Vector2.ZERO
var _pending_launch_power: float = 0.0
var _has_pending_launch: bool = false
var _preview_points: PackedVector2Array = PackedVector2Array()
var _pads_container: Node2D
var _camera_target_x: float = 280.0


func _ready() -> void:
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

	reset_run()


func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled
	for pad in pads:
		if is_instance_valid(pad):
			pad.set_reduced_motion(enabled)


func reset_run(seed_value: int = 0) -> void:
	state.reset()
	_clear_drag()
	_has_pending_launch = false
	_pending_launch_vel = Vector2.ZERO
	_pending_launch_power = 0.0

	# Recycle all active pads into pool (zero object growth across runs)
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


func get_active_pad_count() -> int:
	return pads.size()


func get_pooled_pad_count() -> int:
	return _pad_pool.size()


func _clear_drag() -> void:
	_active_pointer_id = -2
	_drag_start_screen = Vector2.ZERO
	_drag_current_screen = Vector2.ZERO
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
		frog.set_aim_state(power)
		_preview_points = BallisticsScript.build_preview_points(frog.position, vel)
	else:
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


func _on_pad_danger_pulse() -> void:
	if state.game_state == RainhopStateScript.GameState.PLAYING:
		sink_warning.emit()


func _physics_process(delta: float) -> void:
	if state.game_state == RainhopStateScript.GameState.PAUSED or state.game_state == RainhopStateScript.GameState.GAME_OVER:
		return

	# Tie-breaker: queued launch always wins over same-tick pad sink
	if _has_pending_launch:
		_has_pending_launch = false
		if state.launch():
			if current_pad != null:
				current_pad.on_frog_departed()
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

		# Follow frog smoothly forward during flight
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
				frog.on_splash()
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
					state_changed.emit(state.game_state)
					run_ended.emit(state.loss_reason, get_distance_meters(), run_fireflies)

	# Smooth horizontal camera follow + streaming pads ahead / recycling behind
	camera.position.x = lerpf(camera.position.x, _camera_target_x, minf(delta * 6.5, 1.0))
	camera.position.y = GameConfigScript.VIEWPORT_HEIGHT * 0.5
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

	# Frame next pads ahead before player starts aiming
	_camera_target_x = maxf(_camera_target_x, pad.position.x + CAMERA_LEAD_X)

	# Monotonic distance tracking (never increases when hopping backward)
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

	stats_updated.emit(get_distance_meters(), run_fireflies)
	landed_feedback.emit(zone, perfect_bonus, pickup_bonus, anchor_pos)


func _draw() -> void:
	var cam_left: float = camera.position.x - 900.0
	var span_w: float = 1800.0
	var water_y: float = GameConfigScript.WATER_Y
	var h: float = GameConfigScript.VIEWPORT_HEIGHT

	draw_rect(Rect2(cam_left, -200.0, span_w, water_y + 200.0), COLOR_SKY)
	draw_rect(Rect2(cam_left, water_y, span_w, h - water_y + 400.0), COLOR_WATER)
	draw_line(Vector2(cam_left, water_y), Vector2(cam_left + span_w, water_y), COLOR_WATER_LINE, 2.0)

	# Short trajectory preview dots (~30% initial arc)
	var count: int = _preview_points.size()
	for i in range(count):
		var t: float = float(i) / maxf(float(count - 1), 1.0)
		var radius: float = lerpf(5.0, 2.4, t)
		var alpha: float = lerpf(0.95, 0.28, t)
		draw_circle(_preview_points[i], radius, Color(COLOR_DOT.r, COLOR_DOT.g, COLOR_DOT.b, alpha))

	# Pull-back drag guide
	if _active_pointer_id != -2:
		var start_world: Vector2 = get_canvas_transform().affine_inverse() * _drag_start_screen
		var curr_world: Vector2 = get_canvas_transform().affine_inverse() * _drag_current_screen
		draw_circle(start_world, 5.0, COLOR_DRAG)
		draw_line(start_world, curr_world, COLOR_DRAG, 3.0)
		draw_arc(curr_world, 16.0, 0.0, TAU, 24, Color(COLOR_DRAG.r, COLOR_DRAG.g, COLOR_DRAG.b, 0.6), 2.0)
