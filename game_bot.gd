extends "res://game_ui.gd"

# Kuchli bot: quoridor.html dagi tarmoq (C++), alohida oqimda o'ylaydi
const THINK_MS := 3000

static var strong := false

var ai: Object
var thread: Thread
var plies := 0

func _ready() -> void:
	super()
	if bot and strong and ClassDB.class_exists("QBot"):
		var q: Object = ClassDB.instantiate("QBot")
		if q.call("load_weights", FileAccess.get_file_as_bytes("res://weights.bin")):
			ai = q
	if bot and strong and ai == null:
		label.text += "\nKuchli bot yuklanmadi: yangi APK o'rnating"

func act(k: int, c: Vector2i) -> bool:
	var ok: bool = super(k, c)
	if ok:
		plies += 1
	return ok

func _bot_move() -> void:
	if ai == null:
		super()
		return
	if over or turn != 1 or thread != null:
		return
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
	thread = Thread.new()
	thread.start(_think.bind(state, hb, vb))

func _think(state: PackedInt32Array, hb: PackedByteArray, vb: PackedByteArray) -> void:
	var move: int = ai.call("think", state, hb, vb, THINK_MS)
	_apply.call_deferred(move)

func _apply(move: int) -> void:
	if thread == null:
		return
	thread.wait_to_finish()
	thread = null
	if move < 0 or over:
		return
	if move < 81:
		act(0, Vector2i(move % 9, move / 9))
	else:
		var i: int = (move - 81) % 64
		act(1 if move < 145 else 2, Vector2i(i % 8, i / 8))

func _exit_tree() -> void:
	if thread != null:
		thread.wait_to_finish()
		thread = null
