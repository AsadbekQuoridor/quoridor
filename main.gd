extends Node2D

@export var rating := [1000, 1000]
@export var rating_gap := 300

const CELL := 72
const O := Vector2(36, 120)
const DIRS := [Vector2i(0,-1), Vector2i(1,0), Vector2i(0,1), Vector2i(-1,0)]

var pos := [Vector2i(4,8), Vector2i(4,0)]
var goal := [0, 8]
var left := [10, 10]
var h := {}
var v := {}
var turn := 0
var mode := 0
var over := false
var idle := 0.0
var snored := false
var run_on := false
var label := Label.new()
var mode_btn := Button.new()

func _ready() -> void:
	label.position = Vector2(36, 20)
	add_child(label)
	_button(mode_btn, Vector2(36, 790), _cycle)
	_button(Button.new(), Vector2(400, 790), func(): get_tree().reload_current_scene()).text = "Qayta boshlash"
	if abs(rating[0] - rating[1]) >= rating_gap:
		var low: int = 0 if rating[0] < rating[1] else 1
		play("crystal", low + 1)
		play("my_video", 2 - low)
	_refresh()

func _button(b: Button, p: Vector2, f: Callable) -> Button:
	b.position = p
	b.size = Vector2(280, 70)
	b.pressed.connect(f)
	add_child(b)
	return b

func _cycle() -> void:
	mode = (mode + 1) % 3
	_refresh()

func _refresh() -> void:
	mode_btn.text = ["Rejim: yurish", "Rejim: ─ devor", "Rejim: │ devor"][mode]
	if not over:
		label.text = "Navbat: %d-o'yinchi\nDevorlar: 1) %d   2) %d" % [turn+1, left[0], left[1]]
	queue_redraw()

func play(n: String, who := 0, loop := false) -> void:
	for ext in ["ogg", "mp3", "wav"]:
		var path := "res://sounds/%s.%s" % [n, ext]
		if ResourceLoader.exists(path):
			var p := AudioStreamPlayer.new()
			p.stream = load(path)
			add_child(p)
			p.finished.connect(p.play if loop else p.queue_free)
			p.play()
			return
	print("Ovoz topilmadi: ", n, " (kimga: ", who, ")")

func stop_all() -> void:
	for c in get_children():
		if c is AudioStreamPlayer or c is VideoStreamPlayer:
			c.queue_free()
	run_on = false

func dexter(who: int) -> void:
	var path := "res://sounds/dexter.ogv"
	if not ResourceLoader.exists(path):
		play("dexter", who)
		return
	var vp := VideoStreamPlayer.new()
	vp.stream = load(path)
	vp.expand = true
	vp.size = Vector2(720, 900)
	vp.modulate.a = 0.4
	vp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp.finished.connect(vp.queue_free)
	add_child(vp)
	vp.play()

func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.x < 9 and c.y >= 0 and c.y < 9

func open(a: Vector2i, b: Vector2i) -> bool:
	if not inside(b):
		return false
	if a.x == b.x:
		var y := mini(a.y, b.y)
		return not (h.has(Vector2i(a.x, y)) or h.has(Vector2i(a.x-1, y)))
	var x := mini(a.x, b.x)
	return not (v.has(Vector2i(x, a.y)) or v.has(Vector2i(x, a.y-1)))

func dist(i: int) -> int:
	var seen := {pos[i]: 0}
	var q := [pos[i]]
	var k := 0
	while k < q.size():
		var c: Vector2i = q[k]
		k += 1
		if c.y == goal[i]:
			return seen[c]
		for d in DIRS:
			var n: Vector2i = c + d
			if open(c, n) and not seen.has(n):
				seen[n] = seen[c] + 1
				q.append(n)
	return -1

func moves(i: int) -> Array:
	var out := []
	var me: Vector2i = pos[i]
	var other: Vector2i = pos[1-i]
	for d in DIRS:
		var n: Vector2i = me + d
		if not open(me, n):
			continue
		if n != other:
			out.append(n)
		elif open(n, n + d):
			out.append(n + d)
		else:
			for s in [Vector2i(d.y, d.x), Vector2i(-d.y, -d.x)]:
				if open(n, n + s):
					out.append(n + s)
	return out

