class_name BuildPanel extends CanvasLayer

signal decided(level: int)

const WIDTH := 480.0
const VERB := {"buy": "BELI", "takeover": "AMBIL ALIH", "build": "BANGUN"}
const TITLE := {"buy": "Beli petak", "takeover": "Ambil alih petak", "build": "Bangun petak"}

var tiles: Array[BoardTile] = []

var _player: Player
var _tile: BoardTile
var _mode := "buy"
var _mandatory := 0
var _start := 0
var _target := 0
var _active := false
var _remaining := 0.0
var _timeout := 0.0

var _style: StyleBoxFlat
var _swatch: ColorRect
var _title: Label
var _sub: Label
var _rows_box: VBoxContainer
var _checks := {}    # level -> CheckBox
var _prices := {}    # level -> Label
var _reasons := {}   # level -> String
var _money_lbl: Label
var _cost_lbl: Label
var _left_lbl: Label
var _rent_lbl: Label
var _hint: Label
var _bar: ProgressBar
var _time_lbl: Label
var _ok: Button
var _skip: Button

func _ready() -> void:
	layer = 9
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)   # menahan klik ke papan
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(WIDTH, 0)
	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.08, 0.09, 0.14, 0.96)
	_style.set_corner_radius_all(16)
	_style.set_content_margin_all(18)
	_style.set_border_width_all(5)
	_style.shadow_size = 14
	_style.shadow_color = Color(0, 0, 0, 0.55)
	panel.add_theme_stylebox_override("panel", _style)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	_swatch = ColorRect.new()
	_swatch.custom_minimum_size = Vector2(16, 52)
	head.add_child(_swatch)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	head.add_child(titles)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 30)
	titles.add_child(_title)
	_sub = Label.new()
	_sub.add_theme_font_size_override("font_size", 15)
	_sub.modulate = Color(1, 1, 1, 0.7)
	titles.add_child(_sub)

	v.add_child(HSeparator.new())
	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 4)
	v.add_child(_rows_box)
	v.add_child(HSeparator.new())

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	v.add_child(grid)
	_money_lbl = _pair(grid, "Uang kamu")
	_cost_lbl = _pair(grid, "Total biaya")
	_left_lbl = _pair(grid, "Sisa uang")
	_rent_lbl = _pair(grid, "Sewa petak ini")

	_hint = Label.new()
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_font_size_override("font_size", 12)
	_hint.modulate = Color(1, 1, 1, 0.55)
	v.add_child(_hint)

	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 10)
	v.add_child(_bar)
	_time_lbl = Label.new()
	_time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time_lbl.add_theme_font_size_override("font_size", 13)
	v.add_child(_time_lbl)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 14)
	v.add_child(btns)
	_skip = Button.new()
	_skip.text = "LEWATI"
	_style_btn(_skip, Vector2(150, 54), Color("5c6478"), Color("737c93"), Color("464c5d"))
	_skip.pressed.connect(func(): _finish(-1))
	btns.add_child(_skip)
	_ok = Button.new()
	_style_btn(_ok, Vector2(270, 54), Color("ec2f9a"), Color("ff5cb8"), Color("b71c78"))
	_ok.pressed.connect(func(): _finish(_target))
	btns.add_child(_ok)
	hide()

func _process(delta: float) -> void:
	if not _active or _timeout <= 0.0:
		return
	_remaining -= delta
	_bar.value = maxf(_remaining, 0.0)
	_time_lbl.text = "Sisa waktu: %d detik" % ceili(maxf(_remaining, 0.0))
	if _remaining <= 0.0:
		_finish(-1)

func _finish(level: int) -> void:
	if not _active:
		return
	_active = false
	decided.emit(level)

# mode: "buy" | "takeover" | "build"
# mandatory: biaya wajib (harga tanah / harga ambil alih / 0)
# mengembalikan level akhir yang dipilih, atau -1 bila dilewati
func ask(p: Player, tile: BoardTile, mode: String, mandatory: int, start_level: int,
		timeout := 20.0) -> int:
	_player = p
	_tile = tile
	_mode = mode
	_mandatory = mandatory
	_start = start_level
	_target = start_level
	_timeout = timeout
	_remaining = timeout
	_bar.max_value = maxf(timeout, 1.0)
	_bar.value = timeout
	_bar.visible = timeout > 0.0
	_time_lbl.visible = timeout > 0.0

	var col := _tile_color(tile)
	_swatch.color = col
	_style.border_color = col
	_title.text = "%s  -  %s" % [tile.tile_name, p.player_name]
	_sub.text = "%s, %s" % [TITLE[mode], _type_text(tile)]
	_hint.text = ("Putaran kamu: ke-%d.  Putaran 1 maksimal Rumah 2, Rumah 3 mulai putaran 2, "
			+ "Landmark hanya setelah Rumah 3 berdiri.") % (p.laps + 1)
	_build_rows()
	_sync()
	_active = true
	show()
	for c in get_children():
		if c is CanvasItem:
			c.modulate.a = 0.0
			create_tween().tween_property(c, "modulate:a", 1.0, 0.18)
	var result: int = await decided
	hide()
	return result

