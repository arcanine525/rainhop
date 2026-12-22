class_name Frog
extends Node2D

const GameConfigScript := preload("res://scripts/core/game_config.gd")
const BallisticsScript := preload("res://scripts/core/ballistics.gd")

enum Pose {
	IDLE,
	AIM_CROUCH,
	JUMP_UP,
	FALL_DOWN,
	EDGE_SAVE,
	SPLASH,
}

const COLOR_BODY := Color("#3f9a82")
const COLOR_BELLY := Color("#cde8c2")
const COLOR_EYE := Color("#f7f3e2")
const COLOR_PUPIL := Color("#12312f")

var velocity: Vector2 = Vector2.ZERO
var pose: Pose = Pose.IDLE
var aim_power: float = 0.0
var _edge_timer: float = 0.0


func reset_on_pad(pad_pos: Vector2) -> void:
	position = pad_pos
	velocity = Vector2.ZERO
	pose = Pose.IDLE
	aim_power = 0.0
	_edge_timer = 0.0
	rotation = 0.0
	queue_redraw()


func set_aim_state(power_ratio: float) -> void:
	pose = Pose.AIM_CROUCH
	aim_power = clampf(power_ratio, 0.0, 1.0)
	rotation = 0.0
	queue_redraw()


func clear_aim_state() -> void:
	if pose == Pose.AIM_CROUCH:
		pose = Pose.IDLE
		aim_power = 0.0
		queue_redraw()


func launch(launch_vel: Vector2) -> void:
	velocity = launch_vel
	pose = Pose.JUMP_UP
	aim_power = 0.0
	queue_redraw()


func step_flight(dt: float = GameConfigScript.FIXED_DT) -> Vector2:
	var stepped: Dictionary = BallisticsScript.step_point(position, velocity, dt)
	position = stepped["pos"]
	velocity = stepped["vel"]
	pose = Pose.JUMP_UP if velocity.y < 0.0 else Pose.FALL_DOWN
	rotation = clampf(atan2(velocity.y, maxf(velocity.x, 80.0)) * 0.45, -0.45, 0.55)
	queue_redraw()
	return position


func on_landed(anchor_pos: Vector2, is_edge_save: bool) -> void:
	position = anchor_pos
	velocity = Vector2.ZERO
	rotation = 0.0
	aim_power = 0.0
	if is_edge_save:
		pose = Pose.EDGE_SAVE
		_edge_timer = 0.35
	else:
		pose = Pose.IDLE
		_edge_timer = 0.0
	queue_redraw()


func on_splash() -> void:
	pose = Pose.SPLASH
	rotation = 0.0
	queue_redraw()


func step_idle(dt: float) -> void:
	if _edge_timer > 0.0:
		_edge_timer -= dt
		if _edge_timer <= 0.0 and pose == Pose.EDGE_SAVE:
			pose = Pose.IDLE
			queue_redraw()


func _draw() -> void:
	var squash_y: float = 1.0 - aim_power * 0.28 if pose == Pose.AIM_CROUCH else 1.0
	var stretch_x: float = 1.0 + aim_power * 0.18 if pose == Pose.AIM_CROUCH else 1.0
	var r_x: float = 20.0 * stretch_x
	var r_y: float = 17.0 * squash_y
	var center := Vector2(0.0, -r_y)

	draw_set_transform(center, 0.0, Vector2(r_x / 20.0, r_y / 20.0))
	draw_circle(Vector2.ZERO, 20.0, COLOR_BODY)
	draw_circle(Vector2(2.0, 5.0), 11.0, COLOR_BELLY)
	draw_circle(Vector2(-6.0, -14.0), 5.5, COLOR_EYE)
	draw_circle(Vector2(7.0, -14.0), 5.5, COLOR_EYE)
	draw_circle(Vector2(-5.0, -14.0), 2.5, COLOR_PUPIL)
	draw_circle(Vector2(8.0, -14.0), 2.5, COLOR_PUPIL)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
