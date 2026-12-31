extends "res://menu_v.gd"

func _ready() -> void:
	super()
	for c in get_children():
		if c is Label and c.text.begins_with("Versiya"):
			c.position.y = 1040  # tugmalar ustiga tushmasin
