class_name DiceView extends Node2D

const SIZE := 64.0
const PIPS := {
	1: [Vector2(0, 0)],
	2: [Vector2(-1, -1), Vector2(1, 1)],
	3: [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
	4: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
	5: [Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)],
	6: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)],
}

var values := [1, 1]
var jitter := [Vector2.ZERO, Vector2.ZERO]

func _ready() -> void:
	hide()

func play(d: Vector2i) -> void:
	show()
	for i in 12:
		values = [randi_range(1, 6), randi_range(1, 6)]
		jitter = [Vector2(randf_range(-8, 8), randf_range(-8, 8)),
				Vector2(randf_range(-8, 8), randf_range(-8, 8))]
		queue_redraw()
		await get_tree().create_timer(0.06).timeout
	values = [d.x, d.y]
	jitter = [Vector2.ZERO, Vector2.ZERO]
	queue_redraw()

func _draw() -> void:
	for i in 2:
		var c: Vector2 = Vector2((i - 0.5) * 84.0, 0.0) + jitter[i]
		var r := Rect2(c - Vector2(SIZE, SIZE) / 2.0, Vector2(SIZE, SIZE))
		draw_rect(r.grow(3), Color(0.12, 0.12, 0.18))
		draw_rect(r, Color.WHITE)
		var pip_color := Color("d32f2f") if values[i] == 1 else Color(0.1, 0.1, 0.1)
		for p in PIPS[values[i]]:
			draw_circle(c + p * SIZE * 0.25, 6.0, pip_color)
