extends "res://menu.gd"

const VERSION := 0  # yig'ish paytida avtomatik yoziladi

func _ready() -> void:
	super()
	var l := Label.new()
	l.text = "Versiya: v%d" % VERSION
	l.position = Vector2(60, 30)
	add_child(l)
