extends "res://menu_time.gd"

const Game3D := preload("res://game3d.gd")

var view: Button

func _ready() -> void:
	super()
	view = _big(self, "", _toggle_view)
	view.position = Vector2(60, -30)
	view.size = Vector2(600, 80)
	_label_view()

func _label_view() -> void:
	view.text = "Ko'rinish: 3D" if Game3D.use3d else "Ko'rinish: 2D"

func _toggle_view() -> void:
	Game3D.use3d = not Game3D.use3d
	_label_view()
