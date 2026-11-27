class_name Board extends Node2D

signal tile_picked(index: int)
signal tile_clicked(index: int)

const SIDE := 8
const TILE_W := 128.0
const TILE_H := 64.0
const PIECE_OFFSETS := [Vector2(-14, 0), Vector2(14, 0), Vector2(0, -8), Vector2(0, 8)]
const LEVEL_NAMES := ["Tanah", "Rumah 1", "Rumah 2", "Rumah 3", "Landmark"]
const GROUP_COLORS := {
	BoardTile.Group.NONE: Color("d9d2c3"),
	BoardTile.Group.LIGHT_GREEN: Color("8fe388"),
	BoardTile.Group.DARK_GREEN: Color("2e8b57"),
	BoardTile.Group.LIGHT_BLUE: Color("7fd6ff"),
	BoardTile.Group.DARK_BLUE: Color("2c4fb3"),
	BoardTile.Group.PINK: Color("ff8fc7"),
	BoardTile.Group.PURPLE: Color("9b59d0"),
	BoardTile.Group.ORANGE: Color("ff9a3c"),
	BoardTile.Group.RED: Color("d93a3a"),
}
const TYPE_COLORS := {
	BoardTile.Type.START: Color("66bb6a"),
	BoardTile.Type.CHANCE: Color("ffb74d"),
	BoardTile.Type.JAIL: Color("90a4ae"),
	BoardTile.Type.FESTIVAL: Color("ba68c8"),
	BoardTile.Type.STATION: Color("4fc3f7"),
	BoardTile.Type.TAX: Color("e57373"),
	BoardTile.Type.SPECIAL: Color("f0d98a"),
}

var tile_positions: Array[Vector2] = []
var tiles: Array[BoardTile] = []
var labels: Array[Label] = []
var buildings: Array[BuildingView] = []
var highlights: Array[Polygon2D] = []
var art_mode := false   # true bila res://art/board.png tersedia

# ---- mode memilih petak dengan klik ----
var picking := false
var pick_prompt := ""
var pick_time_left := 0.0
var _pick_candidates: Array[int] = []
var _pick_default := 0
var _pick_timeout := 0.0
var _pick_cancel := false

func _ready() -> void:
	y_sort_enabled = true
	art_mode = BoardArt.has_board_image()
	add_child(BoardArt.new())

	tiles = TileDB.build()
	var path := build_path()
	var diamond := PackedVector2Array([
		Vector2(0, -TILE_H / 2), Vector2(TILE_W / 2, 0),
		Vector2(0, TILE_H / 2), Vector2(-TILE_W / 2, 0)])
	var inner := PackedVector2Array()
	for v in diamond:
		inner.append(v * 0.8)
	var outline: PackedVector2Array = diamond.duplicate()
	outline.append(diamond[0])

	for i in tiles.size():
		var pos := grid_to_iso(path[i])
		tile_positions.append(pos)

		var poly := Polygon2D.new()
		poly.polygon = diamond
		poly.color = _tile_color(tiles[i])
		poly.position = pos
		poly.z_index = -1
		poly.visible = not art_mode
		add_child(poly)

		var bevel := Polygon2D.new()
		bevel.polygon = inner
		bevel.color = Color(1, 1, 1, 0.16)
		bevel.position = pos
		bevel.z_index = -1
		bevel.visible = not art_mode
		add_child(bevel)

		var ln := Line2D.new()
		ln.points = outline
		ln.width = 2.0
		ln.default_color = Color(0, 0, 0, 0.4)
		ln.position = pos
		ln.z_index = -1
		ln.visible = not art_mode
		add_child(ln)

		var hl := Polygon2D.new()
		hl.polygon = diamond
		hl.color = Color(1, 1, 0.3, 0.55)
		hl.position = pos
		hl.visible = false
		add_child(hl)
		highlights.append(hl)

		var bv := BuildingView.new()
		bv.position = pos + Vector2(0, -6)
		bv.z_index = 1
		add_child(bv)
		buildings.append(bv)

		var lbl := Label.new()
		lbl.custom_minimum_size = Vector2(80, 0)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.position = pos + Vector2(-40, 2)
		lbl.z_index = 10
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_constant_override("outline_size", 4)
		lbl.add_theme_color_override("font_outline_color", Color.BLACK)
		add_child(lbl)
		labels.append(lbl)

		refresh_tile(i)

