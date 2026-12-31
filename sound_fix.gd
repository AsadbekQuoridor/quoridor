extends "res://main.gd"

const SNORE_AFTER := 12.0  # soniya
const ACC := "user://account.json"

static var nick := ""
static var my_rating := 1000
static var other_rating := 1000
static var bot := false
static var me := 0  # 0 = online emas, 1 yoki 2 = online o'yinchi raqami

static func load_account() -> void:
	if FileAccess.file_exists(ACC):
		var d = JSON.parse_string(FileAccess.get_file_as_string(ACC))
		if d is Dictionary:
			nick = str(d.get("nick", ""))
			my_rating = int(d.get("rating", 1000))

static func save_account() -> void:
	var f := FileAccess.open(ACC, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"nick": nick, "rating": my_rating}))

func _ready() -> void:
	if bot:
		rating = [my_rating, other_rating]
	elif me == 1:
		rating = [my_rating, other_rating]
	elif me == 2:
		rating = [other_rating, my_rating]
	super()
	if me > 0:
		for b in get_children():
			if b is Button and b.text == "Qayta boshlash":
				b.hide()
		multiplayer.peer_disconnected.connect(func(_id): label.text = "Raqib chiqib ketdi")
		multiplayer.server_disconnected.connect(func(): label.text = "Raqib chiqib ketdi")
	_button(Button.new(), Vector2(520, 20), func(): get_tree().change_scene_to_file("res://main.tscn")).text = "Menyu"

func _process(delta: float) -> void:
	if over:
		return
	idle += delta
	if idle >= SNORE_AFTER and not snored:
		snored = true
		play("snore")

func play(n: String, who := 0, loop := false) -> void:
	if me > 0 and who != 0 and who != me:
		return
	super(n, who, loop)

func dexter(who: int) -> void:
	if me > 0 and who != me:
		return
	super(who)

# G'alabada faqat takrorlanuvchi (run vine) ovoz to'xtaydi
func stop_all() -> void:
	if not over:
		super()
		return
	for c in get_children():
		if c is AudioStreamPlayer and c.finished.is_connected(c.play):
			c.queue_free()
	run_on = false

func _unhandled_input(e: InputEvent) -> void:
	if over or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if (bot and turn == 1) or (me > 0 and turn != me - 1):
		return
	var m: Vector2 = get_global_mouse_position() - O
	var k: int = mode
	var c := Vector2i(floori(m.x / CELL), floori(m.y / CELL))
	if k != 0:
		c = Vector2i(roundi(m.x / CELL) - 1, roundi(m.y / CELL) - 1)
	if act(k, c) and me > 0:
		remote_act.rpc(k, c)

@rpc("any_peer")
func remote_act(k: int, c: Vector2i) -> void:
	if turn != me - 1:
		act(k, c)

func act(k: int, c: Vector2i) -> bool:
	if over:
		return false
	var could_win := moves(turn).any(func(x): return x.y == goal[turn])
	if k == 0:
		if not c in moves(turn):
			return false
		pos[turn] = c
		if c.y == goal[turn]:
			over = true
			stop_all()
			var won := turn == maxi(me - 1, 0)
			if bot or me > 0:
				my_rating += 25 if won else -25
				save_account()
			label.text = "%d-o'yinchi yutdi!" % (turn+1)
			queue_redraw()
			return true
		_next(could_win)
	else:
		if left[turn] == 0 or not can_wall(c, k == 1):
			return false
		var victim := 1 - turn
		var before := dist(victim)
		var set_d: Dictionary = h if k == 1 else v
		set_d[c] = true
		left[turn] -= 1
		_next(could_win)
		if not could_win:
			wall_sounds(victim, before)
	return true

func _next(missed_win: bool) -> void:
	super(missed_win)
	if bot and turn == 1:
		get_tree().create_timer(1.0).timeout.connect(_bot_move)

func _bot_move() -> void:
	if over or turn != 1:
		return
	var best_move := Vector2i(-1, -1)
	var best_d := 999
	var old: Vector2i = pos[1]
	for c in moves(1):
		if c.y == goal[1]:
			act(0, c)
			return
		pos[1] = c
		var d := dist(1)
		pos[1] = old
		if d < best_d:
			best_d = d
			best_move = c
	if left[1] > 0 and dist(0) <= dist(1):
		var gain := 1
		var wall := Vector2i(-1, -1)
		var kind := 0
		var a := dist(0)
		var b := dist(1)
		for x in 8:
			for y in 8:
				for k in [1, 2]:
					var w := Vector2i(x, y)
					if can_wall(w, k == 1):
						var set_d: Dictionary = h if k == 1 else v
						set_d[w] = true
						var g := (dist(0) - a) - (dist(1) - b)
						set_d.erase(w)
						if g > gain:
							gain = g
							wall = w
							kind = k
		if kind > 0:
			act(kind, wall)
			return
	act(0, best_move)
