class_name RainhopHUD
extends CanvasLayer

signal mute_toggled()
signal reduced_motion_toggled()
signal wardrobe_requested()

const FontRegular := preload("res://assets/fonts/BeVietnamPro-Regular.ttf")
const FontSemiBold := preload("res://assets/fonts/BeVietnamPro-SemiBold.ttf")
const FontBold := preload("res://assets/fonts/BeVietnamPro-Bold.ttf")

const COLOR_CREAM := Color("#f2ead8")
const COLOR_CREAM_DIM := Color(0.949, 0.918, 0.847, 0.68)
const COLOR_GOLD := Color("#f5c451")
const COLOR_NIGHT_800 := Color("#0b2b2e", 0.84)
const COLOR_BORDER := Color(0.949, 0.918, 0.847, 0.22)
const COLOR_ACTIVE_BG := Color("#f5c451", 0.22)

var _root: Control
var _distance_label: Label
var _best_label: Label
var _firefly_label: Label
var _mute_btn: Button
var _motion_btn: Button
var _wardrobe_btn: Button
var _hint_panel: PanelContainer
var _biome_toast: PanelContainer
var _biome_label: Label
var _biome_timer: float = 0.0
var _top_bar_bottom_y: float = 104.0


func _ready() -> void:
	layer = 10
	_build_ui()


func get_top_block_y() -> float:
	return _top_bar_bottom_y


func _make_pill_style(bg: Color, border_col: Color, radius: int = 14) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border_col
	st.set_border_width_all(1)
	st.set_corner_radius_all(radius)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	return st


