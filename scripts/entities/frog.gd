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

# Active cosmetic skin colors (default: Ếch Ngọc, overridden by P2.1 CosmeticsCatalog)
var col_body: Color = Color("#4da97b")
var col_body_dark: Color = Color("#347a57")
var col_belly: Color = Color("#cde8c2")
var col_spot: Color = Color("#2a634c")
var col_eye: Color = Color("#f7f3e2")
var col_pupil: Color = Color("#12312f")
var col_cheek: Color = Color("#e8896b", 0.45)
var accessory: String = "none" # "none" | "lotus_petal" | "leaf_crown"

var velocity: Vector2 = Vector2.ZERO
var pose: Pose = Pose.IDLE
var aim_power: float = 0.0
var aim_angle_rad: float = -0.9
var reduced_motion: bool = false

var _time: float = 0.0
var _edge_timer: float = 0.0
var _blink_timer: float = 2.8


func apply_skin(skin: Dictionary) -> void:
	col_body = skin.get("body", Color("#4da97b"))
	col_body_dark = skin.get("body_dark", Color("#347a57"))
	col_belly = skin.get("belly", Color("#cde8c2"))
	col_spot = skin.get("spot", Color("#2a634c"))
	col_cheek = skin.get("cheek", Color("#e8896b", 0.45))
	accessory = skin.get("accessory", "none")
	queue_redraw()


func reset_on_pad(pad_pos: Vector2) -> void:
	position = pad_pos
	velocity = Vector2.ZERO
	pose = Pose.IDLE
	aim_power = 0.0
	_edge_timer = 0.0
	rotation = 0.0
	queue_redraw()


func set_aim_state(power_ratio: float, launch_vel: Vector2 = Vector2.ZERO) -> void:
	pose = Pose.AIM_CROUCH
	aim_power = clampf(power_ratio, 0.0, 1.0)
	if launch_vel.length_squared() > 1.0:
		aim_angle_rad = launch_vel.angle()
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
	_time += dt
	var stepped: Dictionary = BallisticsScript.step_point(position, velocity, dt)
	position = stepped["pos"]
	velocity = stepped["vel"]
	pose = Pose.JUMP_UP if velocity.y < 0.0 else Pose.FALL_DOWN
	rotation = clampf(atan2(velocity.y, maxf(velocity.x, 90.0)) * 0.48, -0.45, 0.55)
	queue_redraw()
	return position


func on_landed(anchor_pos: Vector2, is_edge_save: bool) -> void:
	position = anchor_pos
	velocity = Vector2.ZERO
	rotation = 0.0
	aim_power = 0.0
	if is_edge_save:
		pose = Pose.EDGE_SAVE
		_edge_timer = 0.42
	else:
		pose = Pose.IDLE
		_edge_timer = 0.0
	queue_redraw()


func on_splash() -> void:
	pose = Pose.SPLASH
	rotation = 0.0
	queue_redraw()


func step_idle(dt: float) -> void:
	_time += dt
	_blink_timer -= dt
	if _blink_timer <= -0.14:
		_blink_timer = 3.2
	if _edge_timer > 0.0:
		_edge_timer -= dt
		if _edge_timer <= 0.0 and pose == Pose.EDGE_SAVE:
			pose = Pose.IDLE
	queue_redraw()


func _draw_ellipse(center: Vector2, rx: float, ry: float, col: Color, segments: int = 20) -> void:
	var pts := PackedVector2Array()
	pts.resize(segments)
	for i in range(segments):
		var a: float = TAU * float(i) / float(segments)
		pts[i] = center + Vector2(cos(a) * rx, sin(a) * ry)
	draw_colored_polygon(pts, col)


