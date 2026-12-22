class_name PondBackground
extends Node2D

const GameConfigScript := preload("res://scripts/core/game_config.gd")

var camera_x: float = 280.0
var reduced_motion: bool = false

# Active biome palette (smoothly interpolated in P2.2)
var sky_top: Color = Color("#071e21")
var sky_mid: Color = Color("#0c3034")
var sky_bot: Color = Color("#124546")
var water_top: Color = Color("#155048")
var water_mid: Color = Color("#0e3a3c")
var water_bot: Color = Color("#071e21")
var reed_color: Color = Color("#09282b")
var moon_color: Color = Color("#cfeee2")
var water_rim: Color = Color("#9adbc8")
var firefly_glow: Color = Color("#f5c451")
var firefly_core: Color = Color("#ffe9a8")
var ambient_firefly_count: int = 8
var rain_opacity: float = 0.18

var _target_palette: Dictionary = {}
var _time: float = 0.0
var _stars: Array = []
var _raindrops: Array = []
var _ambient_flies: Array = []


func _ready() -> void:
	z_index = -30
	_init_procedural_elements()


func _init_procedural_elements() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4201
	_stars.clear()
	for _i in range(26):
		_stars.append({
			"x": rng.randf_range(0.0, 900.0),
			"y": rng.randf_range(26.0, 310.0),
			"r": rng.randf_range(0.9, 1.8),
			"phase": rng.randf_range(0.0, TAU),
		})
	_raindrops.clear()
	for _i in range(34):
		_raindrops.append({
			"x": rng.randf_range(0.0, 900.0),
			"y": rng.randf_range(0.0, GameConfigScript.WATER_Y),
			"speed": rng.randf_range(260.0, 410.0),
			"len": rng.randf_range(12.0, 22.0),
		})
	_ambient_flies.clear()
	for _i in range(22):
		_ambient_flies.append({
			"x": rng.randf_range(0.0, 900.0),
			"y": rng.randf_range(210.0, GameConfigScript.WATER_Y - 70.0),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.8, 1.7),
		})


func set_target_palette(palette: Dictionary, instant: bool = false) -> void:
	_target_palette = palette
	if instant:
		_apply_palette_lerp(1.0)


func _apply_palette_lerp(weight: float) -> void:
	if _target_palette.is_empty():
		return
	sky_top = sky_top.lerp(_target_palette["sky_top"], weight)
	sky_mid = sky_mid.lerp(_target_palette["sky_mid"], weight)
	sky_bot = sky_bot.lerp(_target_palette["sky_bot"], weight)
	water_top = water_top.lerp(_target_palette["water_top"], weight)
	water_mid = water_mid.lerp(_target_palette["water_mid"], weight)
	water_bot = water_bot.lerp(_target_palette["water_bot"], weight)
	reed_color = reed_color.lerp(_target_palette["reed_color"], weight)
	moon_color = moon_color.lerp(_target_palette["moon_color"], weight)
	water_rim = water_rim.lerp(_target_palette["water_rim"], weight)
	ambient_firefly_count = int(_target_palette.get("ambient_fireflies", 8))
	rain_opacity = lerpf(rain_opacity, float(_target_palette.get("rain_opacity", 0.18)), weight)


func _process(delta: float) -> void:
	_time += delta
	if not _target_palette.is_empty():
		_apply_palette_lerp(minf(delta * 1.4, 1.0))
	if not reduced_motion:
		for drop in _raindrops:
			drop["y"] += drop["speed"] * delta
			drop["x"] -= drop["speed"] * 0.16 * delta
			if drop["y"] > GameConfigScript.WATER_Y:
				drop["y"] = -20.0
				drop["x"] = fposmod(drop["x"] + 217.0, 900.0)
	queue_redraw()