func _tile_color(t: BoardTile) -> Color:
	if t.type == BoardTile.Type.PROPERTY:
		return GROUP_COLORS[t.group]
	return TYPE_COLORS[t.type]

func grid_to_iso(g: Vector2i) -> Vector2:
	return Vector2(g.x - g.y, g.x + g.y) * Vector2(TILE_W, TILE_H) * 0.5

func build_path() -> Array[Vector2i]:
	var p: Array[Vector2i] = []
	for i in SIDE: p.append(Vector2i(SIDE - i, SIDE))  # START (bawah) -> Penjara (kiri)
	for i in SIDE: p.append(Vector2i(0, SIDE - i))     # Penjara -> Festival (atas)
	for i in SIDE: p.append(Vector2i(i, 0))            # Festival -> Kereta (kanan)
	for i in SIDE: p.append(Vector2i(SIDE, i))         # Kereta -> START
	return p

func refresh_tile(i: int) -> void:
	var t := tiles[i]
	var txt := "" if art_mode else t.tile_name
	if t.owner_id >= 0:
		txt += ("" if txt == "" else "\n") + "P%d" % (t.owner_id + 1)
	labels[i].text = txt
	var is_prop := t.type == BoardTile.Type.PROPERTY or t.type == BoardTile.Type.SPECIAL
	if t.owner_id >= 0 and is_prop:
		buildings[i].set_state(Rules.PLAYER_COLORS[t.owner_id], t.level,
				t.type == BoardTile.Type.SPECIAL, t.festival_mult > 1)
	else:
		buildings[i].clear()

func place_player(p: Player, idx: int) -> void:
	p.index = idx
	p.z_index = 5
	p.position = tile_positions[idx] + PIECE_OFFSETS[p.id]

func hop_to(p: Player, idx: int, dur := 0.25) -> void:
	p.index = idx
	var t := create_tween().set_parallel(true)
	t.tween_property(p, "position", tile_positions[idx] + PIECE_OFFSETS[p.id], dur)
	t.tween_property(p, "lift", 16.0, dur * 0.5) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(p, "lift", 0.0, dur * 0.5).set_delay(dur * 0.5) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await t.finished

# teks melayang naik lalu memudar (untuk +/- uang)
func float_text(pos: Vector2, text: String, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.z_index = 30
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.position = pos + Vector2(-40, -70)
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 50.0, 1.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)

# ---------- memilih petak dengan klik ----------
func pick_tile(candidates: Array[int], prompt: String, timeout: float, default_tile: int,
		cancellable := false) -> int:
	_pick_candidates = candidates
	pick_prompt = prompt
	_pick_default = default_tile
	_pick_timeout = timeout
	_pick_cancel = cancellable
	pick_time_left = timeout
	picking = true
	for i in candidates:
		highlights[i].show()
	var result: int = await tile_picked
	return result

func _finish_pick(i: int) -> void:
	if not picking:
		return
	picking = false
	for c in _pick_candidates:
		highlights[c].hide()
	tile_picked.emit(i)

func _process(delta: float) -> void:
	if not picking:
		return
	if _pick_timeout > 0.0:
		pick_time_left -= delta
		if pick_time_left <= 0.0:
			_finish_pick(_pick_default)
			return
	var a := 0.35 + 0.25 * sin(Time.get_ticks_msec() / 150.0)
	for i in _pick_candidates:
		highlights[i].color.a = a

func _inside(m: Vector2, i: int) -> bool:
	var d := (m - tile_positions[i]).abs()
	return d.x / (TILE_W * 0.5) + d.y / (TILE_H * 0.5) <= 1.0

func _unhandled_input(event: InputEvent) -> void:
	var e := event as InputEventMouseButton
	if e == null or not e.pressed:
		return
	var m := get_local_mouse_position()
	if picking:
		if e.button_index == MOUSE_BUTTON_RIGHT and _pick_cancel:
			_finish_pick(-1)
			get_viewport().set_input_as_handled()
			return
		if e.button_index != MOUSE_BUTTON_LEFT:
			return
		for i in _pick_candidates:
			if _inside(m, i):
				_finish_pick(i)
				get_viewport().set_input_as_handled()
				return
		return
	if e.button_index != MOUSE_BUTTON_LEFT:
		return
	for i in tiles.size():
		if _inside(m, i):
			tile_clicked.emit(i)
			return
	tile_clicked.emit(-1)
