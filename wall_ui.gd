extends "res://sound_fix.gd"

# Ikki katak orasiga bir bosish = devor, katak o'rtasiga bosish = yurish
const GAP := 18.0

func _ready() -> void:
	super()
	mode_btn.hide()
	for b in get_children():
		if b is Button and b.text == "Qayta boshlash":
			b.position = Vector2(340, 20)
			b.size = Vector2(170, 60)

func act(k: int, c: Vector2i) -> bool:
	var mine := me > 0 and turn == me - 1
	var ok := super(k, c)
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
	var lx := roundi(m.x / CELL)  # eng yaqin vertikal chiziq
	var ly := roundi(m.y / CELL)  # eng yaqin gorizontal chiziq
	var dx := absf(m.x - lx * CELL) if lx > 0 and lx < 9 else 999.0
	var dy := absf(m.y - ly * CELL) if ly > 0 and ly < 9 else 999.0
	var k := 0
	var c := Vector2i(floori(m.x / CELL), floori(m.y / CELL))
	if minf(dx, dy) <= GAP:
		k = 1 if dy < dx else 2
		c = Vector2i(clampi(lx - 1, 0, 7), clampi(ly - 1, 0, 7))
	if act(k, c) and me > 0:
		remote_act.rpc(k, c)
