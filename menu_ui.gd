extends "res://menu_v.gd"

# Jonli boshlang'ich ekran: gradient fon, suzuvchi kataklar, mini o'yin, rangli tugmalar
const ORANGE := Color("ff8a3d")
const TEAL := Color("3dd6c6")
const PATH_A := [Vector2(2,4), Vector2(2,3), Vector2(1,3), Vector2(1,2), Vector2(1,1), Vector2(2,1), Vector2(2,0)]
const PATH_B := [Vector2(2,0), Vector2(3,0), Vector2(3,1), Vector2(3,2), Vector2(4,2), Vector2(4,3), Vector2(3,3), Vector2(3,4)]

var time := 0.0

func _ready() -> void:
	super()
	box.position = Vector2(60, 630)
	var colors := {"Internet": Color("f26b21"), "Bot": Color("159e91"), "Bitta": Color("6c4fd3")}
	var delay := 0.15
	for b in box.get_children():
		if not (b is Button and b.visible):
			continue
		for key in colors:
			if b.text.begins_with(key):
				var normal: StyleBoxFlat = Style.edged(colors[key], colors[key].lightened(0.35))
				b.add_theme_stylebox_override("normal", normal)
				b.add_theme_stylebox_override("hover", normal)
				b.add_theme_stylebox_override("pressed", Style.box(colors[key].darkened(0.3)))
		b.modulate.a = 0.0
		b.create_tween().tween_property(b, "modulate:a", 1.0, 0.45).set_delay(delay)
		delay += 0.15
	for c in get_children():
		if c is Label and c.text.begins_with("Versiya"):
			c.position.y = 1040
		elif c is Label and c.text == "QUORIDOR":
			c.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
			c.add_theme_constant_override("shadow_offset_y", 8)
			c.pivot_offset = c.size / 2.0
			var t: Tween = c.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			t.tween_property(c, "scale", Vector2(1.05, 1.05), 1.2)
			t.tween_property(c, "scale", Vector2.ONE, 1.2)

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	var dy: float = get_viewport().canvas_transform.origin.y
	var h: float = get_viewport_rect().size.y
	var top := Color("2a1f4e")
	var bottom := Color("0b1222")
	draw_polygon(PackedVector2Array([Vector2(0, -dy), Vector2(720, -dy), Vector2(720, h - dy), Vector2(0, h - dy)]), PackedColorArray([top, top, bottom, bottom]))
	for i in 14:
		var y: float = h - dy - fposmod(time * (18.0 + i * 3) + i * 137.0, h + 80.0)
		var x: float = fposmod(i * 211.0, 690.0) + sin(time + i) * 14.0
		var col: Color = ORANGE if i % 2 == 0 else TEAL
		col.a = 0.12
		draw_rect(Rect2(x, y, 18 + i % 4 * 8, 18 + i % 4 * 8), col)
	if not box.visible:
		draw_style_box(Style.box(Color(0.08, 0.1, 0.2, 0.85)), Rect2(panel.position - Vector2(24, 20), panel.size + Vector2(48, 40)))
		return
	var o := Vector2(210, 275)
	draw_style_box(Style.box(Color("3a2a20")), Rect2(o - Vector2(14, 14), Vector2(328, 328)))
	for cx in 5:
		for cy in 5:
			draw_rect(Rect2(o + Vector2(cx, cy) * 60 + Vector2(4, 4), Vector2(52, 52)), Color("8d6e63"))
	var walls := [Rect2(2, 176, 116, 9), Rect2(176, 62, 9, 116), Rect2(122, 236, 116, 9)]
	for i in 3:
		var alpha: float = clampf(sin(time * 0.9 - i * 1.6) * 2.0 + 0.8, 0.0, 1.0)
		var r: Rect2 = walls[i]
		draw_rect(Rect2(o + r.position, r.size), Color(1.0, 0.82, 0.2, alpha))
	_pawn(o, PATH_A, time * 1.4, ORANGE)
	_pawn(o, PATH_B, time * 1.4 + 0.5, TEAL)

func _pawn(o: Vector2, path: Array, t: float, color: Color) -> void:
	var f: float = pingpong(t, path.size() - 1.001)
	var i: int = int(f)
	var part: float = f - i
	var from: Vector2 = path[i]
	var to: Vector2 = path[i + 1]
	var p: Vector2 = o + (from.lerp(to, smoothstep(0.0, 1.0, part)) + Vector2(0.5, 0.5)) * 60
	draw_circle(p + Vector2(0, 5), 18, Color(0, 0, 0, 0.35))
	var lift := Vector2(0, -sin(part * PI) * 14.0)
	draw_circle(p + lift, 21, Color.WHITE)
	draw_circle(p + lift, 17, color)
