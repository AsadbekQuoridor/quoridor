extends "res://menu.gd"

const VERSION := 0  # yig'ish paytida avtomatik yoziladi
const Net := preload("res://net_n.gd")
const Fb := preload("res://fb.gd")
const Style := preload("res://style.gd")

var panel := VBoxContainer.new()
var uname := LineEdit.new()
var email := LineEdit.new()
var password := LineEdit.new()
var note := Label.new()
var fb: Node

func _ready() -> void:
	var old := get_tree().root.get_node_or_null("Net")
	if old:
		old.name = "NetOld"
		old.close()
	Style.apply(get_tree().root)
	super()
	for c in box.get_children():
		c.visible = c is Button and c.text.begins_with("Bi") or c is Button and c.text.begins_with("Bot")
	var online := _big(box, "Internet o'yini", _online)
	box.move_child(online, 0)
	online.add_theme_stylebox_override("normal", Style.box(Style.ACCENT))
	box.position = Vector2(60, 330)
	_title("QUORIDOR", 90, 80, Style.ACCENT)
	_title("Yo'lni top, devor qo'y, yutib chiq!", 200, 26, Color("aab3d1"))
	_title("Versiya: v%d" % VERSION, 840, 22, Color("6b7599"))
	panel.position = Vector2(60, 250)
	panel.custom_minimum_size = Vector2(600, 0)
	panel.add_theme_constant_override("separation", 16)
	panel.hide()
	add_child(panel)
	uname.placeholder_text = "Username (ro'yxatdan o'tishda)"
	uname.max_length = 16
	email.placeholder_text = "Email"
	password.placeholder_text = "Parol (kamida 6 belgi)"
	password.secret = true
	for c in [note, uname, email, password]:
		panel.add_child(c)
	_big(panel, "Kirish", _sign.bind(false))
	_big(panel, "Ro'yxatdan o'tish", _sign.bind(true))
	_big(panel, "Raqib qidirish", _search)
	_big(panel, "Orqaga", func(): get_tree().reload_current_scene())

func _title(t: String, y: int, size: int, color: Color) -> void:
	var l := Label.new()
	l.text = t
	l.position = Vector2(0, y)
	l.size = Vector2(720, size + 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	add_child(l)

func _big(to: Node, t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(600, 80)
	b.pressed.connect(f)
	to.add_child(b)
	return b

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
	if register and not _valid():
		return
	note.text = "Kutib turing..."
	if await fb.sign(email.text.strip_edges(), password.text, register):
		await _profile()
	else:
		note.text = fb.error

func _valid() -> bool:
	var s := uname.text.strip_edges()
	if s.length() >= 3 and s.is_valid_identifier():
		return true
	note.text = "Username: 3-16 ta lotin harf, raqam yoki _"
	return false

func _profile() -> void:
	var r: Array = await fb.db(HTTPClient.METHOD_GET, "users/" + fb.uid)
	if r[0] != 200:
		note.text = "Baza xatosi %d: qoidalarni tekshiring" % r[0]
		return
	if r[1] is Dictionary:
		Game.nick = str(r[1].get("nick", ""))
		Game.my_rating = int(r[1].get("rating", 1000))
	else:
		if not _valid():
			return
		var s := uname.text.strip_edges()
		var c: Array = await fb.db(HTTPClient.METHOD_PUT, "usernames/" + s.to_lower(), fb.uid)
		if c[0] != 200:
			note.text = "Bu username band. Boshqasini yozib, Kirish bosing"
			return
		Game.nick = s
		Game.my_rating = 1000
		await fb.db(HTTPClient.METHOD_PUT, "users/" + fb.uid, {"nick": s, "rating": 1000})
	Game.save_account()
	note.text = "Salom, %s! Reyting: %d" % [Game.nick, Game.my_rating]

func _search() -> void:
	if fb.token == "" or Game.nick == "":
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
