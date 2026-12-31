extends "res://menu.gd"

const VERSION := 0  # yig'ish paytida avtomatik yoziladi
const Net := preload("res://net.gd")
const Fb := preload("res://fb.gd")

var panel := VBoxContainer.new()
var email := LineEdit.new()
var password := LineEdit.new()
var note := Label.new()
var fb: Node

func _ready() -> void:
	var old := get_tree().root.get_node_or_null("Net")
	if old:
		old.name = "NetOld"
		old.close()
	super()
	var l := Label.new()
	l.text = "Versiya: v%d" % VERSION
	l.position = Vector2(60, 30)
	add_child(l)
	_button("Internet o'yini", _online)
	panel.position = Vector2(60, 80)
	panel.custom_minimum_size = Vector2(600, 0)
	panel.add_theme_constant_override("separation", 20)
	panel.hide()
	add_child(panel)
	email.placeholder_text = "Email"
	password.placeholder_text = "Parol (kamida 6 belgi)"
	password.secret = true
	for c in [note, email, password]:
		panel.add_child(c)
	_add("Kirish", _sign.bind(false))
	_add("Ro'yxatdan o'tish", _sign.bind(true))
	_add("Raqib qidirish", _search)
	_add("Orqaga", func(): get_tree().reload_current_scene())

func _add(t: String, f: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(600, 75)
	b.pressed.connect(f)
	panel.add_child(b)

func _online() -> void:
	box.hide()
	panel.show()
	fb = get_tree().root.get_node_or_null("Fb")
	if fb == null:
		fb = Fb.new()
		fb.name = "Fb"
		get_tree().root.add_child(fb)
	note.text = "Kiring yoki ro'yxatdan o'ting"
	if await fb.renew():
		await _profile()

func _sign(register: bool) -> void:
	if register and Game.nick == "":
		note.text = "Avval menyuda ism yozib, saqlang"
		return
	note.text = "Kutib turing..."
	if await fb.sign(email.text.strip_edges(), password.text, register):
		await _profile()
	else:
		note.text = fb.error

func _profile() -> void:
	var r: Array = await fb.db(HTTPClient.METHOD_GET, "users/" + fb.uid)
	if r[0] != 200:
		note.text = "Baza xatosi %d: qoidalarni tekshiring" % r[0]
		return
	if r[1] is Dictionary:
		Game.nick = str(r[1].get("nick", Game.nick))
		Game.my_rating = int(r[1].get("rating", 1000))
	else:
		Game.my_rating = 1000
		await fb.db(HTTPClient.METHOD_PUT, "users/" + fb.uid, {"nick": Game.nick, "rating": 1000})
	Game.save_account()
	note.text = "%s, reyting: %d" % [Game.nick, Game.my_rating]

func _search() -> void:
	if fb.token == "":
		note.text = "Avval kiring"
		return
	if get_tree().root.has_node("Net"):
		return
	var n := Net.new()
	n.name = "Net"
	n.fb = fb
	n.status.connect(func(t): note.text = t)
	get_tree().root.add_child(n)
	note.text = "Qidirilmoqda..."
