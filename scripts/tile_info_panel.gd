class_name TileInfoPanel extends CanvasLayer

const SIZE := 470.0
const GROUP_NAMES := ["", "Hijau muda", "Hijau tua", "Biru muda", "Biru tua",
		"Merah muda", "Ungu", "Oranye", "Merah"]

var tiles: Array[BoardTile] = []
var players: Array[Player] = []
var tile_index := -1

var _style: StyleBoxFlat
var _swatch: ColorRect
var _title: Label
var _body: VBoxContainer

func setup(t: Array[BoardTile], pl: Array[Player]) -> void:
	tiles = t
	players = pl

func _ready() -> void:
	layer = 8
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE   # klik di luar panel tembus ke papan
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(SIZE, SIZE)
	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.08, 0.09, 0.14, 0.95)
	_style.set_corner_radius_all(16)
	_style.set_content_margin_all(16)
	_style.set_border_width_all(5)
	_style.shadow_size = 12
	_style.shadow_color = Color(0, 0, 0, 0.5)
	panel.add_theme_stylebox_override("panel", _style)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	_swatch = ColorRect.new()
	_swatch.custom_minimum_size = Vector2(16, 36)
	head.add_child(_swatch)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 28)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	head.add_child(_title)
	var close := Button.new()
	close.text = "X"
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size = Vector2(40, 40)
	close.pressed.connect(hide_panel)
	head.add_child(close)

	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 6)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_body)

	var hint := Label.new()
	hint.text = "Klik petak lain untuk berpindah. Klik di luar panel atau tekan Esc untuk menutup."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate = Color(1, 1, 1, 0.55)
	v.add_child(hint)
	hide()

func show_tile(i: int) -> void:
	tile_index = i
	refresh()
	show()

func hide_panel() -> void:
	hide()

# dipanggil lagi saat keadaan game berubah supaya isinya selalu terbaru
func refresh() -> void:
	if tile_index < 0 or tile_index >= tiles.size():
		return
	var t := tiles[tile_index]
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var col := _tile_color(t)
	_title.text = t.tile_name
	_swatch.color = col
	_style.border_color = col

	_line(_type_text(t), 16, Color(1, 1, 1, 0.7))
	match t.type:
		BoardTile.Type.PROPERTY:
			_property_info(t)
		BoardTile.Type.SPECIAL:
			_special_info(t)
		_:
			var l := _line(_description(t), 18)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# ---------- isi per jenis petak ----------
func _property_info(t: BoardTile) -> void:
	_owner_lines(t)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 28)
	_body.add_child(grid)
	_cells(grid, ["Level", "Sewa dasar", "Biaya"], Color(1, 1, 1, 0.6))
	for l in 5:
		var cost := t.price if l == 0 else int(t.price * Rules.BUILD_MULT[l])
		var here := t.owner_id >= 0 and t.level == l
		_cells(grid, [Board.LEVEL_NAMES[l], Rules.fmt(int(t.price * Rules.RENT_MULT[l])),
				Rules.fmt(cost)], Color("ffd54f") if here else Color.WHITE)
	var note := _line("Sewa x2 bila satu kelompok warna dikuasai satu pemain, dan x2 lagi saat Festival.", 12,
			Color(1, 1, 1, 0.55))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if t.owner_id >= 0:
		_line("Sewa saat ini: %s" % Rules.fmt(Rules.calc_rent(t, tiles)), 20, Color("7cfc00"))
		if t.festival_mult > 1:
			_line("FESTIVAL aktif (sewa x2)", 16, Color("ba68c8"))
		if Rules.can_takeover(t):
			_line("Harga ambil alih: %s" % Rules.fmt(Rules.takeover_price(t)), 16)
		else:
			_line("Landmark tidak bisa diambil alih", 16)
		_line("Harga jual: %s" % Rules.fmt(Rules.sell_price(t)), 16)

