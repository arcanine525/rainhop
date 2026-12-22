class_name GameOverOverlay
extends CanvasLayer

signal replay_requested()
signal wardrobe_requested()

const RainhopStateScript := preload("res://scripts/core/game_state.gd")
const FontRegular := preload("res://assets/fonts/BeVietnamPro-Regular.ttf")
const FontSemiBold := preload("res://assets/fonts/BeVietnamPro-SemiBold.ttf")
const FontBold := preload("res://assets/fonts/BeVietnamPro-Bold.ttf")

const COLOR_BG := Color("#071e21", 0.78)
const COLOR_CARD := Color("#0b2b2e", 0.96)
const COLOR_CREAM := Color("#f2ead8")
const COLOR_CREAM_DIM := Color(0.949, 0.918, 0.847, 0.68)
const COLOR_GOLD := Color("#f5c451")
const COLOR_DANGER := Color("#e8896b")
const COLOR_NIGHT := Color("#071e21")

var _scrim: ColorRect
var _reason_label: Label
var _distance_label: Label
var _new_best_label: Label
var _stats_label: Label
var _storage_notice_label: Label
var _wardrobe_btn: Button


func _ready() -> void:
	layer = 20
	_build_ui()
	hide_overlay()


func _make_box(bg: Color, border: Color, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(1)
	st.set_corner_radius_all(radius)
	st.content_margin_left = pad_x
	st.content_margin_right = pad_x
	st.content_margin_top = pad_y
	st.content_margin_bottom = pad_y
	return st


func _build_ui() -> void:
	_scrim = ColorRect.new()
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.color = COLOR_BG
	add_child(_scrim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(390.0, 0.0)
	card.add_theme_stylebox_override("panel", _make_box(COLOR_CARD, Color(COLOR_CREAM.r, COLOR_CREAM.g, COLOR_CREAM.b, 0.2), 24, 28, 28))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	_reason_label = Label.new()
	_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reason_label.add_theme_font_override("font", FontSemiBold)
	_reason_label.add_theme_font_size_override("font_size", 16)
	_reason_label.add_theme_color_override("font_color", COLOR_DANGER)
	vbox.add_child(_reason_label)

	_distance_label = Label.new()
	_distance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_distance_label.add_theme_font_override("font", FontBold)
	_distance_label.add_theme_font_size_override("font_size", 44)
	_distance_label.add_theme_color_override("font_color", COLOR_CREAM)
	vbox.add_child(_distance_label)

	_new_best_label = Label.new()
	_new_best_label.text = "★ KỶ LỤC MỚI!"
	_new_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_new_best_label.add_theme_font_override("font", FontBold)
	_new_best_label.add_theme_font_size_override("font_size", 15)
	_new_best_label.add_theme_color_override("font_color", COLOR_GOLD)
	_new_best_label.visible = false
	vbox.add_child(_new_best_label)

	_stats_label = Label.new()
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.add_theme_font_override("font", FontRegular)
	_stats_label.add_theme_font_size_override("font_size", 15)
	_stats_label.add_theme_color_override("font_color", COLOR_CREAM_DIM)
	vbox.add_child(_stats_label)

	# 1-tap instant replay CTA (>= 64px tall)
	var replay_btn := Button.new()
	replay_btn.text = "Chơi lại"
	replay_btn.custom_minimum_size = Vector2(0.0, 64.0)
	replay_btn.add_theme_font_override("font", FontBold)
	replay_btn.add_theme_font_size_override("font_size", 22)
	replay_btn.add_theme_color_override("font_color", COLOR_NIGHT)
	replay_btn.add_theme_color_override("font_hover_color", COLOR_NIGHT)
	replay_btn.add_theme_color_override("font_pressed_color", COLOR_NIGHT)
	replay_btn.add_theme_stylebox_override("normal", _make_box(COLOR_GOLD, COLOR_GOLD, 999, 24, 12))
	replay_btn.add_theme_stylebox_override("hover", _make_box(COLOR_GOLD.lightened(0.1), COLOR_GOLD, 999, 24, 12))
	replay_btn.add_theme_stylebox_override("pressed", _make_box(COLOR_GOLD.darkened(0.1), COLOR_GOLD, 999, 24, 12))
	replay_btn.pressed.connect(func() -> void: replay_requested.emit())
	vbox.add_child(replay_btn)

	_wardrobe_btn = Button.new()
	_wardrobe_btn.text = "Ngoại hình ếch"
	_wardrobe_btn.custom_minimum_size = Vector2(0.0, 48.0)
	_wardrobe_btn.visible = false
	_wardrobe_btn.add_theme_font_override("font", FontSemiBold)
	_wardrobe_btn.add_theme_font_size_override("font_size", 15)
	_wardrobe_btn.add_theme_color_override("font_color", COLOR_CREAM)
	_wardrobe_btn.add_theme_stylebox_override("normal", _make_box(Color("#071e21", 0.5), Color(COLOR_CREAM.r, COLOR_CREAM.g, COLOR_CREAM.b, 0.25), 999, 18, 10))
	_wardrobe_btn.add_theme_stylebox_override("hover", _make_box(Color("#0f3a3d", 0.8), COLOR_GOLD, 999, 18, 10))
	_wardrobe_btn.pressed.connect(func() -> void: wardrobe_requested.emit())
	vbox.add_child(_wardrobe_btn)

	_storage_notice_label = Label.new()
	_storage_notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_storage_notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_storage_notice_label.add_theme_font_override("font", FontRegular)
	_storage_notice_label.add_theme_font_size_override("font_size", 11)
	_storage_notice_label.add_theme_color_override("font_color", COLOR_CREAM_DIM)
	vbox.add_child(_storage_notice_label)


func show_result(
	loss_reason: int,
	distance_m: float,
	best_m: float,
	is_new_best: bool,
	run_fireflies: int,
	total_fireflies: int,
	storage_available: bool,
	show_wardrobe: bool = false
) -> void:
	if loss_reason == RainhopStateScript.LossReason.PAD_SUNK:
		_reason_label.text = "LÁ ĐÃ CHÌM"
	else:
		_reason_label.text = "RƠI XUỐNG NƯỚC"

	_distance_label.text = ("%.1f m" % distance_m).replace(".", ",")
	_new_best_label.visible = is_new_best
	_stats_label.text = "Kỷ lục: %s   ·   Đom đóm: +%d (Tổng ✦ %d)" % [
		("%.1f m" % best_m).replace(".", ","),
		run_fireflies,
		total_fireflies,
	]
	_wardrobe_btn.visible = show_wardrobe

	if not storage_available:
		_storage_notice_label.text = "Không thể lưu dữ liệu trên trình duyệt này (chế độ ẩn danh hoặc bị chặn)."
		_storage_notice_label.add_theme_color_override("font_color", COLOR_DANGER)
	else:
		_storage_notice_label.text = "Lưu cục bộ trên thiết bị · Xóa dữ liệu trình duyệt có thể làm mất tiến trình."
		_storage_notice_label.add_theme_color_override("font_color", COLOR_CREAM_DIM)

	visible = true


func hide_overlay() -> void:
	visible = false
