extends Control

const GAME_TITLE := "MONOPOLI NUSANTARA"
const GAME_SCENE := "res://scenes/main.tscn"
const TYPES := ["Manusia", "AI", "Kosong"]
const DEFAULT_TYPES := [0, 1, 2, 2]

var main_box: VBoxContainer
var setup_box: VBoxContainer
var credits_box: VBoxContainer
var slot_type: Array[OptionButton] = []
var slot_name: Array[LineEdit] = []
var error_label: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color("1b2a41")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	main_box = _make_box(center)
	main_box.add_child(_title(GAME_TITLE, 56))
	main_box.add_child(_spacer(30))
	main_box.add_child(_btn("PLAY", func(): _show(setup_box)))
	main_box.add_child(_btn("CREDITS", func(): _show(credits_box)))
	main_box.add_child(_btn("EXIT GAME", func(): get_tree().quit()))

	setup_box = _make_box(center)
	setup_box.add_child(_title("Pengaturan Pemain", 40))
	setup_box.add_child(_spacer(10))
	for i in 4:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		setup_box.add_child(row)

		var lbl := Label.new()
		lbl.text = "Slot %d" % (i + 1)
		lbl.custom_minimum_size = Vector2(70, 0)
		lbl.add_theme_font_size_override("font_size", 22)
		row.add_child(lbl)

		var opt := OptionButton.new()
		for t in TYPES:
			opt.add_item(t)
		opt.select(DEFAULT_TYPES[i])
		opt.custom_minimum_size = Vector2(150, 44)
		opt.add_theme_font_size_override("font_size", 20)
		row.add_child(opt)
		slot_type.append(opt)

		var ed := LineEdit.new()
		ed.placeholder_text = "Nama (opsional)"
		ed.max_length = 14
		ed.custom_minimum_size = Vector2(260, 44)
		ed.add_theme_font_size_override("font_size", 20)
		row.add_child(ed)
		slot_name.append(ed)

	error_label = Label.new()
	error_label.add_theme_color_override("font_color", Color("ff6b6b"))
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	setup_box.add_child(error_label)
	setup_box.add_child(_btn("MULAI", _on_start))
	setup_box.add_child(_btn("KEMBALI", func(): _show(main_box)))

	credits_box = _make_box(center)
	credits_box.add_child(_title("Credits", 40))
	var txt := Label.new()
	txt.text = "Game dan kode: Anendi Abdillah Syam\nDibuat dengan Godot Engine\n\nTerinspirasi dari permainan papan bergaya Monopoli."
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	txt.add_theme_font_size_override("font_size", 22)
	credits_box.add_child(txt)
	credits_box.add_child(_spacer(20))
	credits_box.add_child(_btn("KEMBALI", func(): _show(main_box)))

	_show(main_box)

func _show(box: Control) -> void:
	for b in [main_box, setup_box, credits_box]:
		b.visible = (b == box)
	error_label.text = ""

func _on_start() -> void:
	var configs: Array = []
	for i in 4:
		var kind: int = slot_type[i].selected
		if kind == 2:
			continue
		var is_ai := kind == 1
		var nm := slot_name[i].text.strip_edges()
		if nm == "":
			nm = ("Komputer %d" if is_ai else "Pemain %d") % (i + 1)
		configs.append({"name": nm, "is_ai": is_ai})
	if configs.size() < 2:
		error_label.text = "Minimal 2 pemain harus dipilih."
		return
	GameConfig.players = configs
	get_tree().change_scene_to_file(GAME_SCENE)

# ---------- pembantu tampilan ----------
func _make_box(parent: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	parent.add_child(v)
	return v

func _title(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("ffd54f"))
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	return l

func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c

func _btn(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(320, 64)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	var colors := {"normal": Color("ec2f9a"), "hover": Color("ff5cb8"), "pressed": Color("b71c78")}
	for key in colors:
		var sb := StyleBoxFlat.new()
		sb.bg_color = colors[key]
		sb.set_corner_radius_all(32)
		sb.set_border_width_all(4)
		sb.border_color = Color.WHITE
		b.add_theme_stylebox_override(key, sb)
	b.pressed.connect(on_press)
	return b
