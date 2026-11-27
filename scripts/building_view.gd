class_name BuildingView extends Node2D

var color := Color.WHITE
var level := 0
var special := false
var festival := false
var active := false

func set_state(c: Color, lv: int, sp: bool, fest: bool) -> void:
	var changed := (not active) or lv != level or sp != special or c != color
	color = c
	level = lv
	special = sp
	festival = fest
	active = true
	queue_redraw()
	if changed:
		scale = Vector2(0.4, 0.4)
		var t := create_tween()
		t.tween_property(self, "scale", Vector2.ONE, 0.35) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func clear() -> void:
	active = false
	scale = Vector2.ONE
	queue_redraw()

# kotak isometrik: w = setengah lebar, d = setengah kedalaman,
# y0 = ketinggian alas (negatif = naik), h = tinggi
func _box(w: float, d: float, y0: float, h: float, c: Color) -> void:
	var b := y0
	var t := y0 - h
	draw_colored_polygon(PackedVector2Array([
		Vector2(-w, b), Vector2(0, b + d), Vector2(0, t + d), Vector2(-w, t)]), c.darkened(0.35))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, b + d), Vector2(w, b), Vector2(w, t), Vector2(0, t + d)]), c.darkened(0.15))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, t - d), Vector2(w, t), Vector2(0, t + d), Vector2(-w, t)]), c.lightened(0.1))

func _draw() -> void:
	if not active:
		return
	var gold := Color("f1c40f")
	var top := 6.0
	if special:
		_box(20, 10, 0, 6, color)
		_box(9, 4.5, -6, 30, gold)
		top = 36.0
	elif level == 0:
		_box(18, 9, 0, 6, color)
	elif level <= 3:
		top = 14.0 * level
		_box(20, 10, 0, top, color)
	else:
		_box(22, 11, 0, 30, color)
		_box(13, 6.5, -30, 34, color.lightened(0.25))
		_box(4, 2, -64, 10, gold)
		top = 74.0
	if festival:
		var c := Vector2(0, -top - 22)
		draw_circle(c, 9, Color("ffeb3b"))
		draw_arc(c, 9, 0, TAU, 24, Color("ff9800"), 2.0)
