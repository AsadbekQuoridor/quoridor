extends "res://menu_auto.gd"

const GameBot := preload("res://game_bot.gd")

func _ready() -> void:
	super()
	var b: Button = _big(box, "Kuchli bot (AI)", _strong)
	b.add_theme_stylebox_override("normal", Style.box(Color("b3263e")))
	box.move_child(b, 1)
	box.position.y = 610

func _strong() -> void:
	_start(true)
	GameBot.strong = true

func _start(with_bot: bool) -> void:
	GameBot.strong = false
	super(with_bot)