func _special_info(t: BoardTile) -> void:
	_owner_lines(t)
	var have := Rules.special_count(tiles, t.owner_id) if t.owner_id >= 0 else 0
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	_body.add_child(grid)
	_cells(grid, ["Punya", "Sewa"], Color(1, 1, 1, 0.6))
	for n in range(1, 5):
		_cells(grid, ["%d tempat spesial" % n,
				Rules.fmt(int(t.price * Rules.SPECIAL_RENT_RATE) * n)],
				Color("ffd54f") if have == n else Color.WHITE)
	var note := _line("Hanya tanah yang bisa dibeli. Tidak bisa diambil alih. Memiliki 4 tempat spesial membuatmu menang.", 12,
			Color(1, 1, 1, 0.55))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if t.owner_id >= 0:
		_line("Sewa saat ini: %s" % Rules.fmt(Rules.calc_rent(t, tiles)), 20, Color("7cfc00"))
		if t.festival_mult > 1:
			_line("FESTIVAL aktif (sewa x2)", 16, Color("ba68c8"))
		_line("Harga jual: %s" % Rules.fmt(Rules.sell_price(t)), 16)

func _owner_lines(t: BoardTile) -> void:
	if t.owner_id >= 0:
		var o := players[t.owner_id]
		_line("Pemilik: %s" % o.player_name, 20, Rules.PLAYER_COLORS[t.owner_id])
		_line("Level: %s" % Board.LEVEL_NAMES[t.level], 16)
	else:
		_line("Belum dimiliki. Harga beli: %s" % Rules.fmt(t.price), 20)

func _description(t: BoardTile) -> String:
	match t.type:
		BoardTile.Type.START:
			return "Terima %s setiap melewati START. Berhenti tepat di START: bangun satu petakmu." % Rules.fmt(GameManager.START_BONUS)
		BoardTile.Type.CHANCE:
			return "Ambil satu kartu Kesempatan: uang, pindah petak, penjara, Festival, atau renovasi gratis."
		BoardTile.Type.JAIL:
			return "Mendarat di sini masuk penjara. Keluar dengan dadu kembar atau bayar denda %s. Di giliran ke-3 bebas otomatis." % Rules.fmt(GameManager.JAIL_FINE)
		BoardTile.Type.FESTIVAL:
			return "Pilih satu petak milikmu. Sewanya jadi 2 kali lipat sampai Festival dipindahkan."
		BoardTile.Type.STATION:
			return "Bayar %s untuk naik ke petak mana saja di depan. Setelah naik, giliran langsung berganti." % Rules.fmt(GameManager.STATION_FEE)
		BoardTile.Type.TAX:
			return "Bayar pajak %s ke bank." % Rules.fmt(GameManager.TAX_AMOUNT)
	return ""

func _type_text(t: BoardTile) -> String:
	match t.type:
		BoardTile.Type.PROPERTY:
			return "Kota - kelompok %s" % GROUP_NAMES[t.group]
		BoardTile.Type.SPECIAL:
			return "Tempat spesial"
		BoardTile.Type.START:
			return "Titik awal"
		BoardTile.Type.CHANCE:
			return "Kartu Kesempatan"
		BoardTile.Type.JAIL:
			return "Penjara"
		BoardTile.Type.FESTIVAL:
			return "Festival"
		BoardTile.Type.STATION:
			return "Kereta Api"
		BoardTile.Type.TAX:
			return "Pajak"
	return ""

func _tile_color(t: BoardTile) -> Color:
	if t.type == BoardTile.Type.PROPERTY:
		return Board.GROUP_COLORS[t.group]
	return Board.TYPE_COLORS[t.type]

# ---------- pembantu tampilan ----------
func _line(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	_body.add_child(l)
	return l

func _cells(grid: GridContainer, texts: Array, color: Color) -> void:
	for s in texts:
		var l := Label.new()
		l.text = str(s)
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", color)
		grid.add_child(l)
