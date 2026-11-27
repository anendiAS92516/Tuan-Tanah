extends Node2D

@onready var board: Board = $Board
@onready var gm: GameManager = $GameManager
@onready var popup: DecisionPopup = $DecisionPopup
@onready var ui: CanvasLayer = $UI
@onready var roll_btn: Button = $UI/RollButton
@onready var log_label: Label = $UI/LogLabel
@onready var clock: Label = $UI/TimerLabel
@onready var hint: Label = $UI/HintLabel

var log_lines: Array[String] = []
var panels: Array[PlayerPanel] = []
var dice: DiceView
var sfx: Sfx
var info: TileInfoPanel
var win_panel: WinPanel
var build_panel: BuildPanel

var _money := {}
var _idx := {}
var _jail := {}
var _dead := {}
var _tile_snap: Array = []
var _last_turn := -1
var _last_tick := -1
var _popup_was_visible := false

func _ready() -> void:
	sfx = Sfx.new()
	add_child(sfx)
	sfx.start_music()

	_style_roll_button()
	_style_labels()

	dice = DiceView.new()
	board.add_child(dice)
	dice.position = Vector2(0, 156)
	dice.z_index = 20

	roll_btn.pressed.connect(_on_roll)
	gm.state_changed.connect(_refresh)
	gm.log_message.connect(_on_log)
	gm.dice_rolled.connect(_on_dice)
	gm.game_over.connect(_on_game_over)

	var configs: Array = GameConfig.players
	if configs.is_empty():   # jalan langsung dari main.tscn (untuk uji)
		configs = [
			{"name": "Pemain 1", "is_ai": false},
			{"name": "Pemain 2", "is_ai": true},
		]
	build_panel = BuildPanel.new()
	add_child(build_panel)
	build_panel.tiles = board.tiles
	gm.build_panel = build_panel
	win_panel = WinPanel.new()
	add_child(win_panel)
	gm.setup(board, popup, configs)
	
	info = TileInfoPanel.new()
	add_child(info)
	info.setup(board.tiles, gm.players)
	board.tile_clicked.connect(_on_tile_clicked)

	for p in gm.players:
		var panel := PlayerPanel.new()
		ui.add_child(panel)
		panel.setup(p)
		_place_panel(panel, p.id)
		panels.append(panel)

	var keys := Label.new()
	keys.text = "M musik    N efek suara    Esc menu"
	keys.add_theme_font_size_override("font_size", 13)
	keys.add_theme_constant_override("outline_size", 4)
	keys.add_theme_color_override("font_outline_color", Color.BLACK)
	keys.modulate = Color(1, 1, 1, 0.75)
	ui.add_child(keys)
	keys.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 8)
	keys.grow_horizontal = Control.GROW_DIRECTION_BOTH
	keys.grow_vertical = Control.GROW_DIRECTION_BEGIN

	_refresh()

# slot 0 kiri-atas, 1 kanan-bawah, 2 kanan-atas, 3 kiri-bawah
func _place_panel(panel: PlayerPanel, slot: int) -> void:
	var m := 28.0
	var right := slot == 1 or slot == 2
	var bottom := slot == 1 or slot == 3
	var ax := 1.0 if right else 0.0
	var ay := 1.0 if bottom else 0.0
	panel.anchor_left = ax
	panel.anchor_right = ax
	panel.anchor_top = ay
	panel.anchor_bottom = ay
	# panel melebar ke arah dalam layar, bukan keluar layar
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN if right else Control.GROW_DIRECTION_END
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN if bottom else Control.GROW_DIRECTION_END
	panel.offset_left = -m if right else m
	panel.offset_right = panel.offset_left
	panel.offset_top = -m if bottom else m
	panel.offset_bottom = panel.offset_top

