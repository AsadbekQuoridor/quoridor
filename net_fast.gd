extends "res://net_n.gd"

# Raqib yurishlari Firebase jonli oqimi (SSE) orqali darhol keladi.
# Oqim ulanmasa, eski usul (har soniyada so'rash) ishlayveradi.
const Fb := preload("res://fb.gd")

var client := HTTPClient.new()
var stream_ok := false
var asked := false
var opened := false
var text := ""
var moves := {}
var retry := 0.0

func _host() -> String:
	return Fb.DB.get_slice("/", 2)

func _restart() -> void:
	client.close()
	opened = false
	asked = false
	stream_ok = false
	text = ""
	retry = 2.0

func _process(delta: float) -> void:
	super(delta)
	if number == 0:
		return
	retry -= delta
	if not opened:
		if retry > 0.0:
			return
		var ip: String = IP.resolve_hostname(_host(), IP.TYPE_IPV4)
		if ip == "" or client.connect_to_host(ip, 443, TLSOptions.client(null, _host())) != OK:
			_restart()
			return
		opened = true
	_read()
	_apply()

func _read() -> void:
	client.poll()
	var s: int = client.get_status()
	if s == HTTPClient.STATUS_CONNECTED and not asked:
		asked = true
		var path: String = "/games/%s/moves.json?auth=%s" % [game_id, fb.token]
		client.request(HTTPClient.METHOD_GET, path, ["Host: " + _host(), "Accept: text/event-stream"])
	elif s == HTTPClient.STATUS_BODY:
		if client.get_response_code() != 200:
			_restart()
			return
		stream_ok = true
		text += client.read_response_body_chunk().get_string_from_utf8()
		while text.contains("\n\n"):
			var end: int = text.find("\n\n")
			_event(text.substr(0, end))
			text = text.substr(end + 2)
	elif not (s in [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING, HTTPClient.STATUS_CONNECTED]):
		_restart()

func _event(block: String) -> void:
	if block.begins_with("event: auth_revoked") or block.begins_with("event: cancel"):
		_restart()
		return
	var at: int = block.find("data: ")
	if at < 0:
		return
	var d = JSON.parse_string(block.substr(at + 6))
	if not (d is Dictionary and d.get("data") is Dictionary):
		return
	if d.path == "/":
		for key in d.data:
			moves[key] = d.data[key]
	else:
		moves[str(d.path).trim_prefix("/")] = d.data

func _apply() -> void:
	var game: Node = get_tree().current_scene
	var key: String = "m%d" % n
	if game == null or not game.has_method("remote_act") or not moves.has(key):
		return
	var m: Dictionary = moves[key]
	if m.get("u") != fb.uid and game.turn != number - 1:
		n += 1
		game.remote_act(int(m.k), Vector2i(int(m.x), int(m.y)))

func _tick() -> void:
	var game: Node = get_tree().current_scene
	if stream_ok and number > 0 and game and game.has_method("remote_act") and not game.over:
		return
	await super()
