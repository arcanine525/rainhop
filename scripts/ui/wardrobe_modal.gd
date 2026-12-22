class_name WardrobeModal
extends CanvasLayer

signal skin_selected(skin_id: String)
signal skin_unlocked(skin_id: String, cost: int)
signal closed()

const CosmeticsCatalogScript := preload("res://scripts/core/cosmetics_catalog.gd")
const FontRegular := preload("res://assets/fonts/BeVietnamPro-Regular.ttf")
const FontSemiBold := preload("res://assets/fonts/BeVietnamPro-SemiBold.ttf")
const FontBold := preload("res://assets/fonts/BeVietnamPro-Bold.ttf")

const COLOR_BG := Color("#071e21", 0.82)
const COLOR_CARD := Color("#0b2b2e", 0.98)
const COLOR_ROW := Color("#0f3a3d", 0.72)
const COLOR_CREAM := Color("#f2ead8")
const COLOR_CREAM_DIM := Color(0.949, 0.918, 0.847, 0.68)
const COLOR_GOLD := Color("#f5c451")
const COLOR_NIGHT := Color("#071e21")

var _balance_label: Label
var _list_box: VBoxContainer


func _ready() -> void:
	layer = 30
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
	card.custom_minimum_size = Vector2(440.0, 0.0)
	card.add_theme_stylebox_override("panel", _make_box(COLOR_CARD, Color(COLOR_CREAM.r, COLOR_CREAM.g, COLOR_CREAM.b, 0.22), 22, 22, 22))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "Ngoại hình ếch"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", FontBold)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", COLOR_CREAM)
	header.add_child(title)

	_balance_label = Label.new()
	_balance_label.text = "✦ 0"
	_balance_label.add_theme_font_override("font", FontBold)
	_balance_label.add_theme_font_size_override("font_size", 18)
	_balance_label.add_theme_color_override("font_color", COLOR_GOLD)
	header.add_child(_balance_label)

	var note := Label.new()
	note.text = "Chỉ đổi màu sắc và phụ kiện — không ảnh hưởng lực nhảy hay thời gian chìm."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_override("font", FontRegular)
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", COLOR_CREAM_DIM)
	vbox.add_child(note)

	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_list_box)

	var close_btn := Button.new()
	close_btn.text = "Đóng"
	close_btn.custom_minimum_size = Vector2(0.0, 48.0)
	close_btn.add_theme_font_override("font", FontSemiBold)
	close_btn.add_theme_font_size_override("font_size", 16)
	close_btn.add_theme_color_override("font_color", COLOR_CREAM)
	close_btn.add_theme_stylebox_override("normal", _make_box(Color("#071e21", 0.65), Color(COLOR_CREAM.r, COLOR_CREAM.g, COLOR_CREAM.b, 0.25), 999, 16, 10))
	close_btn.add_theme_stylebox_override("hover", _make_box(COLOR_ROW, COLOR_GOLD, 999, 16, 10))
	close_btn.pressed.connect(_on_close_pressed)
	vbox.add_child(close_btn)


func open_wardrobe(total_fireflies: int, unlocked_skins: Array, equipped_skin: String) -> void:
	refresh(total_fireflies, unlocked_skins, equipped_skin)
	visible = true


func refresh(total_fireflies: int, unlocked_skins: Array, equipped_skin: String) -> void:
	_balance_label.text = "✦ %d" % total_fireflies
	for child in _list_box.get_children():
		child.queue_free()

	for skin in CosmeticsCatalogScript.get_skins():
		var skin_id: String = skin["id"]
		var cost: int = skin["cost"]
		var is_unlocked: bool = unlocked_skins.has(skin_id)
		var is_equipped: bool = equipped_skin == skin_id

		var row_panel := PanelContainer.new()
		var row_bdr: Color = COLOR_GOLD if is_equipped else Color(COLOR_CREAM.r, COLOR_CREAM.g, COLOR_CREAM.b, 0.14)
		row_panel.add_theme_stylebox_override("panel", _make_box(COLOR_ROW, row_bdr, 14, 12, 10))
		_list_box.add_child(row_panel)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		row_panel.add_child(hbox)

		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(34.0, 34.0)
		swatch.color = skin["body"]
		hbox.add_child(swatch)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 0)
		hbox.add_child(info)

		var name_lbl := Label.new()
		name_lbl.text = skin["name"]
		name_lbl.add_theme_font_override("font", FontSemiBold)
		name_lbl.add_theme_font_size_override("font_size", 15)
		name_lbl.add_theme_color_override("font_color", COLOR_CREAM)
		info.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = skin["desc"]
		desc_lbl.add_theme_font_override("font", FontRegular)
		desc_lbl.add_theme_font_size_override("font_size", 11)
		desc_lbl.add_theme_color_override("font_color", COLOR_CREAM_DIM)
		info.add_child(desc_lbl)

		var action_btn := Button.new()
		action_btn.custom_minimum_size = Vector2(106.0, 40.0)
		action_btn.add_theme_font_override("font", FontBold)
		action_btn.add_theme_font_size_override("font_size", 13)

		if is_equipped:
			action_btn.text = "Đang dùng"
			action_btn.disabled = true
			action_btn.add_theme_color_override("font_disabled_color", COLOR_GOLD)
			action_btn.add_theme_stylebox_override("disabled", _make_box(Color("#071e21", 0.5), COLOR_GOLD, 999, 10, 6))
		elif is_unlocked:
			action_btn.text = "Chọn"
			action_btn.add_theme_color_override("font_color", COLOR_NIGHT)
			action_btn.add_theme_stylebox_override("normal", _make_box(COLOR_CREAM, COLOR_CREAM, 999, 10, 6))
			action_btn.pressed.connect(func() -> void: skin_selected.emit(skin_id))
		else:
			action_btn.text = "✦ %d" % cost
			var affordable: bool = total_fireflies >= cost
			action_btn.disabled = not affordable
			if affordable:
				action_btn.add_theme_color_override("font_color", COLOR_NIGHT)
				action_btn.add_theme_stylebox_override("normal", _make_box(COLOR_GOLD, COLOR_GOLD, 999, 10, 6))
				action_btn.pressed.connect(func() -> void: skin_unlocked.emit(skin_id, cost))
			else:
				action_btn.add_theme_color_override("font_disabled_color", COLOR_CREAM_DIM)
				action_btn.add_theme_stylebox_override("disabled", _make_box(Color("#071e21", 0.35), Color(COLOR_CREAM.r, COLOR_CREAM.g, COLOR_CREAM.b, 0.14), 999, 10, 6))

		hbox.add_child(action_btn)


func _on_close_pressed() -> void:
	visible = false
	closed.emit()