func _style_roll_button() -> void:
	roll_btn.text = "ROLL"
	roll_btn.focus_mode = Control.FOCUS_NONE
	roll_btn.custom_minimum_size = Vector2(260, 90)
	roll_btn.add_theme_font_size_override("font_size", 40)
	roll_btn.add_theme_color_override("font_color", Color.WHITE)
	roll_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	roll_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	var colors := {"normal": Color("ec2f9a"), "hover": Color("ff5cb8"), "pressed": Color("b71c78")}
	for key in colors:
		var sb := StyleBoxFlat.new()
		sb.bg_color = colors[key]
		sb.set_corner_radius_all(45)
		sb.set_border_width_all(5)
		sb.border_color = Color.WHITE
		sb.shadow_size = 8
		sb.shadow_color = Color(0, 0, 0, 0.4)
		roll_btn.add_theme_stylebox_override(key, sb)
	roll_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	roll_btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	roll_btn.grow_vertical = Control.GROW_DIRECTION_BOTH

func _style_labels() -> void:
	clock.add_theme_font_size_override("font_size", 28)
	clock.add_theme_constant_override("outline_size", 6)
	clock.add_theme_color_override("font_outline_color", Color.BLACK)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 8)
	clock.grow_horizontal = Control.GROW_DIRECTION_BOTH

	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_constant_override("outline_size", 6)
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 56)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH

	log_label.add_theme_font_size_override("font_size", 13)
	log_label.add_theme_constant_override("outline_size", 4)
	log_label.add_theme_color_override("font_outline_color", Color.BLACK)
	log_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 0)
	log_label.position = Vector2(16, 150)

func _process(_delta: float) -> void:
	var t := ceili(gm.time_left)
	clock.text = "Sisa waktu  %02d:%02d" % [floori(t / 60.0), t % 60]
	clock.modulate = Color.RED if gm.time_left < 60.0 else Color.WHITE
	if gm.state == GameManager.State.WAIT_ROLL and not gm.current.is_ai:
		roll_btn.text = "ROLL (%d)" % ceili(maxf(gm.roll_time_left, 0.0))
	else:
		roll_btn.text = "ROLL"
	if board.picking:
		hint.text = "%s  (%d)" % [board.pick_prompt, ceili(maxf(board.pick_time_left, 0.0))]
	else:
		hint.text = ""
	_watch()
	if info.visible and (popup.visible or board.picking):
		info.hide_panel()

# ---------- pemantau: suara dan teks melayang ----------
func _watch() -> void:
	for p in gm.players:
		var last_money: int = _money.get(p.id, p.money)
		if p.money != last_money:
			var d := p.money - last_money
			board.float_text(p.position, ("+" if d > 0 else "-") + Rules.fmt(absi(d)),
					Color("7cfc00") if d > 0 else Color("ff6b6b"))
			sfx.play("coin_in" if d > 0 else "coin_out")
		_money[p.id] = p.money

		if p.index != _idx.get(p.id, p.index):
			sfx.play("hop")
		_idx[p.id] = p.index

		if p.in_jail and not _jail.get(p.id, false):
			sfx.play("jail")
		_jail[p.id] = p.in_jail

		if p.bankrupt and not _dead.get(p.id, false):
			sfx.play("bankrupt")
		_dead[p.id] = p.bankrupt

	if _tile_snap.size() != board.tiles.size():
		_tile_snap.clear()
		for t in board.tiles:
			_tile_snap.append([t.owner_id, t.level, t.festival_mult])
	else:
		for i in board.tiles.size():
			var t := board.tiles[i]
			var old: Array = _tile_snap[i]
			if t.owner_id != old[0] and t.owner_id != -1:
				sfx.play("buy")
			elif t.level > old[1]:
				sfx.play("build")
			elif t.festival_mult > old[2]:
				sfx.play("festival")
			_tile_snap[i] = [t.owner_id, t.level, t.festival_mult]
	var modal := popup.visible or build_panel.visible
	if modal and not _popup_was_visible:
		sfx.play("popup")
	_popup_was_visible = modal
	
	if info.visible and (modal or board.picking):
		info.hide_panel()

	if gm.current_idx != _last_turn:
		_last_turn = gm.current_idx
		sfx.play("click")

	if gm.state == GameManager.State.WAIT_ROLL and not gm.current.is_ai:
		var s := ceili(gm.roll_time_left)
		if s != _last_tick and s <= 5 and s > 0:
			sfx.play("tick")
		_last_tick = s

