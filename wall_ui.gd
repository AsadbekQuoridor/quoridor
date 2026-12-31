extends "res://sound_fix.gd"

# Ikki katak orasiga bir bosish = devor, katak o'rtasiga bosish = yurish
const GAP := 18.0
const COLORS := [Color("ff8a3d"), Color("3dd6c6")]

func _ready() -> void:
	super()
	mode_btn.hide()
	for b in get_children():
		if b is Button and b.text == "Qayta boshlash":
			b.position = Vector2(300, 20)
			b.size = Vector2(210, 60)

func player_name(i: int) -> String:
	var net := get_tree().root.get_node_or_null("Net")
	if me > 0 and net:
		return nick if i == me - 1 else str(net.get("opp"))
	if bot:
		return "Bot" if i == 1 else "Siz"
	return "%d-o'yinchi" % (i + 1)

func _refresh() -> void:
	super()
	if not over:
		label.text = "Navbat: %s\n● %s: %d devor\n● %s: %d devor" % [player_name(turn), player_name(0), left[0], player_name(1), left[1]]
		label.add_theme_color_override("font_color", COLORS[turn])
		label.add_theme_font_size_override("font_size", 22)

func _draw() -> void:
	draw_style_box(preload("res://style.gd").box(Color("3a2a20")), Rect2(O - Vector2(14, 14), Vector2.ONE * (CELL * 9 + 28)))
	super()
	for i in 2:
		var p: Vector2 = O + (Vector2(pos[i]) + Vector2(0.5, 0.5)) * CELL
		draw_circle(p, 27, Color.WHITE)
		draw_circle(p, 22, COLORS[i])

func act(k: int, c: Vector2i) -> bool:
	var mine := me > 0 and turn == me - 1
	var ok := super(k, c)
	if ok and over:
		label.text = "%s yutdi!" % player_name(turn)
	var net := get_tree().root.get_node_or_null("Net")
	if ok and mine and net:
		net.send_move(k, c)
	return ok

func _unhandled_input(e: InputEvent) -> void:
	if over or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if (bot and turn == 1) or (me > 0 and turn != me - 1):
		return
	var m: Vector2 = get_global_mouse_position() - O
	if m.x < 0 or m.y < 0 or m.x >= CELL * 9 or m.y >= CELL * 9:
		return
	var lx := roundi(m.x / CELL)
	var ly := roundi(m.y / CELL)
	var dx := absf(m.x - lx * CELL) if lx > 0 and lx < 9 else 999.0
	var dy := absf(m.y - ly * CELL) if ly > 0 and ly < 9 else 999.0
	var k := 0
	var c := Vector2i(floori(m.x / CELL), floori(m.y / CELL))
	if minf(dx, dy) <= GAP:
		k = 1 if dy < dx else 2
		c = Vector2i(clampi(lx - 1, 0, 7), clampi(ly - 1, 0, 7))
	act(k, c)
