extends "res://game_clock.gd"

# Neon kosmik taxta. Katak o'lchami va joylashuvi o'zgarmagan, faqat ko'rinish yangi.
var t := 0.0
var shown := [Vector2(-1, -1), Vector2(-1, -1)]  # toshning silliq harakati uchun
var tile := StyleBoxFlat.new()
var plate := StyleBoxFlat.new()

func _ready() -> void:
	tile.set_corner_radius_all(18)
	tile.set_border_width_all(2)
	plate.set_corner_radius_all(34)
	plate.set_border_width_all(3)
	plate.bg_color = Color("080b1c")
	plate.shadow_size = 26
	super()

func _process(delta: float) -> void:
	super(delta)
	t += delta
	for i in 2:
		var target := Vector2(pos[i])
		shown[i] = target if shown[i].x < 0 else shown[i].lerp(target, minf(1.0, delta * 12.0))
	queue_redraw()

func _draw() -> void:
	var glow: Color = COLORS[turn]
	plate.border_color = glow
	plate.shadow_color = Color(glow.r, glow.g, glow.b, 0.25 + 0.1 * sin(t * 2.5))
	draw_style_box(plate, Rect2(O - Vector2(14, 14), Vector2.ONE * (CELL * 9 + 28)))
	for i in 60:  # yulduzlar
		var star := O + Vector2(fposmod(i * 97.0, CELL * 9.0), fposmod(i * 53.0 + t * (4 + i % 5), CELL * 9.0))
		draw_circle(star, 1.0 + i % 3 * 0.6, Color(1, 1, 1, 0.25 + 0.2 * sin(t * 3.0 + i)))
	var targets: Array = moves(turn) if not over else []
	for x in 9:
		for y in 9:
			var wave: float = 0.5 + 0.5 * sin(t * 1.6 - (x + y) * 0.55)
			var base := Color(0.13, 0.17, 0.36, 0.72).lerp(Color(0.24, 0.16, 0.45, 0.72), wave)
			if y == 0 or y == 8:  # marra qatorlari raqib rangida
				base = base.lerp(COLORS[0 if y == 0 else 1], 0.22)
			tile.bg_color = base
			tile.border_color = Color(0.45, 0.55, 1.0, 0.18 + 0.2 * wave)
			draw_style_box(tile, Rect2(O + Vector2(x, y) * CELL + Vector2(5, 5), Vector2.ONE * (CELL - 10)))
	for c in targets:
		var m: Vector2 = O + (Vector2(c) + Vector2(0.5, 0.5)) * CELL
		var r: float = 13.0 + 4.0 * sin(t * 5.0)
		draw_circle(m, r * 0.45, glow)
		draw_arc(m, r + 6, t * 2.0, t * 2.0 + 4.5, 24, glow, 3.0, true)
	for w in h:
		_beam(w, true, Color("ffcf3f"), 1.0)
	for w in v:
		_beam(w, false, Color("ffcf3f"), 1.0)
	if aim.x >= 0:
		var ok: bool = left[turn] > 0 and can_wall(aim, aim_kind == 1)
		_beam(aim, aim_kind == 1, Color("4dff88") if ok else Color("ff4060"), 0.65 + 0.35 * sin(t * 8.0))
	for i in 2:
		_planet(i)

func _beam(w: Vector2i, horizontal: bool, color: Color, alpha: float) -> void:
	var a: Vector2 = O + (Vector2(w.x, w.y + 1) if horizontal else Vector2(w.x + 1, w.y)) * CELL
	var dir: Vector2 = Vector2.RIGHT if horizontal else Vector2.DOWN
	a += dir * 8.0
	var b: Vector2 = a + dir * (CELL * 2.0 - 16.0)
	for layer in [[26.0, 0.12], [17.0, 0.28], [10.0, 1.0]]:
		draw_line(a, b, Color(color.r, color.g, color.b, layer[1] * alpha), layer[0])
	draw_line(a, b, Color(1, 1, 1, 0.85 * alpha), 3.0)
	draw_circle(a, 8, Color(color.r, color.g, color.b, alpha))
	draw_circle(b, 8, Color(color.r, color.g, color.b, alpha))
	var spark: Vector2 = a.lerp(b, fposmod(t * 0.7 + w.x * 0.31 + w.y * 0.17, 1.0))
	draw_circle(spark, 6, Color(1, 1, 1, alpha))

func _planet(i: int) -> void:
	var p: Vector2 = O + (shown[i] + Vector2(0.5, 0.5)) * CELL
	var col: Color = COLORS[i]
	var active: bool = turn == i and not over
	draw_circle(p, 31 + (4.0 * sin(t * 4.0) if active else 0.0), Color(col.r, col.g, col.b, 0.22))
	draw_circle(p, 23, col.darkened(0.35))
	draw_circle(p + Vector2(-3, -3), 19, col)
	draw_circle(p + Vector2(-8, -9), 6, Color(1, 1, 1, 0.75))
	if active:
		for k in 3:
			var angle: float = t * 3.0 + k * TAU / 3.0
			draw_circle(p + Vector2(cos(angle) * 33.0, sin(angle) * 14.0), 4, Color.WHITE)
