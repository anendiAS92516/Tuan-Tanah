class_name DecisionPopup extends CanvasLayer

signal chosen(index: int)

const CHANCE_COLOR := Color("ffb74d")
const DEFAULT_ACCENT := Color("ec2f9a")
const LOW_SECONDS := 5.0

var _dim: ColorRect
var _panel: PanelContainer
var _style: StyleBoxFlat
var _header: Label     # nama pemain (hanya bila accent diberikan)
var _title: Label      # judul besar, mis. "KESEMPATAN!"
var _body: Label
var _bar: ProgressBar
var _bar_fill: StyleBoxFlat
var _time_label: Label
var _grid: GridContainer
var _active := false      # sedang menunggu pilihan
var _counting := false    # hitung mundur berjalan
var _remaining := 0.0
var _default := 0
var _accent := DEFAULT_ACCENT
var _is_low := false
var _count := 0

func _ready() -> void:
	layer = 10
	_dim = UIStyle.dim(0.45)   # menahan klik ke papan
	add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(560, 0)
	_style = UIStyle.panel_style(DEFAULT_ACCENT, 16, 22)
	_panel.add_theme_stylebox_override("panel", _style)
	center.add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)

	_header = Label.new()
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header.add_theme_font_size_override("font_size", 20)
	v.add_child(_header)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 38)
	_title.add_theme_constant_override("outline_size", 8)
	_title.add_theme_color_override("font_outline_color", Color.BLACK)
	v.add_child(_title)

	_body = Label.new()
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override("font_size", 22)
	v.add_child(_body)

	v.add_child(HSeparator.new())

	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 10)
	v.add_child(_grid)

	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 12)
	_bar_fill = UIStyle.style_bar(_bar, DEFAULT_ACCENT)
	v.add_child(_bar)

	_time_label = Label.new()
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time_label.add_theme_font_size_override("font_size", 14)
	v.add_child(_time_label)
	hide()

func _process(delta: float) -> void:
	if not _active or not _counting:
		return
	_remaining -= delta
	_bar.value = maxf(_remaining, 0.0)
	_time_label.text = "Sisa waktu: %d detik" % ceili(maxf(_remaining, 0.0))
	var low := _remaining <= LOW_SECONDS
	if low != _is_low:
		_is_low = low
		_bar_fill.bg_color = UIStyle.LOW_TIME_COLOR if low else _accent
		_time_label.add_theme_color_override("font_color",
				UIStyle.LOW_TIME_COLOR if low else Color.WHITE)
	if _remaining <= 0.0:
		_emit_choice(_default)

# pintasan keyboard: angka 1-9 memilih opsi; bila hanya satu opsi, Enter / Spasi juga bisa
func _unhandled_key_input(event: InputEvent) -> void:
	if not _active:
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var i := -1
	if k.keycode >= KEY_1 and k.keycode <= KEY_9:
		i = k.keycode - KEY_1
	elif _count == 1 and (k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER \
			or k.keycode == KEY_SPACE):
		i = 0
	if i >= 0 and i < _count:
		get_viewport().set_input_as_handled()
		_emit_choice(i)

func _emit_choice(i: int) -> void:
	if not _active:
		return
	_active = false
	chosen.emit(i)

# text   : teks pertanyaan. Bila accent diberikan, baris pertama dianggap nama pemain
#          (ditampilkan kecil berwarna), dan teks yang diawali "KESEMPATAN!" tampil
#          sebagai kartu Kesempatan.
# accent : warna pemain (opsional). Tanpa ini, semua teks tampil apa adanya.
func ask(text: String, options: Array, timeout := 20.0, default_index := 0,
		accent := Color.TRANSPARENT) -> int:
	var has_accent := accent.a > 0.0
	var header := ""
	var body := text
	var title := ""
	var border := accent if has_accent else DEFAULT_ACCENT

	if has_accent:
		var lines := text.split("\n")
		if lines.size() >= 2:
			header = lines[0]
			lines = lines.slice(1)
		if lines.size() >= 1 and lines[0] == "KESEMPATAN!":
			title = "KESEMPATAN!"
			border = CHANCE_COLOR
			lines = lines.slice(1)
		body = "\n".join(lines)

	_accent = border
	_style.border_color = border
	_header.visible = header != ""
	_header.text = header
	_header.add_theme_color_override("font_color", accent if has_accent else Color.WHITE)
	_title.visible = title != ""
	_title.text = title
	_title.add_theme_color_override("font_color", border)
	_body.text = body

	_build_buttons(options, default_index)

	_counting = timeout > 0.0
	_bar.visible = _counting
	_time_label.visible = _counting
	_remaining = timeout
	_bar.max_value = maxf(timeout, 1.0)
	_bar.value = timeout
	_is_low = false
	_bar_fill.bg_color = border
	_time_label.add_theme_color_override("font_color", Color.WHITE)
	_default = default_index
	_active = true
	show()
	UIStyle.fade_in(_dim)
	UIStyle.pop_in(_panel)
	var result: int = await chosen
	hide()
	return result

func _build_buttons(options: Array, default_index: int) -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_count = options.size()
	var longest := 0
	for o in options:
		longest = maxi(longest, str(o).length())
	var long_text := longest > 14
	if long_text:
		_grid.columns = 1 if _count <= 3 else 2
	else:
		_grid.columns = clampi(_count, 1, 4)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL if long_text \
			else Control.SIZE_SHRINK_CENTER
	for i in _count:
		var label := str(options[i])
		if _count > 1:
			label = "%d. %s" % [i + 1, label]
		# pilihan bawaan (saat waktu habis) disorot merah muda, lainnya abu-abu
		var colors: Array = UIStyle.PINK if i == default_index else UIStyle.GRAY
		var b := UIStyle.make_button(label, Vector2(150, 52), colors, 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): _emit_choice(i))
		_grid.add_child(b)