func _draw() -> void:
	var view_w: float = 1200.0
	var left_x: float = camera_x - view_w * 0.5
	var water_y: float = GameConfigScript.WATER_Y
	var total_h: float = GameConfigScript.VIEWPORT_HEIGHT + 300.0

	# Sky layered bands (smooth night gradient)
	var sky_steps := 12
	for i in range(sky_steps):
		var t0: float = float(i) / float(sky_steps)
		var t1: float = float(i + 1) / float(sky_steps)
		var col: Color = sky_top.lerp(sky_mid, t0 * 2.0) if t0 < 0.5 else sky_mid.lerp(sky_bot, (t0 - 0.5) * 2.0)
		var y0: float = -120.0 + (water_y + 120.0) * t0
		var y1: float = -120.0 + (water_y + 120.0) * t1 + 1.0
		draw_rect(Rect2(left_x, y0, view_w, y1 - y0), col)

	# Soft moon + glow (very slow parallax)
	var moon_x: float = camera_x + 150.0 - fposmod(camera_x * 0.03, 900.0) * 0.15
	var moon_pos := Vector2(moon_x, 128.0)
	draw_circle(moon_pos, 118.0, Color(water_rim.r, water_rim.g, water_rim.b, 0.07))
	draw_circle(moon_pos, 68.0, Color(water_rim.r, water_rim.g, water_rim.b, 0.13))
	draw_circle(moon_pos, 29.0, Color(moon_color.r, moon_color.g, moon_color.b, 0.92))
	draw_circle(moon_pos + Vector2(-8.0, -6.0), 5.5, Color(water_rim.r, water_rim.g, water_rim.b, 0.35))
	draw_circle(moon_pos + Vector2(9.0, 7.0), 3.8, Color(water_rim.r, water_rim.g, water_rim.b, 0.28))

	# Twinkling stars (parallax 0.06x)
	for st in _stars:
		var sx: float = left_x + fposmod(st["x"] - camera_x * 0.06, 900.0) + 150.0
		var twinkle: float = 0.45 if reduced_motion else 0.28 + 0.32 * (0.5 + 0.5 * sin(_time * 1.9 + st["phase"]))
		draw_circle(Vector2(sx, st["y"]), st["r"], Color(moon_color.r, moon_color.g, moon_color.b, twinkle))

	# Distant garden bank & swaying reeds (parallax 0.22x, infinite loop)
	var reed_span := 900.0
	var reed_offset: float = fposmod(camera_x * 0.22, reed_span)
	var base_start: float = left_x - reed_offset - 120.0
	for k in range(18):
		var rx: float = base_start + float(k) * 82.0
		var sway: float = 0.0 if reduced_motion else sin(_time * 1.1 + float(k) * 0.7) * 5.0
		var tall: float = 110.0 + float((k * 37) % 75)
		var tip := Vector2(rx + sway, water_y - tall)
		draw_line(Vector2(rx, water_y + 4.0), tip, reed_color, 3.6)
		if k % 2 == 0:
			draw_circle(tip + Vector2(0.0, 6.0), 4.6, reed_color)
			draw_circle(tip + Vector2(0.0, 14.0), 4.6, reed_color)
		# Companion thin blade
		var tip2 := Vector2(rx + 14.0 + sway * 0.7, water_y - tall * 0.72)
		draw_line(Vector2(rx + 12.0, water_y + 4.0), tip2, reed_color, 2.4)

	# Ambient background fireflies (far & subtle, never confused with pickup fireflies)
	var fly_count: int = mini(ambient_firefly_count, _ambient_flies.size())
	for i in range(fly_count):
		var fl: Dictionary = _ambient_flies[i]
		var fx: float = left_x + fposmod(fl["x"] - camera_x * 0.35, 900.0) + 150.0
		var fy: float = fl["y"] + (0.0 if reduced_motion else sin(_time * fl["speed"] + fl["phase"]) * 12.0)
		var pulse: float = 0.45 if reduced_motion else 0.25 + 0.45 * (0.5 + 0.5 * sin(_time * 2.4 + fl["phase"]))
		draw_circle(Vector2(fx, fy), 9.0, Color(firefly_glow.r, firefly_glow.g, firefly_glow.b, pulse * 0.25))
		draw_circle(Vector2(fx, fy), 2.1, Color(firefly_core.r, firefly_core.g, firefly_core.b, pulse * 0.85))

	# Sparse diagonal night rain streaks
	var active_rain: int = 12 if reduced_motion else _raindrops.size()
	var rain_col := Color(water_rim.r, water_rim.g, water_rim.b, rain_opacity)
	for i in range(active_rain):
		var drop: Dictionary = _raindrops[i]
		var dx: float = left_x + fposmod(drop["x"] - camera_x * 0.45, 900.0) + 150.0
		var dy: float = drop["y"]
		draw_line(Vector2(dx, dy), Vector2(dx - 3.0, dy + drop["len"]), rain_col, 1.3)

	# Water plane below WATER_Y (layered depth gradient)
	var water_h: float = total_h - water_y
	var w_steps := 8
	for i in range(w_steps):
		var t0: float = float(i) / float(w_steps)
		var t1: float = float(i + 1) / float(w_steps)
		var col: Color = water_top.lerp(water_mid, t0 * 2.0) if t0 < 0.5 else water_mid.lerp(water_bot, (t0 - 0.5) * 2.0)
		var y0: float = water_y + water_h * t0
		var y1: float = water_y + water_h * t1 + 1.0
		draw_rect(Rect2(left_x, y0, view_w, y1 - y0), col)

	# Horizon shimmer line & soft water ripples
	draw_line(Vector2(left_x, water_y), Vector2(left_x + view_w, water_y), Color(water_rim.r, water_rim.g, water_rim.b, 0.34), 2.5)
	for r_idx in range(7):
		var rip_x: float = left_x + fposmod(float(r_idx) * 165.0 - camera_x * 0.65, 1100.0) + 40.0
		var rip_y: float = water_y + 24.0 + float((r_idx * 29) % 130)
		var rip_w: float = 34.0 + float((r_idx * 19) % 38)
		var alpha: float = 0.14 if reduced_motion else 0.10 + 0.08 * sin(_time * 1.6 + float(r_idx))
		draw_line(Vector2(rip_x - rip_w, rip_y), Vector2(rip_x + rip_w, rip_y), Color(water_rim.r, water_rim.g, water_rim.b, alpha), 1.8)
