extends "res://sound_fix.gd"

const LIFT := Vector2(0, 80)  # devor barmoq ostida qolmasligi uchun yuqorida ko'rinadi

var picks: Array[Button] = []
var aiming := false
var aim := Vector2i(-1, -1)

func _ready() -> void:
	super()
	mode_btn.hide()
	for b in get_children():
		if b is Button and b.text == "Qayta boshlash":
			b.position = Vector2(340, 20)
			b.size = Vector2(170, 60)
	var names := ["Yurish", "─ Devor", "│ Devor"]
	for i in 3:
		var b := _button(Button.new(), Vector2(36 + i * 222, 790), _pick.bind(i))
		b.text = names[i]
		b.size = Vector2(204, 90)
		picks.append(b)
	_refresh()

func _pick(i: int) -> void:
	mode = i
	aiming = false
	_refresh()

func _refresh() -> void:
	super()
	for i in picks.size():
		picks[i].disabled = i == mode

func _unhandled_input(e: InputEvent) -> void:
	if mode == 0:
		super(e)
		return
	if over or (bot and turn == 1) or (me > 0 and turn != me - 1):
		aiming = false
		return
	var click := e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT
	if not (click or (e is InputEventMouseMotion and aiming)):
		return
	var m: Vector2 = get_global_mouse_position() - O - LIFT
	aim = Vector2i(roundi(m.x / CELL) - 1, roundi(m.y / CELL) - 1)
	if click and e.pressed:
		aiming = true
	elif click and aiming:
		aiming = false
		var k: int = mode
		if act(k, aim) and me > 0:
			remote_act.rpc(k, aim)
	queue_redraw()

func _draw() -> void:
	super()
	if not aiming or mode == 0 or aim.x < 0 or aim.x > 7 or aim.y < 0 or aim.y > 7:
		return
	var ok: bool = left[turn] > 0 and can_wall(aim, mode == 1)
	var col := Color(0.2, 1.0, 0.3, 0.7) if ok else Color(1.0, 0.2, 0.2, 0.7)
	if mode == 1:
		draw_rect(Rect2(O + Vector2(aim.x, aim.y+1)*CELL + Vector2(4,-8), Vector2(CELL*2-8, 16)), col)
	else:
		draw_rect(Rect2(O + Vector2(aim.x+1, aim.y)*CELL + Vector2(-8,4), Vector2(16, CELL*2-8)), col)
