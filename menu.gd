extends Control

const Game := preload("res://sound_fix.gd")
const PORT := 24567

var box := VBoxContainer.new()
var nick := LineEdit.new()
var ip := LineEdit.new()
var info := Label.new()

func _ready() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	Game.load_account()
	box.position = Vector2(60, 80)
	box.custom_minimum_size = Vector2(600, 0)
	box.add_theme_constant_override("separation", 20)
	add_child(box)
	nick.placeholder_text = "Ismingiz"
	nick.text = Game.nick
	ip.placeholder_text = "Do'stingiz IP manzili"
	for n in [nick, info]:
		box.add_child(n)
	info.text = "Reyting: %d" % Game.my_rating
	_button("Hisobni saqlash", _save)
	_button("Bot bilan o'ynash", _start.bind(true))
	_button("Bitta telefonda 2 kishi", _start.bind(false))
	_button("Online: xona ochish (bir Wi-Fi)", _host)
	box.add_child(ip)
	_button("Online: xonaga ulanish", _join)
	multiplayer.connected_to_server.connect(func(): hello.rpc_id(1, Game.my_rating))
	multiplayer.connection_failed.connect(func(): info.text = "Ulanib bo'lmadi")

func _button(t: String, f: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(600, 75)
	b.pressed.connect(f)
	box.add_child(b)

func _save() -> void:
	Game.nick = nick.text
	Game.save_account()
	info.text = "Saqlandi. Reyting: %d" % Game.my_rating

func _start(with_bot: bool) -> void:
	Game.bot = with_bot
	Game.me = 0
	Game.other_rating = 1000
	get_tree().change_scene_to_file("res://game.tscn")

func _host() -> void:
	var p := ENetMultiplayerPeer.new()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if p.create_server(PORT, 1) != OK:
		info.text = "Xona ochilmadi"
		return
	multiplayer.multiplayer_peer = p
	var list := []
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10."):
			list.append(a)
	info.text = "Kutilmoqda... Sizning IP: " + ", ".join(list)

func _join() -> void:
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip.text.strip_edges(), PORT) != OK:
		info.text = "IP noto'g'ri"
		return
	multiplayer.multiplayer_peer = p
	info.text = "Ulanmoqda..."

@rpc("any_peer")
func hello(r: int) -> void:
	begin.rpc(Game.my_rating, r)

@rpc("authority", "call_local")
func begin(host_rating: int, guest_rating: int) -> void:
	Game.bot = false
	Game.me = 1 if multiplayer.is_server() else 2
	Game.other_rating = guest_rating if Game.me == 1 else host_rating
	get_tree().change_scene_to_file("res://game.tscn")
