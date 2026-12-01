class_name UIStyle

# Gaya bersama untuk semua pop-up (DecisionPopup, BuildPanel, TileInfoPanel, WinPanel).
# Ubah tampilan di sini, semua panel ikut berubah.

const BG := Color(0.08, 0.09, 0.14, 0.96)

# warna tombol: [normal, hover, ditekan]
const PINK := [Color("ec2f9a"), Color("ff5cb8"), Color("b71c78")]
const BLUE := [Color("1e88e5"), Color("4aa3f0"), Color("1565c0")]
const GRAY := [Color("5c6478"), Color("737c93"), Color("464c5d")]

const LOW_TIME_COLOR := Color("ff5252")


static func panel_style(border: Color, radius := 16, margin := 18, border_w := 5,
		shadow := 14, bg := BG) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	s.set_border_width_all(border_w)
	s.border_color = border
	s.shadow_size = shadow
	s.shadow_color = Color(0, 0, 0, 0.55)
	return s


# colors = [normal, hover, ditekan] (lihat PINK / BLUE / GRAY)
static func style_button(b: Button, size: Vector2, colors: Array, font_size := 20) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", font_size)
	for key in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(key, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.7, 0.7, 0.75))
	var cols := {"normal": colors[0], "hover": colors[1], "pressed": colors[2],
			"disabled": Color(0.3, 0.3, 0.36)}
	for key in cols:
		var sb := StyleBoxFlat.new()
		sb.bg_color = cols[key]
		sb.set_corner_radius_all(int(size.y / 2.0))
		sb.set_border_width_all(3)
		sb.border_color = Color(0.5, 0.5, 0.56) if key == "disabled" else Color.WHITE
		b.add_theme_stylebox_override(key, sb)


static func make_button(text: String, size: Vector2, colors: Array, font_size := 20) -> Button:
	var b := Button.new()
	b.text = text
	style_button(b, size, colors, font_size)
	return b


# lapisan gelap di belakang pop-up (sekaligus menahan klik ke papan)
static func dim(alpha := 0.45) -> ColorRect:
	var d := ColorRect.new()
	d.color = Color(0, 0, 0, alpha)
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	return d


# bar waktu; mengembalikan StyleBox isiannya supaya warnanya bisa diubah
static func style_bar(bar: ProgressBar, fill: Color) -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.12)
	bg.set_corner_radius_all(6)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	return fg


# panel muncul sambil membesar sedikit dengan efek memantul
# (dipanggil setelah show(); tidak perlu di-await)
static func pop_in(node: Control, dur := 0.25) -> void:
	if not node.is_inside_tree():
		return
	node.scale = Vector2(0.85, 0.85)
	node.modulate.a = 0.0
	await node.get_tree().process_frame
	if not node.is_inside_tree():
		return
	node.pivot_offset = node.size / 2.0
	var tw := node.create_tween().set_parallel(true)
	tw.tween_property(node, "scale", Vector2.ONE, dur) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "modulate:a", 1.0, dur * 0.7)


static func fade_in(node: CanvasItem, dur := 0.18) -> void:
	node.modulate.a = 0.0
	node.create_tween().tween_property(node, "modulate:a", 1.0, dur)
