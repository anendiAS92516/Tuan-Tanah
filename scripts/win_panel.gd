class_name WinPanel extends CanvasLayer

signal chosen(index: int)

class Crown extends Control:
	var t := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(140, 84)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var o := Vector2(10, 14 + sin(t * 3.0) * 4.0)
		var body := PackedVector2Array([
			o + Vector2(0, 60), o + Vector2(0, 20), o + Vector2(30, 40), o + Vector2(60, 6),
			o + Vector2(90, 40), o + Vector2(120, 20), o + Vector2(120, 60)])
		draw_colored_polygon(body, Color("ffca28"))
		var outline: PackedVector2Array = body.duplicate()
		outline.append(body[0])
		draw_polyline(outline, Color("b8860b"), 3.0)
		for x in [30, 60, 90]:
			draw_circle(o + Vector2(x, 48), 6, Color("1e88e5") if x == 60 else Color("e53935"))
		for pt in [Vector2(0, 16), Vector2(60, 2), Vector2(120, 16)]:
			draw_circle(o + pt, 6, Color("fff59d"))

var _panel: PanelContainer
var _name_lbl: Label
var _reason_lbl: Label
var _grid: GridContainer
var _time_lbl: Label

func _ready() -> void:
	layer = 20
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)   # menahan klik ke papan
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(700, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.13, 0.97)
	sb.set_corner_radius_all(22)
	sb.set_content_margin_all(24)
	sb.set_border_width_all(6)
	sb.border_color = Color("ffca28")
	sb.shadow_size = 20
	sb.shadow_color = Color(0, 0, 0, 0.6)
	_panel.add_theme_stylebox_override("panel", sb)
	center.add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)

	v.add_child(Crown.new())
	_text(v, "PEMENANG", 20, Color("ffca28"))
	_name_lbl = _text(v, "", 46, Color.WHITE)
	_name_lbl.add_theme_constant_override("outline_size", 8)
	_name_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	_reason_lbl = _text(v, "", 20, Color(1, 1, 1, 0.85))
	_reason_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(HSeparator.new())

	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override("h_separation", 20)
	_grid.add_theme_constant_override("v_separation", 8)
	v.add_child(_grid)
	v.add_child(HSeparator.new())

	_time_lbl = _text(v, "", 16, Color(1, 1, 1, 0.65))

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 14)
	v.add_child(btns)
	_btn(btns, "MAIN LAGI", 0, Color("ec2f9a"), Color("ff5cb8"), Color("b71c78"))
	_btn(btns, "MENU UTAMA", 1, Color("1e88e5"), Color("4aa3f0"), Color("1565c0"))
	_btn(btns, "KELUAR", 2, Color("5c6478"), Color("737c93"), Color("464c5d"))
	hide()

# rows: urutan tampil, pemenang di baris pertama
# tiap baris: name, color, is_ai, money, worth, tiles, landmarks, bankrupt, winner
func show_result(winner: Player, reason: String, rows: Array[Dictionary], elapsed: float) -> int:
	_name_lbl.text = winner.player_name
	_name_lbl.add_theme_color_override("font_color", winner.color)
	_reason_lbl.text = "Menang dengan: %s" % reason
	var t := ceili(elapsed)
	_time_lbl.text = "Durasi permainan  %02d:%02d" % [floori(t / 60.0), t % 60]

	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var gray := Color(1, 1, 1, 0.55)
	_cell("#", gray, HORIZONTAL_ALIGNMENT_CENTER, false, 14)
	_cell("Pemain", gray, HORIZONTAL_ALIGNMENT_LEFT, true, 14)
	_cell("Uang", gray, HORIZONTAL_ALIGNMENT_RIGHT, false, 14)
	_cell("Aset", gray, HORIZONTAL_ALIGNMENT_RIGHT, false, 14)
	_cell("Petak", gray, HORIZONTAL_ALIGNMENT_RIGHT, false, 14)
	_cell("Landmark", gray, HORIZONTAL_ALIGNMENT_RIGHT, false, 14)
	var rank := 1
	for r in rows:
		var base := Color("ffd54f") if r["winner"] else Color.WHITE
		var dead: bool = r["bankrupt"]
		if dead:
			base = Color(1, 1, 1, 0.4)
		var nm: String = r["name"]
		if r["is_ai"]:
			nm += " (AI)"
		if dead:
			nm += " [bangkrut]"
		_cell(str(rank), base, HORIZONTAL_ALIGNMENT_CENTER)
		_cell(nm, base if dead else r["color"], HORIZONTAL_ALIGNMENT_LEFT, true)
		_cell(Rules.fmt(int(r["money"])), base)
		_cell(Rules.fmt(int(r["worth"])), base)
		_cell(str(r["tiles"]), base)
		_cell(str(r["landmarks"]), base)
		rank += 1

	_panel.scale = Vector2(0.6, 0.6)
	_panel.modulate.a = 0.0
	show()
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size / 2.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.45) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.25)
	var result: int = await chosen
	hide()
	return result

# ---------- pembantu ----------
func _text(parent: Control, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func _cell(text: String, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT,
		expand := false, size := 18) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if expand:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_child(l)

func _btn(parent: Control, text: String, index: int, base: Color, hover: Color, pressed: Color) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(190, 56)
	b.add_theme_font_size_override("font_size", 20)
	for key in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(key, Color.WHITE)
	var cols := {"normal": base, "hover": hover, "pressed": pressed}
	for key in cols:
		var sb := StyleBoxFlat.new()
		sb.bg_color = cols[key]
		sb.set_corner_radius_all(28)
		sb.set_border_width_all(3)
		sb.border_color = Color.WHITE
		b.add_theme_stylebox_override(key, sb)
	b.pressed.connect(func(): chosen.emit(index))
	parent.add_child(b)