func _draw() -> void:
	if pose == Pose.SPLASH:
		# Water splash droplets on loss
		for i in range(6):
			var ang: float = -PI * 0.15 - PI * 0.7 * (float(i) / 5.0)
			var dist: float = 16.0 + float((i % 2) * 8)
			draw_circle(Vector2(cos(ang) * dist, sin(ang) * dist - 6.0), 4.0, Color("#9adbc8", 0.8))
		_draw_ellipse(Vector2(0.0, 2.0), 26.0, 6.0, Color("#9adbc8", 0.5))
		return

	var sx := 1.0
	var sy := 1.0
	var body_y := -18.0
	var lean_x := 0.0

	match pose:
		Pose.IDLE:
			var breath: float = 0.0 if reduced_motion else sin(_time * 3.0) * 0.03
			sx = 1.0 + breath
			sy = 1.0 - breath
		Pose.AIM_CROUCH:
			sx = 1.0 + aim_power * 0.22
			sy = 1.0 - aim_power * 0.30
			body_y = -18.0 * sy + 1.5
			lean_x = -aim_power * 4.5
		Pose.JUMP_UP:
			sx = 1.18
			sy = 0.84
			body_y = -16.0
		Pose.FALL_DOWN:
			sx = 0.94
			sy = 1.08
			body_y = -18.0
		Pose.EDGE_SAVE:
			var wob: float = 0.0 if reduced_motion else sin(_time * 32.0) * 0.12
			draw_set_transform(Vector2.ZERO, wob, Vector2.ONE)

	# Back & front legs depending on pose
	if pose == Pose.JUMP_UP:
		# Stretched back legs kicking behind
		draw_line(Vector2(-10.0, -10.0), Vector2(-28.0, 4.0), col_body_dark, 5.2, true)
		draw_line(Vector2(-14.0, -6.0), Vector2(-24.0, 10.0), col_body_dark, 4.4, true)
		draw_line(Vector2(12.0, -12.0), Vector2(24.0, -4.0), col_body_dark, 4.2, true)
	elif pose == Pose.FALL_DOWN:
		# Legs extending down to catch the next leaf
		draw_line(Vector2(-10.0, -8.0), Vector2(-18.0, 6.0), col_body_dark, 4.8, true)
		draw_line(Vector2(10.0, -8.0), Vector2(18.0, 6.0), col_body_dark, 4.8, true)
	elif pose == Pose.EDGE_SAVE:
		# Waving front arms for balance
		draw_line(Vector2(-14.0, -16.0), Vector2(-26.0, -24.0), col_body_dark, 4.2, true)
		draw_line(Vector2(14.0, -16.0), Vector2(26.0, -24.0), col_body_dark, 4.2, true)
		_draw_ellipse(Vector2(-12.0, -6.0), 8.0, 6.0, col_body_dark)
	else:
		# Folded sitting hind leg + front feet planted cleanly at y = 0
		_draw_ellipse(Vector2(-14.0 + lean_x, -7.0), 10.5, 7.2 * sy, col_body_dark)
		draw_line(Vector2(-18.0 + lean_x, -1.0), Vector2(-25.0 + lean_x, 0.0), col_spot, 3.0, true)
		draw_line(Vector2(-6.0 + lean_x, -6.0), Vector2(-4.0 + lean_x, 0.0), col_body_dark, 4.2, true)
		draw_line(Vector2(11.0 + lean_x, -6.0), Vector2(13.0 + lean_x, 0.0), col_body_dark, 4.2, true)

	# Main torso + belly + spots
	var torso_c := Vector2(lean_x, body_y)
	_draw_ellipse(torso_c + Vector2(0.0, 2.0), 21.0 * sx, 16.5 * sy, col_body_dark)
	_draw_ellipse(torso_c, 20.5 * sx, 15.8 * sy, col_body)
	_draw_ellipse(torso_c + Vector2(3.5 * sx, 5.0 * sy), 12.5 * sx, 9.2 * sy, col_belly)

	# Organic back spots
	draw_circle(torso_c + Vector2(-9.5 * sx, -4.5 * sy), 2.7, Color(col_spot.r, col_spot.g, col_spot.b, 0.6))
	draw_circle(torso_c + Vector2(-4.0 * sx, -8.5 * sy), 2.0, Color(col_spot.r, col_spot.g, col_spot.b, 0.55))
	draw_circle(torso_c + Vector2(-13.0 * sx, 1.5 * sy), 1.9, Color(col_spot.r, col_spot.g, col_spot.b, 0.5))

	# Head bumps + big expressive white eyes
	var eye_y: float = torso_c.y - 13.5 * sy
	var eye_left := Vector2(torso_c.x - 4.0 * sx, eye_y)
	var eye_right := Vector2(torso_c.x + 10.5 * sx, eye_y)
	var is_blinking: bool = (pose == Pose.IDLE and _blink_timer <= 0.0)
	var eye_scale: float = 1.15 if pose == Pose.EDGE_SAVE else 1.0

	for ep in [eye_left, eye_right]:
		draw_circle(ep, 7.6 * eye_scale, col_body)
		if is_blinking:
			draw_line(ep + Vector2(-4.0, 0.0), ep + Vector2(4.0, 0.0), col_pupil, 2.0, true)
		else:
			draw_circle(ep + Vector2(0.4, -0.5), 5.6 * eye_scale, col_eye)
			var look := Vector2(1.4, -0.3)
			if pose == Pose.AIM_CROUCH:
				look = Vector2(cos(aim_angle_rad), sin(aim_angle_rad)) * 2.0
			elif pose == Pose.EDGE_SAVE:
				look = Vector2(0.0, 0.0)
			draw_circle(ep + look, 2.8, col_pupil)
			draw_circle(ep + look + Vector2(1.1, -1.2), 1.1, Color.WHITE)

	# Smile & rosy cheeks
	var mouth_y: float = torso_c.y - 3.0 * sy
	if pose == Pose.EDGE_SAVE:
		draw_circle(Vector2(torso_c.x + 5.0 * sx, mouth_y + 1.0), 2.8, col_spot)
	else:
		draw_arc(Vector2(torso_c.x + 4.5 * sx, mouth_y - 1.5), 5.2, 0.25, PI - 0.25, 10, col_spot, 1.8, true)
	draw_circle(Vector2(torso_c.x - 2.5 * sx, mouth_y + 1.0), 2.8, col_cheek)
	draw_circle(Vector2(torso_c.x + 12.5 * sx, mouth_y + 1.0), 2.8, col_cheek)

	# Optional P2.1 cosmetics (purely visual!)
	if accessory == "lotus_petal":
		var ac := Vector2(torso_c.x + 3.0 * sx, eye_y - 7.5)
		_draw_ellipse(ac, 6.0, 3.6, Color("#f2ead8"))
		_draw_ellipse(ac + Vector2(-4.0, 1.0), 3.8, 2.4, Color("#e8a8b8"))
		_draw_ellipse(ac + Vector2(4.0, 1.0), 3.8, 2.4, Color("#e8a8b8"))
		draw_circle(ac + Vector2(0.0, -0.5), 1.6, Color("#f5c451"))
	elif accessory == "leaf_crown":
		var cr := Vector2(torso_c.x + 3.0 * sx, eye_y - 7.0)
		var pts := PackedVector2Array([
			cr + Vector2(-8.0, 2.0),
			cr + Vector2(-6.0, -6.0),
			cr + Vector2(-1.5, -1.0),
			cr + Vector2(1.0, -8.0),
			cr + Vector2(4.0, -1.0),
			cr + Vector2(8.0, -6.0),
			cr + Vector2(8.0, 2.0),
		])
		draw_colored_polygon(pts, Color("#f5c451"))
		draw_polyline(pts, Color("#ffe9a8"), 1.3, true)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
