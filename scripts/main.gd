extends Node2D

const GameConfigScript := preload("res://scripts/core/game_config.gd")
const RainhopStateScript := preload("res://scripts/core/game_state.gd")

const COLOR_SKY := Color("#071e21")
const COLOR_WATER := Color("#0f3f40")
const COLOR_WATER_LINE := Color("#9adbc8", 0.35)
const COLOR_STEM := Color("#4da374")
const COLOR_PAD := Color("#7fc98f")
const COLOR_PAD_RIM := Color("#b9e6c3")
const COLOR_FROG := Color("#3f9a82")
const COLOR_GOLD := Color("#f5c451")
const COLOR_CREAM := Color("#f2ead8")

var state = RainhopStateScript.new()
var _hud_layer: CanvasLayer
var _status_label: Label


func _ready() -> void:
	_setup_placeholder_hud()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if state.pause():
			_update_status_text()


func _setup_placeholder_hud() -> void:
	_hud_layer = CanvasLayer.new()
	add_child(_hud_layer)

	var safe_top := 28.0
	var safe_rect := DisplayServer.get_display_safe_area()
	if safe_rect.position.y > 0:
		safe_top = max(safe_top, float(safe_rect.position.y))

	_status_label = Label.new()
	_status_label.position = Vector2(24.0, safe_top)
	_status_label.add_theme_color_override("font_color", COLOR_CREAM)
	_hud_layer.add_child(_status_label)
	_update_status_text()


func _update_status_text() -> void:
	if _status_label == null:
		return
	var state_name: String = RainhopStateScript.GameState.keys()[state.game_state]
	_status_label.text = "RAINHOP · 0,0 m  [%s]" % state_name


func _draw() -> void:
	var w: float = GameConfigScript.VIEWPORT_WIDTH
	var h: float = GameConfigScript.VIEWPORT_HEIGHT
	var water_y: float = GameConfigScript.WATER_Y

	# Night pond sky + bottom water kill-plane & drag zone
	draw_rect(Rect2(0.0, 0.0, w, water_y), COLOR_SKY)
	draw_rect(Rect2(0.0, water_y, w, h - water_y), COLOR_WATER)
	draw_line(Vector2(0.0, water_y), Vector2(w, water_y), COLOR_WATER_LINE, 2.0)

	# Placeholder Pad 0 (safe start pad, 2D side-view on stem)
	var pad_pos := Vector2(140.0, 560.0)
	var pad_w: float = GameConfigScript.PAD_WIDTH_START
	draw_line(Vector2(pad_pos.x, pad_pos.y + 8.0), Vector2(pad_pos.x, water_y + 24.0), COLOR_STEM, 6.0)
	draw_rect(Rect2(pad_pos.x - pad_w * 0.5, pad_pos.y, pad_w, 16.0), COLOR_PAD)
	draw_line(
		Vector2(pad_pos.x - pad_w * 0.5, pad_pos.y),
		Vector2(pad_pos.x + pad_w * 0.5, pad_pos.y),
		COLOR_PAD_RIM,
		3.0
	)

	# Placeholder Frog sitting on Pad 0
	draw_circle(Vector2(pad_pos.x, pad_pos.y - 20.0), 20.0, COLOR_FROG)
	draw_circle(Vector2(pad_pos.x + 8.0, pad_pos.y - 30.0), 5.0, COLOR_CREAM)

	# Placeholder Next Pad (far pad with firefly preview)
	var next_pos := Vector2(390.0, 480.0)
	var next_w: float = GameConfigScript.PAD_WIDTH_RISKY
	draw_line(Vector2(next_pos.x, next_pos.y + 8.0), Vector2(next_pos.x, water_y + 24.0), COLOR_STEM, 4.0)
	draw_rect(Rect2(next_pos.x - next_w * 0.5, next_pos.y, next_w, 14.0), COLOR_PAD)
	draw_circle(Vector2(next_pos.x, next_pos.y - 36.0), 7.0, COLOR_GOLD)
