class_name Player extends Node2D

var id := 0
var player_name := ""
var is_ai := false
var index := 0
var money := 2000000
var in_jail := false
var jail_turns := 0
var bankrupt := false
var color := Color.WHITE
var laps := 0 

var lift := 0.0:
	set(v):
		lift = v
		queue_redraw()

func _draw() -> void:
	var sh := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		sh.append(Vector2(cos(a) * 12.0, sin(a) * 5.0))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.3))

	var l := -lift
	var body := PackedVector2Array([
		Vector2(-10, l), Vector2(10, l), Vector2(4, l - 20), Vector2(-4, l - 20)])
	draw_colored_polygon(body, color)
	draw_polyline(PackedVector2Array([body[0], body[1], body[2], body[3], body[0]]), Color.BLACK, 2.0)
	draw_circle(Vector2(0, l - 27), 8, color)
	draw_circle(Vector2(0, l - 27), 8, Color.BLACK, false, 2.0)
