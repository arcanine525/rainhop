class_name PauseToast
extends CanvasLayer

signal resume_requested()

const FontRegular := preload("res://assets/fonts/BeVietnamPro-Regular.ttf")
const FontSemiBold := preload("res://assets/fonts/BeVietnamPro-SemiBold.ttf")
const FontBold := preload("res://assets/fonts/BeVietnamPro-Bold.ttf")

const COLOR_BG := Color("#071e21", 0.68)
const COLOR_CARD := Color("#0b2b2e", 0.96)
const COLOR_CREAM := Color("#f2ead8")
const COLOR_CREAM_DIM := Color(0.949, 0.918, 0.847, 0.70)
const COLOR_GOLD := Color("#f5c451")
const COLOR_NIGHT := Color("#071e21")


func _ready() -> void:
	layer = 25
	_build_ui()
	visible = false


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
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = COLOR_BG
	add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(330.0, 0.0)
	card.add_theme_stylebox_override("panel", _make_box(COLOR_CARD, Color(COLOR_CREAM.r, COLOR_CREAM.g, COLOR_CREAM.b, 0.22), 20, 26, 24))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var title := Label.new()
	title.text = "Tạm dừng"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FontBold)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", COLOR_CREAM)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "Đồng hồ lá đã dừng an toàn.\nChạm để tiếp tục lượt chơi."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", FontRegular)
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", COLOR_CREAM_DIM)
	vbox.add_child(sub)

	var btn := Button.new()
	btn.text = "Tiếp tục"
	btn.custom_minimum_size = Vector2(0.0, 56.0)
	btn.add_theme_font_override("font", FontBold)
	btn.add_theme_font_size_override("font_size", 19)
	btn.add_theme_color_override("font_color", COLOR_NIGHT)
	btn.add_theme_color_override("font_hover_color", COLOR_NIGHT)
	btn.add_theme_stylebox_override("normal", _make_box(COLOR_GOLD, COLOR_GOLD, 999, 20, 10))
	btn.add_theme_stylebox_override("hover", _make_box(COLOR_GOLD.lightened(0.1), COLOR_GOLD, 999, 20, 10))
	btn.pressed.connect(func() -> void: resume_requested.emit())
	vbox.add_child(btn)
