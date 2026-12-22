extends Node2D

const GameConfigScript := preload("res://scripts/core/game_config.gd")
const RainhopStateScript := preload("res://scripts/core/game_state.gd")
const GameWorldScene := preload("res://scenes/world/game_world.tscn")

const COLOR_CREAM := Color("#f2ead8")
const COLOR_GOLD := Color("#f5c451")

var world: Node2D
var _hud_layer: CanvasLayer
var _distance_label: Label
var _firefly_label: Label
var _game_over_panel: Control
var _loss_label: Label


func _ready() -> void:
	world = GameWorldScene.instantiate()
	add_child(world)
	world.stats_updated.connect(_on_stats_updated)
	world.run_ended.connect(_on_run_ended)

	_setup_basic_ui()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if world != null:
			world.pause_world()


func _setup_basic_ui() -> void:
	_hud_layer = CanvasLayer.new()
	add_child(_hud_layer)

	var safe_top := 24.0
	var safe_rect := DisplayServer.get_display_safe_area()
	if safe_rect.position.y > 0:
		safe_top = maxf(safe_top, float(safe_rect.position.y))

	_distance_label = Label.new()
	_distance_label.position = Vector2(24.0, safe_top)
	_distance_label.add_theme_color_override("font_color", COLOR_CREAM)
	_distance_label.add_theme_font_size_override("font_size", 28)
	_distance_label.text = "0,0 m"
	_hud_layer.add_child(_distance_label)

	_firefly_label = Label.new()
	_firefly_label.position = Vector2(410.0, safe_top)
	_firefly_label.add_theme_color_override("font_color", COLOR_GOLD)
	_firefly_label.add_theme_font_size_override("font_size", 24)
	_firefly_label.text = "* 0"
	_hud_layer.add_child(_firefly_label)

	_game_over_panel = VBoxContainer.new()
	_game_over_panel.position = Vector2(110.0, 360.0)
	_game_over_panel.custom_minimum_size = Vector2(320.0, 180.0)
	_game_over_panel.visible = false
	_hud_layer.add_child(_game_over_panel)

	_loss_label = Label.new()
	_loss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loss_label.add_theme_color_override("font_color", COLOR_CREAM)
	_loss_label.add_theme_font_size_override("font_size", 24)
	_game_over_panel.add_child(_loss_label)

	var replay_btn := Button.new()
	replay_btn.text = "Chơi lại"
	replay_btn.custom_minimum_size = Vector2(220.0, 64.0)
	replay_btn.pressed.connect(_on_replay_pressed)
	_game_over_panel.add_child(replay_btn)


func _on_stats_updated(distance_m: float, run_fireflies: int) -> void:
	_distance_label.text = ("%.1f m" % distance_m).replace(".", ",")
	_firefly_label.text = "* %d" % run_fireflies


func _on_run_ended(loss_reason: int, distance_m: float, _run_fireflies: int) -> void:
	var reason_text := "Rơi xuống nước"
	if loss_reason == RainhopStateScript.LossReason.PAD_SUNK:
		reason_text = "Lá đã chìm"
	_loss_label.text = "%s\n%s" % [reason_text, ("%.1f m" % distance_m).replace(".", ",")]
	_game_over_panel.visible = true


func _on_replay_pressed() -> void:
	_game_over_panel.visible = false
	world.reset_run()