func _style_icon_button(btn: Button, active: bool = false) -> void:
	var bg: Color = COLOR_ACTIVE_BG if active else COLOR_NIGHT_800
	var bdr: Color = COLOR_GOLD if active else COLOR_BORDER
	btn.add_theme_stylebox_override("normal", _make_pill_style(bg, bdr, 12))
	btn.add_theme_stylebox_override("hover", _make_pill_style(bg.lightened(0.08), COLOR_GOLD, 12))
	btn.add_theme_stylebox_override("pressed", _make_pill_style(COLOR_ACTIVE_BG, COLOR_GOLD, 12))
	btn.add_theme_stylebox_override("focus", _make_pill_style(bg, COLOR_GOLD, 12))
	btn.add_theme_font_override("font", FontSemiBold)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", COLOR_GOLD if active else COLOR_CREAM)


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var safe_top := 22.0
	var safe_rect := DisplayServer.get_display_safe_area()
	if safe_rect.position.y > 0:
		safe_top = maxf(safe_top, float(safe_rect.position.y) * 0.5)
	_top_bar_bottom_y = safe_top + 88.0

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", int(safe_top))
	margin.add_theme_constant_override("margin_bottom", 34)
	_root.add_child(margin)

	var outer := VBoxContainer.new()
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(outer)

	# Top bar: distance left, fireflies + compact buttons right
	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(top_row)

	var left_col := VBoxContainer.new()
	left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 0)
	top_row.add_child(left_col)

	_distance_label = Label.new()
	_distance_label.text = "0,0 m"
	_distance_label.add_theme_font_override("font", FontBold)
	_distance_label.add_theme_font_size_override("font_size", 32)
	_distance_label.add_theme_color_override("font_color", COLOR_CREAM)
	left_col.add_child(_distance_label)

	var sub_row := HBoxContainer.new()
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_theme_constant_override("separation", 10)
	left_col.add_child(sub_row)

	var unit_lbl := Label.new()
	unit_lbl.text = "QUÃNG ĐƯỜNG"
	unit_lbl.add_theme_font_override("font", FontSemiBold)
	unit_lbl.add_theme_font_size_override("font_size", 11)
	unit_lbl.add_theme_color_override("font_color", COLOR_CREAM_DIM)
	sub_row.add_child(unit_lbl)

	_best_label = Label.new()
	_best_label.text = "· Kỷ lục 0,0 m"
	_best_label.add_theme_font_override("font", FontRegular)
	_best_label.add_theme_font_size_override("font_size", 11)
	_best_label.add_theme_color_override("font_color", COLOR_GOLD)
	sub_row.add_child(_best_label)

	var right_row := HBoxContainer.new()
	right_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_row.alignment = BoxContainer.ALIGNMENT_END
	right_row.add_theme_constant_override("separation", 8)
	top_row.add_child(right_row)

	var fly_pill := PanelContainer.new()
	fly_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fly_pill.add_theme_stylebox_override("panel", _make_pill_style(COLOR_NIGHT_800, Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.45), 999))
	right_row.add_child(fly_pill)

	_firefly_label = Label.new()
	_firefly_label.text = "✦ 0"
	_firefly_label.add_theme_font_override("font", FontBold)
	_firefly_label.add_theme_font_size_override("font_size", 17)
	_firefly_label.add_theme_color_override("font_color", COLOR_GOLD)
	fly_pill.add_child(_firefly_label)

	_mute_btn = Button.new()
	_mute_btn.text = "Âm"
	_mute_btn.custom_minimum_size = Vector2(48.0, 44.0)
	_mute_btn.focus_mode = Control.FOCUS_NONE
	_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	_style_icon_button(_mute_btn, false)
	right_row.add_child(_mute_btn)

	_motion_btn = Button.new()
	_motion_btn.text = "Động"
	_motion_btn.custom_minimum_size = Vector2(54.0, 44.0)
	_motion_btn.focus_mode = Control.FOCUS_NONE
	_motion_btn.pressed.connect(func() -> void: reduced_motion_toggled.emit())
	_style_icon_button(_motion_btn, false)
	right_row.add_child(_motion_btn)

	# Biome transition toast (auto-hides)
	var toast_center := CenterContainer.new()
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(toast_center)

	_biome_toast = PanelContainer.new()
	_biome_toast.visible = false
	_biome_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_biome_toast.add_theme_stylebox_override("panel", _make_pill_style(COLOR_NIGHT_800, Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.55), 999))
	toast_center.add_child(_biome_toast)

	_biome_label = Label.new()
	_biome_label.add_theme_font_override("font", FontSemiBold)
	_biome_label.add_theme_font_size_override("font_size", 14)
	_biome_label.add_theme_color_override("font_color", COLOR_CREAM)
	_biome_toast.add_child(_biome_label)

	# Flexible middle spacer (leaves gameplay open for 1-finger drag!)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(spacer)

	# Bottom area: Pad 0 drag hint + optional Wardrobe button (only on Pad 0 READY)
	var bottom_box := VBoxContainer.new()
	bottom_box.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_box.add_theme_constant_override("separation", 10)
	outer.add_child(bottom_box)

	var hint_center := CenterContainer.new()
	hint_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_box.add_child(hint_center)

	_hint_panel = PanelContainer.new()
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.add_theme_stylebox_override("panel", _make_pill_style(COLOR_NIGHT_800, COLOR_BORDER, 999))
	hint_center.add_child(_hint_panel)

	var hint_lbl := Label.new()
	hint_lbl.text = "Kéo ngược để ngắm · thả để nhảy"
	hint_lbl.add_theme_font_override("font", FontSemiBold)
	hint_lbl.add_theme_font_size_override("font_size", 14)
	hint_lbl.add_theme_color_override("font_color", COLOR_CREAM)
	_hint_panel.add_child(hint_lbl)

	var ward_center := CenterContainer.new()
	ward_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_box.add_child(ward_center)

	_wardrobe_btn = Button.new()
	_wardrobe_btn.text = "Ngoại hình ếch"
	_wardrobe_btn.custom_minimum_size = Vector2(160.0, 44.0)
	_wardrobe_btn.focus_mode = Control.FOCUS_NONE
	_wardrobe_btn.visible = false
	_wardrobe_btn.pressed.connect(func() -> void: wardrobe_requested.emit())
	_style_icon_button(_wardrobe_btn, false)
	ward_center.add_child(_wardrobe_btn)


func update_stats(distance_m: float, best_m: float, run_fireflies: int) -> void:
	_distance_label.text = ("%.1f m" % distance_m).replace(".", ",")
	_best_label.text = "· Kỷ lục %s" % ("%.1f m" % best_m).replace(".", ",")
	_firefly_label.text = "✦ %d" % run_fireflies


func set_ready_hints_visible(show_hints: bool, show_wardrobe: bool = false) -> void:
	_hint_panel.visible = show_hints
	_wardrobe_btn.visible = show_hints and show_wardrobe


func set_mute_state(muted: bool) -> void:
	_mute_btn.text = "Tắt" if muted else "Âm"
	_style_icon_button(_mute_btn, muted)


func set_reduced_motion_state(reduced: bool) -> void:
	_motion_btn.text = "Tĩnh" if reduced else "Động"
	_style_icon_button(_motion_btn, reduced)


func show_biome_banner(biome_name: String) -> void:
	_biome_label.text = "Vùng mới · %s" % biome_name
	_biome_toast.visible = true
	_biome_timer = 2.6


func _process(delta: float) -> void:
	if _biome_timer > 0.0:
		_biome_timer -= delta
		if _biome_timer <= 0.0:
			_biome_toast.visible = false
