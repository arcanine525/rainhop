class_name Ballistics
extends RefCounted

const GameConfigScript := preload("res://scripts/core/game_config.gd")

enum LandingZone {
	MISS,
	PERFECT,
	NORMAL,
	EDGE_SAVE,
}


## Converts a raw pull vector (current_pos - start_pos) into an inverted launch velocity.
## Returns Vector2.ZERO if drag distance is below the dead-zone threshold.
static func drag_to_velocity(drag_vec: Vector2) -> Vector2:
	var drag_len: float = drag_vec.length()
	if drag_len < GameConfigScript.DRAG_MIN_PX:
		return Vector2.ZERO

	var power_ratio: float = drag_to_power_ratio(drag_vec)
	var speed: float = lerpf(
		GameConfigScript.LAUNCH_SPEED_MIN,
		GameConfigScript.LAUNCH_SPEED_MAX,
		power_ratio
	)

	var pull_vec: Vector2 = -drag_vec
	var raw_angle_deg: float = rad_to_deg(atan2(-pull_vec.y, pull_vec.x))
	var angle_deg: float = clampf(
		raw_angle_deg,
		GameConfigScript.LAUNCH_ANGLE_MIN_DEG,
		GameConfigScript.LAUNCH_ANGLE_MAX_DEG
	)
	var angle_rad: float = deg_to_rad(angle_deg)
	return Vector2(cos(angle_rad) * speed, -sin(angle_rad) * speed)


static func drag_to_power_ratio(drag_vec: Vector2) -> float:
	var drag_len: float = drag_vec.length()
	if drag_len < GameConfigScript.DRAG_MIN_PX:
		return 0.0
	var span: float = maxf(GameConfigScript.DRAG_MAX_PX - GameConfigScript.DRAG_MIN_PX, 1.0)
	return clampf((drag_len - GameConfigScript.DRAG_MIN_PX) / span, 0.0, 1.0)


static func velocity_from_angle_and_power(angle_deg: float, power_ratio: float) -> Vector2:
	var clamped_power: float = clampf(power_ratio, 0.0, 1.0)
	var clamped_angle: float = clampf(
		angle_deg,
		GameConfigScript.LAUNCH_ANGLE_MIN_DEG,
		GameConfigScript.LAUNCH_ANGLE_MAX_DEG
	)
	var speed: float = lerpf(
		GameConfigScript.LAUNCH_SPEED_MIN,
		GameConfigScript.LAUNCH_SPEED_MAX,
		clamped_power
	)
	var rad: float = deg_to_rad(clamped_angle)
	return Vector2(cos(rad) * speed, -sin(rad) * speed)


## Single deterministic fixed-step integration used identically by flight and preview.
static func step_point(pos: Vector2, vel: Vector2, dt: float = GameConfigScript.FIXED_DT) -> Dictionary:
	var next_vel := Vector2(vel.x, vel.y + GameConfigScript.GRAVITY * dt)
	var next_pos := pos + next_vel * dt
	return {
		"pos": next_pos,
		"vel": next_vel,
	}


## Generates ~6 fading dots covering the initial ~30% of the trajectory only.
static func build_preview_points(origin: Vector2, launch_vel: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	if launch_vel.length_squared() <= 0.001:
		return points

	var pos: Vector2 = origin
	var vel: Vector2 = launch_vel
	for tick in range(1, GameConfigScript.PREVIEW_TICKS + 1):
		var stepped: Dictionary = step_point(pos, vel, GameConfigScript.FIXED_DT)
		pos = stepped["pos"]
		vel = stepped["vel"]
		if tick % GameConfigScript.PREVIEW_DOT_STEP == 0 or tick == GameConfigScript.PREVIEW_TICKS:
			points.append(pos)
	return points


static func classify_landing(hit_x: float, pad_center_x: float, pad_half_w: float) -> LandingZone:
	var ratio: float = absf(hit_x - pad_center_x) / maxf(pad_half_w, 1.0)
	if ratio <= GameConfigScript.RATIO_PERFECT:
		return LandingZone.PERFECT
	if ratio <= GameConfigScript.RATIO_NORMAL:
		return LandingZone.NORMAL
	if ratio <= GameConfigScript.RATIO_EDGE_SAVE:
		return LandingZone.EDGE_SAVE
	return LandingZone.MISS


## Swept segment landing check against a horizontal lily pad surface while falling downward.
static func check_landing_segment(
	prev_pos: Vector2,
	next_pos: Vector2,
	pad_center_x: float,
	pad_surface_y: float,
	pad_width: float
) -> Dictionary:
	var dy: float = next_pos.y - prev_pos.y
	if dy <= 0.0:
		return {"hit": false, "zone": LandingZone.MISS, "hit_x": next_pos.x, "alpha": 1.0}

	if prev_pos.y > pad_surface_y + 2.0 or next_pos.y < pad_surface_y:
		return {"hit": false, "zone": LandingZone.MISS, "hit_x": next_pos.x, "alpha": 1.0}

	var alpha: float = clampf((pad_surface_y - prev_pos.y) / dy, 0.0, 1.0)
	var hit_x: float = lerpf(prev_pos.x, next_pos.x, alpha)
	var zone: LandingZone = classify_landing(hit_x, pad_center_x, pad_width * 0.5)
	return {
		"hit": zone != LandingZone.MISS,
		"zone": zone,
		"hit_x": hit_x,
		"alpha": alpha,
	}


## Verifies with exact discrete physics that a clean (PERFECT or NORMAL) landing is reachable.
static func can_reach_pad(
	from_pos: Vector2,
	to_x: float,
	to_y: float,
	to_width: float,
	min_power_ratio: float = 0.25,
	max_power_ratio: float = 0.90
) -> Dictionary:
	var angle: float = 28.0
	while angle <= 76.0:
		var power: float = min_power_ratio
		while power <= max_power_ratio + 0.001:
			var vel: Vector2 = velocity_from_angle_and_power(angle, minf(power, max_power_ratio))
			var pos: Vector2 = from_pos
			for _tick in range(150):
				var stepped: Dictionary = step_point(pos, vel, GameConfigScript.FIXED_DT)
				var next_pos: Vector2 = stepped["pos"]
				var next_vel: Vector2 = stepped["vel"]
				if next_vel.y > 0.0:
					var res: Dictionary = check_landing_segment(pos, next_pos, to_x, to_y, to_width)
					if res["hit"] and (res["zone"] == LandingZone.PERFECT or res["zone"] == LandingZone.NORMAL):
						return {
							"reachable": true,
							"angle_deg": angle,
							"power_ratio": minf(power, max_power_ratio),
						}
				pos = next_pos
				vel = next_vel
				if pos.y > GameConfigScript.WATER_Y + 40.0 or pos.x > to_x + to_width:
					break
			power += 0.03
		angle += 3.0
	return {"reachable": false}
