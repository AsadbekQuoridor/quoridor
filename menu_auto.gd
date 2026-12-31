extends "res://menu_snd.gd"

# Hisob eslab qolinadi: sessiya bo'lsa, email va parol so'ralmaydi
const Fast := preload("res://net_fast.gd")

var logout: Button

func _ready() -> void:
	super()
	logout = _big(panel, "Boshqa hisobga kirish", _logout)
	logout.hide()

func _form(on: bool) -> void:
	for c in panel.get_children():
		if c is LineEdit or (c is Button and (c.text == "Kirish" or c.text == "Ro'yxatdan o'tish")):
			c.visible = on
	logout.visible = not on

func _online() -> void:
	var saved: bool = FileAccess.file_exists("user://fb.json")
	if saved:
		_form(false)
	await super()
	if saved and fb.token == "":
		_form(true)
		note.text = fb.error

func _sign(register: bool) -> void:
	await super(register)
	if fb.token != "":
		_form(false)

func _logout() -> void:
	DirAccess.remove_absolute("user://fb.json")
	fb.token = ""
	fb.refresh = ""
	fb.expires = 0.0
	_form(true)
	note.text = "Kiring yoki ro'yxatdan o'ting"

func _search() -> void:
	if fb.token == "" or Game.nick == "":
		note.text = "Hisobga kirilmoqda, biroz kuting"
		return
	if get_tree().root.has_node("Net"):
		return
	var net := Fast.new()
	net.name = "Net"
	net.fb = fb
	net.status.connect(func(t): note.text = t)
	get_tree().root.add_child(net)
	note.text = "Qidirilmoqda..."
