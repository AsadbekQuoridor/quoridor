extends "res://net_fast.gd"

# Faqat bir xil vaqt rejimidagi o'yinchilar uchrashadi
const Clock := preload("res://game_clock.gd")

var receiving := false

func _ready() -> void:
	busy = true
	await fb.db(HTTPClient.METHOD_DELETE, "games/" + fb.uid)
	var r: Array = await fb.db(HTTPClient.METHOD_GET, "games")
	if r[0] != 200:
		status.emit("Baza xatosi %d: qoidalarni tekshiring" % r[0])
		return
	var now: float = Time.get_unix_time_from_system() * 1000.0
	if r[1] is Dictionary:
		for id in r[1]:
			var g: Dictionary = r[1][id]
			if id == fb.uid or g.has("guest") or int(g.get("t", 0)) != Clock.limit or absf(now - float(g.get("ts", 0))) > 30000.0:
				continue
			var j: Array = await fb.db(HTTPClient.METHOD_PUT, "games/%s/guest" % id, {"uid": fb.uid, "r": Game.my_rating})
			if j[0] == 200:
				game_id = id
				_begin(2, int(g.get("r", 1000)))
				busy = false
				return
	game_id = fb.uid
	await fb.db(HTTPClient.METHOD_PUT, "games/" + game_id, {"r": Game.my_rating, "t": Clock.limit, "ts": {".sv": "timestamp"}})
	status.emit("Raqib kutilmoqda...")
	busy = false

# Vaqt tugashi / chiqib ketish xabari navbatdan qat'i nazar qabul qilinadi
func _apply() -> void:
	var game: Node = get_tree().current_scene
	var key: String = "m%d" % n
	if game and game.has_method("remote_act") and moves.has(key) and int(moves[key].k) == 3 and moves[key].u != fb.uid:
		n += 1
		receiving = true
		game.act(3, Vector2i(int(moves[key].x), 0))
		receiving = false
		return
	super()
