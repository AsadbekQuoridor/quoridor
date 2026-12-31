extends "res://sound_fix.gd"

# Katak orasiga bosish = faqat ko'rsatish. Devor ✓ bosilgandagina qo'yiladi.
const GAP := 16.0
const COLORS := [Color("ff8a3d"), Color("3dd6c6")]

var aim := Vector2i(-1, -1)  # tanlangan devor, x = -1 bo'lsa yo'q
var aim_kind := 1
var dragging := false
var bar: Array[Button] = []

func _ready() -> void:
	super()
	mode_btn.hide()
	for b in get_children():
		if b is Button and b.text == "Qayta boshlash":
			b.position = Vector2(300, 20)
			b.size = Vector2(210, 60)
	var names := ["✓ Qo'yish", "↻ Burish", "✕ Bekor"]
	var calls: Array[Callable] = [_confirm, _rotate, _cancel]
	for i in 3:
		var btn: Button = _button(Button.new(), Vector2(36 + i * 222, 790), calls[i])
		btn.text = names[i]
		btn.size = Vector2(204, 90)
		bar.append(btn)
	_cancel()

func _my_turn() -> bool:
	return not (over or (bot and turn == 1) or (me > 0 and turn != me - 1))

func _update_aim() -> void:
	for b in bar:
		b.visible = aim.x >= 0
	if aim.x >= 0:
		bar[0].disabled = left[turn] == 0 or not can_wall(aim, aim_kind == 1)
	queue_redraw()

func _cancel() -> void:
	aim = Vector2i(-1, -1)
	dragging = false
	_update_aim()

func _rotate() -> void:
	aim_kind = 3 - aim_kind
	_update_aim()

func _confirm() -> void:
	if aim.x < 0 or not _my_turn():
		return
	var c: Vector2i = aim
	_cancel()
	act(aim_kind, c)

func _unhandled_input(e: InputEvent) -> void:
	var click := false
	if e is InputEventMouseButton:
		if e.button_index != MOUSE_BUTTON_LEFT:
			return
		if not e.pressed:
			dragging = false
			return
		click = true
	elif not (e is InputEventMouseMotion and dragging):
		return
	if not _my_turn():
		return
	var m: Vector2 = get_global_mouse_position() - O
	if m.x < 0 or m.y < 0 or m.x >= CELL * 9 or m.y >= CELL * 9:
		return
	var lx: int = clampi(roundi(m.x / CELL), 1, 8)  # eng yaqin chiziqlar
	var ly: int = clampi(roundi(m.y / CELL), 1, 8)
	if not click:
		aim = Vector2i(lx - 1, ly - 1)
		_update_aim()
		return
	var dx: float = absf(m.x - lx * CELL)
	var dy: float = absf(m.y - ly * CELL)
	if minf(dx, dy) <= GAP:
		aim_kind = 1 if dy < dx else 2
		aim = Vector2i(lx - 1, ly - 1)
		dragging = true
		_update_aim()
	elif aim.x >= 0:
		_cancel()  # devor tanlangan paytda tasodifan yurib ketmaslik uchun
	else:
		act(0, Vector2i(floori(m.x / CELL), floori(m.y / CELL)))

func player_name(i: int) -> String:
	var net: Node = get_tree().root.get_node_or_null("Net")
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
	if aim.x < 0:
		return
	var ok: bool = left[turn] > 0 and can_wall(aim, aim_kind == 1)
	var col: Color = Color(0.2, 1.0, 0.3, 0.75) if ok else Color(1.0, 0.2, 0.2, 0.75)
	if aim_kind == 1:
		draw_rect(Rect2(O + Vector2(aim.x, aim.y+1)*CELL + Vector2(4,-8), Vector2(CELL*2-8, 16)), col)
	else:
		draw_rect(Rect2(O + Vector2(aim.x+1, aim.y)*CELL + Vector2(-8,4), Vector2(16, CELL*2-8)), col)

func act(k: int, c: Vector2i) -> bool:
	var mine: bool = me > 0 and turn == me - 1
	var ok: bool = super(k, c)
	if ok and over:
		label.text = "%s yutdi!" % player_name(turn)
	var net: Node = get_tree().root.get_node_or_null("Net")
	if ok and mine and net:
		net.send_move(k, c)
	return ok
