class_name BoardArt extends Node2D

const IMG_BOARD := "res://assets/board.png"
const IMG_BG := "res://assets/background.png"
const SLAB := 26.0
const TILE_W := 128.0
const TILE_H := 64.0

var _has_bg := false
var _has_board := false

static func has_board_image() -> bool:
	return ResourceLoader.exists(IMG_BOARD)

func _ready() -> void:
	z_index = -10
	if ResourceLoader.exists(IMG_BG):
		_has_bg = true
		var bg := Sprite2D.new()
		bg.texture = load(IMG_BG)
		bg.position = Vector2(0, 256)
		add_child(bg)
	if has_board_image():
		_has_board = true
		var sp := Sprite2D.new()
		sp.texture = load(IMG_BOARD)
		sp.centered = false
		sp.position = Vector2(-576, -32)
		add_child(sp)

func _diamond(cx: float, cy: float, hw: float, hh: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(cx, cy - hh), Vector2(cx + hw, cy),
		Vector2(cx, cy + hh), Vector2(cx - hw, cy)])

func _draw() -> void:
	if not _has_bg:
		_draw_lawn()
		_draw_trees()
	if not _has_board:
		_draw_slab()
		_draw_pool()
		_draw_logo()

func _draw_lawn() -> void:
	var a := Color("5a9a45")
	var b := Color("4f8c3c")
	draw_rect(Rect2(-1100, -400, 2200, 1400), a)
	for gx in range(-14, 24):
		for gy in range(-14, 24):
			var c := Vector2(gx - gy, gx + gy) * Vector2(TILE_W, TILE_H) * 0.5
			if absf(c.x) > 960.0 or c.y < -330.0 or c.y > 900.0:
				continue
			draw_colored_polygon(_diamond(c.x, c.y, 64, 32), a if (gx + gy) % 2 == 0 else b)

func _tree(p: Vector2, s := 1.0) -> void:
	draw_rect(Rect2(p + Vector2(-4, -14) * s, Vector2(8, 16) * s), Color("6d4c2e"))
	draw_circle(p + Vector2(0, -34) * s, 20 * s, Color("2e7d32"))
	draw_circle(p + Vector2(-8, -28) * s, 14 * s, Color("388e3c"))
	draw_circle(p + Vector2(9, -30) * s, 13 * s, Color("43a047"))

func _draw_trees() -> void:
	for p in [Vector2(-580, 70), Vector2(-520, 20), Vector2(580, 70), Vector2(520, 20),
			Vector2(-560, 490), Vector2(-610, 430), Vector2(560, 490), Vector2(610, 440),
			Vector2(-260, -30), Vector2(260, -30)]:
		_tree(p, 1.0 + 0.15 * sin(p.x))

func _draw_slab() -> void:
	# bayangan di tanah
	draw_colored_polygon(_diamond(0, 256 + SLAB + 10, 600, 305), Color(0, 0, 0, 0.25))
	# sisi tebal papan
	draw_colored_polygon(PackedVector2Array([
		Vector2(-576, 256), Vector2(0, 544), Vector2(0, 544 + SLAB), Vector2(-576, 256 + SLAB)]),
		Color("8d6e4a"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, 544), Vector2(576, 256), Vector2(576, 256 + SLAB), Vector2(0, 544 + SLAB)]),
		Color("6d5236"))
	# permukaan cincin petak
	draw_colored_polygon(_diamond(0, 256, 576, 288), Color("efe5c6"))

func _draw_pool() -> void:
	draw_colored_polygon(_diamond(0, 256, 448, 224), Color("cfc3a0"))   # tepi batu
	draw_colored_polygon(_diamond(0, 256, 430, 215), Color("2b86a8"))   # air
	draw_colored_polygon(_diamond(0, 256, 330, 165), Color(0.2, 0.6, 0.75, 0.5))
	for k in 4:
		var s := 0.35 + k * 0.17
		var pts := _diamond(0, 256, 430 * s, 215 * s)
		pts.append(pts[0])
		draw_polyline(pts, Color(1, 1, 1, 0.10), 2.0)

func _draw_logo() -> void:
	var font := ThemeDB.fallback_font
	var gold := Color("ffd54f")
	draw_string_outline(font, Vector2(-300, 372), "MONOPOLI", HORIZONTAL_ALIGNMENT_CENTER, 600, 40, 10, Color.BLACK)
	draw_string(font, Vector2(-300, 372), "MONOPOLI", HORIZONTAL_ALIGNMENT_CENTER, 600, 40, gold)
	draw_string_outline(font, Vector2(-300, 404), "NUSANTARA", HORIZONTAL_ALIGNMENT_CENTER, 600, 26, 8, Color.BLACK)
	draw_string(font, Vector2(-300, 404), "NUSANTARA", HORIZONTAL_ALIGNMENT_CENTER, 600, 26, Color.WHITE)