func can_wall(w: Vector2i, hor: bool) -> bool:
	if w.x < 0 or w.x > 7 or w.y < 0 or w.y > 7 or h.has(w) or v.has(w):
		return false
	var set_d: Dictionary = h if hor else v
	var step := Vector2i(1,0) if hor else Vector2i(0,1)
	if set_d.has(w + step) or set_d.has(w - step):
		return false
	set_d[w] = true
	var ok := dist(0) >= 0 and dist(1) >= 0
	set_d.erase(w)
	return ok

func max_extend(i: int) -> int:
	var base := dist(i)
	var best := 0
	for x in 8:
		for y in 8:
			for hor in [true, false]:
				var w := Vector2i(x, y)
				if can_wall(w, hor):
					var set_d: Dictionary = h if hor else v
					set_d[w] = true
					best = maxi(best, dist(i) - base)
					set_d.erase(w)
	return best

func wall_sounds(victim: int, before: int) -> void:
	var after := dist(victim)
	var d := after - before
	var placer := 2 - victim
	if d >= 12:
		play("chicken_scream")
	elif before <= 3 and after >= 8 and after <= 10:
		play("sad_violin")
		label.text += "\n%d-o'yinchi marradan uzoqlashdi!" % (victim+1)
	else:
		if d >= 6:
			play("flashbang", victim + 1)
		if d == 6:
			play("baby_laugh", placer)
		elif d >= 7 and d <= 10:
			play("cat_laugh", placer)
	if left[1-victim] > 0:
		var risk := max_extend(victim)
		if risk >= 8:
			play("spiderman", victim + 1)
		elif risk >= 6:
			dexter(victim + 1)

func end_sounds() -> void:
	var d := [dist(0), dist(1)]
	var frozen: bool = left[0] + left[1] == 0
	if not frozen:
		frozen = (left[1] == 0 or max_extend(0) == 0) and (left[0] == 0 or max_extend(1) == 0)
	if not frozen:
		return
	if mini(d[0], d[1]) < 7:
		if not run_on:
			run_on = true
			var t0: int = d[0]*2 - (1 if turn == 0 else 0)
			var t1: int = d[1]*2 - (1 if turn == 1 else 0)
			play("run_vine", 1 if t0 < t1 else 2, true)
	else:
		play("duck")

func _process(delta: float) -> void:
	if over:
		return
	idle += delta
	if idle >= 5.0 and not snored:
		snored = true
		play("snore")

func _unhandled_input(e: InputEvent) -> void:
	if over or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var m: Vector2 = get_global_mouse_position() - O
	var could_win := moves(turn).any(func(c): return c.y == goal[turn])
	if mode == 0:
		var c := Vector2i(floori(m.x / CELL), floori(m.y / CELL))
		if not c in moves(turn):
			return
		pos[turn] = c
		if c.y == goal[turn]:
			over = true
			stop_all()
			label.text = "%d-o'yinchi yutdi!" % (turn+1)
			queue_redraw()
			return
		_next(could_win)
	else:
		var w := Vector2i(roundi(m.x / CELL) - 1, roundi(m.y / CELL) - 1)
		if left[turn] == 0 or not can_wall(w, mode == 1):
			return
		var victim := 1 - turn
		var before := dist(victim)
		var set_d: Dictionary = h if mode == 1 else v
		set_d[w] = true
		left[turn] -= 1
		_next(could_win)
		if not could_win:
			wall_sounds(victim, before)

func _next(missed_win: bool) -> void:
	if missed_win:
		stop_all()
		play("dj_stop_huh")
	turn = 1 - turn
	idle = 0.0
	snored = false
	mode = 0
	_refresh()
	end_sounds()

func _draw() -> void:
	for x in 9:
		for y in 9:
			var col := Color("8d6e63")
			if not over and mode == 0 and Vector2i(x,y) in moves(turn):
				col = Color("a5d6a7")
			draw_rect(Rect2(O + Vector2(x,y)*CELL + Vector2(4,4), Vector2(CELL-8, CELL-8)), col)
	for w in h:
		draw_rect(Rect2(O + Vector2(w.x, w.y+1)*CELL + Vector2(4,-5), Vector2(CELL*2-8, 10)), Color.GOLD)
	for w in v:
		draw_rect(Rect2(O + Vector2(w.x+1, w.y)*CELL + Vector2(-5,4), Vector2(10, CELL*2-8)), Color.GOLD)
	for i in 2:
		draw_circle(O + (Vector2(pos[i]) + Vector2(0.5,0.5))*CELL, 24, [Color.WHITE, Color.BLACK][i])
