extends "res://menu.gd"

const VERSION := 0  # yig'ish paytida avtomatik yoziladi
const Net := preload("res://net.gd")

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
	_button("Raqib qidirish (internet)", _search)

func _search() -> void:
	if Game.nick == "":
		info.text = "Avval ism yozib, hisobni saqlang"
		return
	if get_tree().root.has_node("Net"):
		return
	var n := Net.new()
	n.name = "Net"
	n.status.connect(func(t): info.text = t)
	get_tree().root.add_child(n)
	info.text = "Serverga ulanmoqda..."
