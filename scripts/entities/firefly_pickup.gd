class_name FireflyPickup
extends Node2D

const COLOR_GLOW := Color("#f5c451")
const COLOR_CORE := Color("#ffe9a8")

var collected: bool = false
var reduced_motion: bool = false
var _time: float = 0.0
var _phase: float = 0.0


func reset_pickup(phase_offset: float = 0.0) -> void:
	collected = false
	visible = true
	_time = 0.0
	_phase = phase_offset
	queue_redraw()


func collect() -> bool:
	if collected:
		return false
	collected = true
	visible = false
	return true


func _process(delta: float) -> void:
	if collected or not visible:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	if collected:
		return
	var bob1: float = 0.0 if reduced_motion else sin(_time * 2.8 + _phase) * 5.0
	var bob2: float = 0.0 if reduced_motion else cos(_time * 3.4 + _phase + 1.1) * 4.5
	var drift2: float = 0.0 if reduced_motion else sin(_time * 1.9 + _phase) * 4.0
	var pulse: float = 1.0 if reduced_motion else 0.88 + 0.14 * sin(_time * 4.5 + _phase)

	# Primary firefly (+2 cluster represented by a warm glowing pair)
	var p1 := Vector2(-6.0, bob1)
	var p2 := Vector2(8.0 + drift2, -7.0 + bob2)

	for p in [p1, p2]:
		draw_circle(p, 16.0 * pulse, Color(COLOR_GLOW.r, COLOR_GLOW.g, COLOR_GLOW.b, 0.16))
		draw_circle(p, 9.0 * pulse, Color(COLOR_GLOW.r, COLOR_GLOW.g, COLOR_GLOW.b, 0.36))
		draw_circle(p, 3.6, COLOR_CORE)
