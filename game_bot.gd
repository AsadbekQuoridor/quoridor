extends "res://game_ui.gd"

# Kuchli bot (C++) va admin yordamchisi. Online'da admin yordami faqat raqib
# o'yin boshida rozi bo'lsa ishlaydi.
static var strong := false
static var seconds := 3.0  # o'ylash vaqti (admin o'zgartiradi)

var ai: Object
var thread: Thread
var job := 0
var plies := 0
var admin := false
var boss := false      # online o'yinda admin bor
var boss_ok := false   # raqib rozi bo'ldi
var waiting := false   # rozilik kutilmoqda
var checked := false
var help: Button
var poll := 0.0

func _ready() -> void:
	super()
	admin = nick.to_lower() == "admin"
	if ((bot and strong) or admin) and ClassDB.class_exists("QBot"):
		var q: Object = ClassDB.instantiate("QBot")
		if q.call("load_weights", FileAccess.get_file_as_bytes("res://weights.bin")):
			ai = q
	if admin:
		help = _button(Button.new(), Vector2(36, 900), _help)
		help.text = "Bot yursin"
		help.size = Vector2(420, 80)
		var spin := SpinBox.new()
		spin.min_value = 1
		spin.max_value = 60
		spin.value = seconds
		spin.suffix = "soniya"
		spin.position = Vector2(480, 900)
		spin.size = Vector2(204, 80)
		spin.value_changed.connect(func(x): seconds = x)
		add_child(spin)
	_drive.call_deferred()

func _allowed() -> bool:
	return admin and ai != null and (me == 0 or boss_ok)

func _my_turn() -> bool:
	return not waiting and super()

func _process(delta: float) -> void:
	super(delta)
	if help:
		help.visible = _allowed()
		help.disabled = not _my_turn()
	if me == 0:
		return
	var net: Node = get_tree().root.get_node_or_null("Net")
	if net == null:
		return
	if not checked and str(net.get("opp")) != "Raqib":
		checked = true
		var opp_admin: bool = str(net.get("opp")).to_lower() == "admin"
		boss = admin or opp_admin
		waiting = boss
		if opp_admin:
			_ask(net)
	poll += delta
	if waiting and admin and poll > 1.0:
		poll = 0.0
		var r: Array = await net.fb.db(HTTPClient.METHOD_GET, "games/%s/ok" % net.game_id)
		if waiting and r[0] == 200 and r[1] is bool:
			waiting = false
			boss_ok = r[1]
			if boss_ok:
				_drive()
			else:
				over = true
				label.text = "Raqib BOSS o'yinini rad etdi"

func _ask(net: Node) -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(60, 250)
	panel.custom_minimum_size = Vector2(600, 0)
	var list := VBoxContainer.new()
	panel.add_child(list)
	var info := Label.new()
	info.text = "BOSS o'yini: Admin\nUnga bot yordam berishi mumkin.\nYutsangiz +100 reyting,\nyutqazsangiz reyting kamaymaydi."
	list.add_child(info)
	for yes in [true, false]:
		var b := Button.new()
		b.text = "Qabul qilaman" if yes else "Rad etaman"
		b.pressed.connect(func():
			panel.queue_free()
			await net.fb.db(HTTPClient.METHOD_PUT, "games/%s/ok" % net.game_id, yes)
			if yes:
				waiting = false
				boss_ok = true
			else:
				get_tree().change_scene_to_file("res://main.tscn"))
		list.add_child(b)
	add_child(panel)

func act(k: int, c: Vector2i) -> bool:
	var before: int = my_rating
	var ok: bool = super(k, c)
	if ok:
		plies += 1
		if over and boss:
			var won: bool = turn == me - 1
			my_rating = before + (100 if won and not admin else 0)
			save_account()
		_drive.call_deferred()
	return ok

func _bot_move() -> void:
	if ai == null or not strong:
		super()

# Kimning navbatiga qarab: o'ylab yurish yoki fonda o'ylab turish
func _drive() -> void:
	_halt()
	if over or ai == null:
		return
	if bot and strong and turn == 1:
		_run(int(seconds * 1000) if admin else 3000)
	elif (bot and strong) or _allowed():
		_run(0)

func _help() -> void:
	if _allowed() and _my_turn():
		_halt()
		_run(int(seconds * 1000))

func _run(ms: int) -> void:
	var hb := PackedByteArray()
	var vb := PackedByteArray()
	hb.resize(64)
	vb.resize(64)
	hb.fill(0)
	vb.fill(0)
	for w in h:
		hb[w.y * 8 + w.x] = 1
	for w in v:
		vb[w.y * 8 + w.x] = 1
	var a: Vector2i = pos[0]
	var b: Vector2i = pos[1]
	var state := PackedInt32Array([a.y * 9 + a.x, b.y * 9 + b.x, left[0], left[1], turn, plies])
	ai.call("arm")
	thread = Thread.new()
	thread.start(_work.bind(job, state, hb, vb, ms))

func _work(id: int, state: PackedInt32Array, hb: PackedByteArray, vb: PackedByteArray, ms: int) -> void:
	var move: int = ai.call("think", state, hb, vb, ms)
	if ms > 0:
		_done.call_deferred(id, move)

func _halt() -> void:
	job += 1
	if thread != null:
		ai.call("stop")
		thread.wait_to_finish()
		thread = null

func _done(id: int, move: int) -> void:
	if id != job or move < 0 or over:
		return
	if move < 81:
		act(0, Vector2i(move % 9, move / 9))
	else:
		var i: int = (move - 81) % 64
		act(1 if move < 145 else 2, Vector2i(i % 8, i / 8))

func _exit_tree() -> void:
	_halt()