# ---------- isi baris ----------
func _build_rows() -> void:
	for c in _rows_box.get_children():
		_rows_box.remove_child(c)
		c.queue_free()
	_checks.clear()
	_prices.clear()
	_reasons.clear()

	if _mode == "buy":
		_fixed_row("Tanah", _mandatory)
	elif _mode == "takeover":
		_fixed_row("Ambil alih (%s)" % Board.LEVEL_NAMES[_start], _mandatory)
	else:
		var cur := Label.new()
		cur.text = "Level sekarang: %s" % Board.LEVEL_NAMES[_start]
		cur.add_theme_font_size_override("font_size", 18)
		_rows_box.add_child(cur)
	if _tile.type != BoardTile.Type.PROPERTY:
		return

	for lv in range(_start + 1, 5):
		var row := HBoxContainer.new()
		var cb := CheckBox.new()
		cb.text = Board.LEVEL_NAMES[lv]
		cb.focus_mode = Control.FOCUS_NONE
		cb.add_theme_font_size_override("font_size", 20)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.toggled.connect(_on_toggled.bind(lv))
		row.add_child(cb)
		var pr := Label.new()
		pr.add_theme_font_size_override("font_size", 18)
		row.add_child(pr)
		_rows_box.add_child(row)
		_checks[lv] = cb
		_prices[lv] = pr
		_reasons[lv] = Rules.build_block_reason(_start, lv, _player.laps)

func _fixed_row(text: String, cost: int) -> void:
	var row := HBoxContainer.new()
	var cb := CheckBox.new()
	cb.text = text
	cb.button_pressed = true
	cb.disabled = true
	cb.focus_mode = Control.FOCUS_NONE
	cb.add_theme_font_size_override("font_size", 20)
	cb.add_theme_color_override("font_disabled_color", Color.WHITE)
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cb)
	var pr := Label.new()
	pr.text = Rules.fmt(cost)
	pr.add_theme_font_size_override("font_size", 18)
	row.add_child(pr)
	_rows_box.add_child(row)

func _on_toggled(on: bool, lv: int) -> void:
	_target = lv if on else lv - 1
	_target = clampi(_target, _start, 4)
	_sync()

func _sync() -> void:
	var money := _player.money
	for lv in _checks:
		var cb: CheckBox = _checks[lv]
		var pr: Label = _prices[lv]
		var reason: String = _reasons[lv]
		var cum := _mandatory + Rules.levels_cost(_tile, _start, lv)
		var poor := cum > money
		cb.set_pressed_no_signal(lv <= _target)
		cb.disabled = reason != "" or (poor and lv > _target)
		if reason != "":
			pr.text = reason
			pr.add_theme_color_override("font_color", Color("ffb74d"))
		else:
			pr.text = "+" + Rules.fmt(int(_tile.price * Rules.BUILD_MULT[lv]))
			pr.add_theme_color_override("font_color", Color("ff6b6b") if poor else Color.WHITE)
	var cost := _mandatory + Rules.levels_cost(_tile, _start, _target)
	_money_lbl.text = Rules.fmt(money)
	_cost_lbl.text = Rules.fmt(cost)
	_left_lbl.text = Rules.fmt(money - cost)
	_left_lbl.modulate = Color("ff6b6b") if money - cost < 0 else Color.WHITE
	_rent_lbl.text = Rules.fmt(_preview_rent())
	_ok.text = "%s  %s" % [VERB[_mode], Rules.fmt(cost)]
	_ok.disabled = cost > money or (_mode == "build" and _target == _start)

# sewa petak seandainya pemain ini jadi pemiliknya dengan level yang dipilih
func _preview_rent() -> int:
	var old_owner := _tile.owner_id
	var old_level := _tile.level
	_tile.owner_id = _player.id
	_tile.level = _target
	var r := Rules.calc_rent(_tile, tiles)
	_tile.owner_id = old_owner
	_tile.level = old_level
	return r

# ---------- pembantu ----------
func _pair(grid: GridContainer, caption: String) -> Label:
	var a := Label.new()
	a.text = caption
	a.add_theme_font_size_override("font_size", 17)
	a.modulate = Color(1, 1, 1, 0.75)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(a)
	var b := Label.new()
	b.add_theme_font_size_override("font_size", 19)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(b)
	return b

func _style_btn(b: Button, size: Vector2, base: Color, hover: Color, pressed: Color) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", 20)
	for key in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(key, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.7, 0.7, 0.75))
	var cols := {"normal": base, "hover": hover, "pressed": pressed,
			"disabled": Color(0.3, 0.3, 0.36)}
	for key in cols:
		var sb := StyleBoxFlat.new()
		sb.bg_color = cols[key]
		sb.set_corner_radius_all(27)
		sb.set_border_width_all(3)
		sb.border_color = Color(0.5, 0.5, 0.56) if key == "disabled" else Color.WHITE
		b.add_theme_stylebox_override(key, sb)

func _tile_color(t: BoardTile) -> Color:
	if t.type == BoardTile.Type.PROPERTY:
		return Board.GROUP_COLORS[t.group]
	return Board.TYPE_COLORS[t.type]

func _type_text(t: BoardTile) -> String:
	if t.type == BoardTile.Type.PROPERTY:
		return "kelompok %s" % TileInfoPanel.GROUP_NAMES[t.group]
	return "tempat spesial"
