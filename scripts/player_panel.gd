class_name PlayerPanel extends PanelContainer

var player: Player
var _rank: Label
var _money: Label
var _worth: Label
var _style: StyleBoxFlat

func setup(p: Player) -> void:
	player = p
	custom_minimum_size = Vector2(270, 0)
	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.08, 0.09, 0.14, 0.88)
	_style.set_corner_radius_all(12)
	_style.set_content_margin_all(10)
	_style.border_color = p.color
	_style.set_border_width_all(3)
	add_theme_stylebox_override("panel", _style)

	var v := VBoxContainer.new()
	add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)

	_rank = Label.new()
	_rank.add_theme_font_size_override("font_size", 28)
	_rank.add_theme_color_override("font_color", p.color)
	top.add_child(_rank)

	var nm := Label.new()
	nm.text = "  %s%s" % [p.player_name, " (AI)" if p.is_ai else ""]
	nm.add_theme_font_size_override("font_size", 20)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(nm)

	_money = Label.new()
	_money.add_theme_font_size_override("font_size", 18)
	v.add_child(_money)
	_worth = Label.new()
	_worth.add_theme_font_size_override("font_size", 14)
	_worth.modulate = Color(1, 1, 1, 0.75)
	v.add_child(_worth)

func refresh(rank: int, worth: int, is_current: bool) -> void:
	_rank.text = ["1st", "2nd", "3rd", "4th"][rank - 1]
	_money.text = "Uang  %s" % Rules.fmt(player.money)
	_worth.text = "Aset  %s" % Rules.fmt(worth)
	_style.set_border_width_all(7 if is_current else 3)
	modulate = Color(1, 1, 1, 0.45) if player.bankrupt else Color.WHITE
