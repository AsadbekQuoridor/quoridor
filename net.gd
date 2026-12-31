extends Node

# Kichik MQTT mijozi: raqib qidirish va yurishlarni uzatish
const Game := preload("res://sound_fix.gd")
const HOST := "broker.emqx.io"
const ROOT := "asadbek_quoridor/v1/"

signal status(text: String)

var tcp := StreamPeerTCP.new()
var buf := PackedByteArray()
var id := "q%d%d" % [Time.get_unix_time_from_system(), randi()]
var peer := ""
var offered := ""
var hello_sent := false
var ready_ok := false
var seek_t := 0.0
var ping_t := 0.0
var wait_t := 0.0

func _ready() -> void:
	tcp.connect_to_host(HOST, 1883)

func _str(s: String) -> PackedByteArray:
	var b := s.to_utf8_buffer()
	var out := PackedByteArray([b.size() >> 8, b.size() & 255])
	out.append_array(b)
	return out

func _packet(head: int, body: PackedByteArray) -> void:
	var out := PackedByteArray([head])
	var n := body.size()
	while true:
		var d := n % 128
		n /= 128
		out.append(d | 128 if n > 0 else d)
		if n == 0:
			break
	out.append_array(body)
	tcp.put_data(out)

func send(topic: String, data: Dictionary) -> void:
	data["id"] = id
	var body := _str(ROOT + topic)
	body.append_array(JSON.stringify(data).to_utf8_buffer())
	_packet(0x30, body)

func send_move(k: int, c: Vector2i) -> void:
	send(peer, {"t": "move", "k": k, "x": c.x, "y": c.y})

func close() -> void:
	if ready_ok and peer != "":
		send(peer, {"t": "bye"})
	tcp.disconnect_from_host()
	queue_free()

func _process(delta: float) -> void:
	tcp.poll()
	if not ready_ok:
		wait_t += delta
		if wait_t > 15.0:
			status.emit("Serverga ulanib bo'lmadi")
			set_process(false)
	if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return
	if not hello_sent:
		hello_sent = true
		var body := _str("MQTT")
		body.append_array(PackedByteArray([4, 2, 0, 60]))
		body.append_array(_str(id))
		_packet(0x10, body)
	var n := tcp.get_available_bytes()
	if n > 0:
		buf.append_array(tcp.get_data(n)[1])
		_parse()
	ping_t += delta
	if ping_t > 30.0:
		ping_t = 0.0
		_packet(0xC0, PackedByteArray())
	if ready_ok and peer == "":
		seek_t -= delta
		if seek_t <= 0.0:
			seek_t = 2.0
			offered = ""
			send("lobby", {"t": "seek", "r": Game.my_rating})

func _parse() -> void:
	while buf.size() >= 2:
		var size := 0
		var mul := 1
		var i := 1
		while true:
			if i >= buf.size():
				return
			var d := buf[i]
			i += 1
			size += (d & 127) * mul
			mul *= 128
			if d < 128:
				break
		if buf.size() < i + size:
			return
		var type := buf[0] >> 4
		var body := buf.slice(i, i + size)
		buf = buf.slice(i + size)
		if type == 2:
			var sub := PackedByteArray([0, 1])
			for topic in ["lobby", id]:
				sub.append_array(_str(ROOT + topic))
				sub.append(0)
			_packet(0x82, sub)
		elif type == 9:
			ready_ok = true
			status.emit("Raqib qidirilmoqda...")
		elif type == 3:
			var len_t := body[0] * 256 + body[1]
			var data = JSON.parse_string(body.slice(2 + len_t).get_string_from_utf8())
			if data is Dictionary and data.get("id", id) != id:
				_message(data)

func _message(d: Dictionary) -> void:
	var from := str(d.id)
	var t := str(d.get("t", ""))
	if t == "seek" and peer == "" and offered == "" and id < from:
		offered = from
		send(from, {"t": "offer", "r": Game.my_rating})
	elif t == "offer" and peer == "":
		peer = from
		send(from, {"t": "accept", "r": Game.my_rating})
		_begin(2, int(d.get("r", 1000)))
	elif t == "accept" and peer == "":
		peer = from
		_begin(1, int(d.get("r", 1000)))
	elif from == peer:
		var game := get_tree().current_scene
		if t == "move" and game.has_method("remote_act"):
			game.remote_act(int(d.k), Vector2i(int(d.x), int(d.y)))
		elif t == "bye" and game.has_method("remote_act"):
			game.label.text = "Raqib chiqib ketdi"

func _begin(number: int, rating: int) -> void:
	Game.bot = false
	Game.me = number
	Game.other_rating = rating
	get_tree().change_scene_to_file("res://game.tscn")