# ---------- input ----------
func _on_roll() -> void:
	if gm.state == GameManager.State.WAIT_ROLL and not gm.current.is_ai:
		gm.play_turn()

func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_M:
			sfx.toggle_music()
		KEY_N:
			sfx.toggle_sfx()
		KEY_ESCAPE:
			if info.visible:
				info.hide_panel()
			else:
				_ask_menu()

func _ask_menu() -> void:
	if gm.state != GameManager.State.WAIT_ROLL or gm.current.is_ai or popup.visible or build_panel.visible:
		return
	gm.paused = true
	var c: int = await popup.ask("Kembali ke menu utama?\n(permainan ini dibatalkan)",
			["Lanjut main", "Menu utama"], 0.0, 0)
	gm.paused = false
	if c == 1:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

# ---------- event game ----------
func _on_dice(d: Vector2i) -> void:
	info.hide_panel()
	sfx.play("roll")
	dice.play(d)

func _on_log(text: String) -> void:
	log_lines.append(text)
	if log_lines.size() > 6:
		log_lines.pop_front()
	log_label.text = "\n".join(log_lines)
	_refresh()
	if info!= null and info.visible:
		info.refresh()

func _on_game_over(winner: Player, reason: String) -> void:
	sfx.play("win")
	_confetti()
	if info != null:
		info.hide_panel()
	var order: Array[Player] = []
	order.assign(gm.players)
	order.sort_custom(_rank_less)
	order.erase(winner)
	order.push_front(winner)
	var rows: Array[Dictionary] = []
	for p in order:
		var count := 0
		var landmarks := 0
		for t in board.tiles:
			if t.owner_id == p.id:
				count += 1
				if t.level == 4:
					landmarks += 1
		rows.append({"name": p.player_name, "color": p.color, "is_ai": p.is_ai,
				"money": p.money, "worth": gm.net_worth(p), "tiles": count,
				"landmarks": landmarks, "bankrupt": p.bankrupt, "winner": p == winner})
	var elapsed := GameManager.GAME_DURATION - gm.time_left
	var c: int = await win_panel.show_result(winner, reason, rows, elapsed)
	match c:
		0: get_tree().reload_current_scene()
		1: get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		_: get_tree().quit()

func _confetti() -> void:
	var c := CPUParticles2D.new()
	var conf_layer := CanvasLayer.new()
	conf_layer.layer = 21
	add_child(conf_layer)
	conf_layer.add_child(c)
	c.position = Vector2(640, -10)
	c.amount = 180
	c.lifetime = 5.0
	c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	c.emission_rect_extents = Vector2(660, 4)
	c.direction = Vector2(0, 1)
	c.spread = 25.0
	c.gravity = Vector2(0, 160)
	c.initial_velocity_min = 60.0
	c.initial_velocity_max = 180.0
	c.angular_velocity_min = -240.0
	c.angular_velocity_max = 240.0
	c.scale_amount_min = 5.0
	c.scale_amount_max = 9.0
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	g.colors = PackedColorArray([Color("e53935"), Color("1e88e5"), Color("43a047"),
			Color("fdd835"), Color("ec2f9a")])
	c.color_initial_ramp = g
	c.emitting = true

func _rank_less(a: Player, b: Player) -> bool:
	if a.bankrupt != b.bankrupt:
		return b.bankrupt
	return gm.net_worth(a) > gm.net_worth(b)

func _refresh() -> void:
	roll_btn.visible = gm.state == GameManager.State.WAIT_ROLL and not gm.current.is_ai
	var order: Array[Player] = []
	order.assign(gm.players)
	order.sort_custom(_rank_less)
	for panel in panels:
		panel.refresh(order.find(panel.player) + 1, gm.net_worth(panel.player),
				panel.player == gm.current)

func _on_tile_clicked(i: int) -> void:
	if popup.visible or board.picking or build_panel.visible:
		return
	if i < 0:
		info.hide_panel()
	elif info.visible and info.tile_index == i:
		info.hide_panel()
	else:
		info.show_tile(i)
