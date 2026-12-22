class_name GameWorld
extends Node2D

signal state_changed(game_state: int)
signal stats_updated(distance_m: float, run_fireflies: int)
signal landed_feedback(zone: int, firefly_delta: int, world_pos: Vector2)
signal run_ended(loss_reason: int, distance_m: float, run_fireflies: int)

const GameConfigScript := preload("res://scripts/core/game_config.gd")
const RainhopStateScript := preload("res://scripts/core/game_state.gd")
const BallisticsScript := preload("res://scripts/core/ballistics.gd")
const FrogScene := preload("res://scenes/entities/frog.tscn")
const LilyPadScene := preload("res://scenes/entities/lily_pad.tscn")

const COLOR_SKY := Color("#071e21")
const COLOR_WATER := Color("#0f3f40")
const COLOR_WATER_LINE := Color("#9adbc8", 0.35)
const COLOR_DOT := Color("#ffe9a8")
const COLOR_DRAG := Color("#9adbc8")

var state = RainhopStateScript.new()
var frog: Node2D
var pads: Array = []
var current_pad: Node2D = null

var start_x: float = 140.0
var max_reached_x: float = 140.0
var run_fireflies: int = 0
var hud_top_block_y: float = 96.0

var _active_pointer_id: int = -2 # -2 none, -1 mouse, >=0 touch index
var _drag_start_screen: Vector2 = Vector2.ZERO
var _drag_current_screen: Vector2 = Vector2.ZERO
var _pending_launch_vel: Vector2 = Vector2.ZERO
var _has_pending_launch: bool = false
var _preview_points: PackedVector2Array = PackedVector2Array()
var _pads_container: Node2D


func _ready() -> void:
	_pads_container = Node2D.new()
	_pads_container.name = "Pads"
	_pads_container.z_index = 10
	add_child(_pads_container)

	frog = FrogScene.instantiate()
	add_child(frog)

	reset_run()


func reset_run() -> void:
	state.reset()
	_clear_drag()
	_has_pending_launch = false
	_pending_launch_vel = Vector2.ZERO

	for pad in pads:
		if is_instance_valid(pad):
			pad.queue_free()
	pads.clear()
	current_pad = null

	start_x = 140.0
	max_reached_x = start_x
	run_fireflies = 0

	_spawn_initial_pads()
	current_pad = pads[0]
	frog.reset_on_pad(Vector2(current_pad.position.x, current_pad.get_surface_y()))

	state_changed.emit(state.game_state)
	stats_updated.emit(0.0, 0)
	queue_redraw()


func _spawn_initial_pads() -> void:
	# Starter test track for P0.2 (replaced with procedural LevelGenerator in P0.3)
	var specs := [
		{"x": 140.0, "y": 560.0, "w": GameConfigScript.PAD_WIDTH_START, "safe": true, "risky": false},
		{"x": 340.0, "y": 520.0, "w": GameConfigScript.PAD_WIDTH_SAFE, "safe": false, "risky": false},
		{"x": 540.0, "y": 480.0, "w": GameConfigScript.PAD_WIDTH_SAFE, "safe": false, "risky": false},
		{"x": 760.0, "y": 530.0, "w": GameConfigScript.PAD_WIDTH_RISKY, "safe": false, "risky": true},
		{"x": 960.0, "y": 470.0, "w": GameConfigScript.PAD_WIDTH_SAFE, "safe": false, "risky": false},
	]
	for i in range(specs.size()):
		var s: Dictionary = specs[i]
		var pad := LilyPadScene.instantiate()
		_pads_container.add_child(pad)
		pad.setup(i, Vector2(s["x"], s["y"]), s["w"], s["safe"], s["risky"])
		pads.append(pad)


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
			return # Ignore 2nd+ finger completely
		if event.position.y < hud_top_block_y:
			return
		if not state.begin_aim():
			return
		_active_pointer_id = event.index
		_drag_start_screen = event.position
		_drag_current_screen = event.position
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
	_clear_drag()
	if vel.length_squared() <= 0.001:
		state.cancel_aim()
		frog.clear_aim_state()
		queue_redraw()
		return
	_pending_launch_vel = vel
	_has_pending_launch = true
	queue_redraw()


func _physics_process(delta: float) -> void:
	if state.game_state == RainhopStateScript.GameState.PAUSED or state.game_state == RainhopStateScript.GameState.GAME_OVER:
		return

	# Tie-breaker: process queued launch BEFORE checking same-tick pad sink
	if _has_pending_launch:
		_has_pending_launch = false
		if state.launch():
			if current_pad != null:
				current_pad.on_frog_departed()
			frog.launch(_pending_launch_vel)
			state_changed.emit(state.game_state)
		_pending_launch_vel = Vector2.ZERO

	# Update pads
	var current_pad_just_sunk := false
	for pad in pads:
		if is_instance_valid(pad):
			var sunk_now: bool = pad.step_pad(delta)
			if sunk_now and pad == current_pad:
				current_pad_just_sunk = true

	if state.frog_state == RainhopStateScript.FrogState.AIRBORNE:
		var prev_pos: Vector2 = frog.position
		var next_pos: Vector2 = frog.step_flight(GameConfigScript.FIXED_DT)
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
		# Frog perched or aiming on current pad: follow pad vertical motion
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

	if pad.position.x > max_reached_x:
		max_reached_x = pad.position.x

	var firefly_delta: int = 0
	if zone == BallisticsScript.LandingZone.PERFECT and not pad.perfect_awarded and not pad.is_safe_start:
		pad.perfect_awarded = true
		firefly_delta += GameConfigScript.FIREFLIES_PERFECT_BONUS

	if firefly_delta > 0:
		run_fireflies += firefly_delta

	stats_updated.emit(get_distance_meters(), run_fireflies)
	landed_feedback.emit(zone, firefly_delta, anchor_pos)


func _draw() -> void:
	var w: float = GameConfigScript.VIEWPORT_WIDTH
	var h: float = GameConfigScript.VIEWPORT_HEIGHT
	var water_y: float = GameConfigScript.WATER_Y

	draw_rect(Rect2(-200.0, 0.0, 3000.0, water_y), COLOR_SKY)
	draw_rect(Rect2(-200.0, water_y, 3000.0, h - water_y + 200.0), COLOR_WATER)
	draw_line(Vector2(-200.0, water_y), Vector2(2800.0, water_y), COLOR_WATER_LINE, 2.0)

	# Draw short trajectory preview dots
	var count: int = _preview_points.size()
	for i in range(count):
		var t: float = float(i) / maxf(float(count - 1), 1.0)
		var radius: float = lerpf(5.0, 2.4, t)
		var alpha: float = lerpf(0.95, 0.28, t)
		draw_circle(_preview_points[i], radius, Color(COLOR_DOT.r, COLOR_DOT.g, COLOR_DOT.b, alpha))

	# Draw pull-back drag guide
	if _active_pointer_id != -2:
		var start_world: Vector2 = get_canvas_transform().affine_inverse() * _drag_start_screen
		var curr_world: Vector2 = get_canvas_transform().affine_inverse() * _drag_current_screen
		draw_circle(start_world, 5.0, COLOR_DRAG)
		draw_line(start_world, curr_world, COLOR_DRAG, 3.0)
		draw_arc(curr_world, 16.0, 0.0, TAU, 24, Color(COLOR_DRAG.r, COLOR_DRAG.g, COLOR_DRAG.b, 0.6), 2.0)
