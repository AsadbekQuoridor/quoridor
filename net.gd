extends Node

# Raqib qidirish va yurishlarni Firebase orqali uzatish
const Game := preload("res://sound_fix.gd")

signal status(text: String)

var fb: Node
var game_id := ""
var number := 0  # 0 = hali raqib yo'q
var n := 0
var wait := 0.0
var busy := false
var saved := false

func _ready() -> void:
	busy = true
	await fb.db(HTTPClient.METHOD_DELETE, "games/" + fb.uid)
	var r: Array = await fb.db(HTTPClient.METHOD_GET, "games")
	if r[0] != 200:
		status.emit("Baza xatosi %d: qoidalarni tekshiring" % r[0])
		return
	var now := Time.get_unix_time_from_system() * 1000.0
	if r[1] is Dictionary:
		for id in r[1]:
			var g: Dictionary = r[1][id]
			if id == fb.uid or g.has("guest") or absf(now - float(g.get("ts", 0))) > 30000.0:
				continue
			var j: Array = await fb.db(HTTPClient.METHOD_PUT, "games/%s/guest" % id, {"uid": fb.uid, "r": Game.my_rating})
			if j[0] == 200:
				game_id = id
				_begin(2, int(g.get("r", 1000)))
				busy = false
				return
	game_id = fb.uid
	await fb.db(HTTPClient.METHOD_PUT, "games/" + game_id, {"r": Game.my_rating, "ts": {".sv": "timestamp"}})
	status.emit("Raqib kutilmoqda...")
	busy = false

func _process(delta: float) -> void:
	wait += delta
	if busy or game_id == "" or wait < 1.0:
		return
	wait = 0.0
	busy = true
	await _tick()
	busy = false

func _tick() -> void:
	if number == 0:
		await fb.db(HTTPClient.METHOD_PATCH, "games/" + game_id, {"ts": {".sv": "timestamp"}})
		var r: Array = await fb.db(HTTPClient.METHOD_GET, "games/%s/guest" % game_id)
		if r[0] == 200 and r[1] is Dictionary:
			_begin(1, int(r[1].get("r", 1000)))
		return
	var game := get_tree().current_scene
	if game == null or not game.has_method("remote_act"):
		return
	if game.over:
		if not saved:
			saved = true
			await fb.db(HTTPClient.METHOD_PATCH, "users/" + fb.uid, {"rating": Game.my_rating})
	elif game.turn != number - 1:
		var r: Array = await fb.db(HTTPClient.METHOD_GET, "games/%s/moves/m%d" % [game_id, n])
		if r[0] == 200 and r[1] is Dictionary and r[1].u != fb.uid:
			n += 1
			game.remote_act(int(r[1].k), Vector2i(int(r[1].x), int(r[1].y)))

func _begin(num: int, rating: int) -> void:
	number = num
	Game.bot = false
	Game.me = num
	Game.other_rating = rating
	get_tree().change_scene_to_file("res://game.tscn")

func send_move(k: int, c: Vector2i) -> void:
	var path := "games/%s/moves/m%d" % [game_id, n]
	n += 1
	for attempt in 3:
		var r: Array = await fb.db(HTTPClient.METHOD_PUT, path, {"k": k, "x": c.x, "y": c.y, "u": fb.uid})
		if r[0] == 200:
			return
		await get_tree().create_timer(1.0).timeout

func close() -> void:
	set_process(false)
	if game_id == fb.uid:
		await fb.db(HTTPClient.METHOD_DELETE, "games/" + game_id)
	queue_free()
