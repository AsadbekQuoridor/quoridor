extends "res://menu_bot.gd"

const Clock := preload("res://game_clock.gd")
const NetTime := preload("res://net_time.gd")
const NAMES := {0: "cheksiz", 60: "1 daqiqa", 180: "3 daqiqa"}

var mode_time: Button

func _ready() -> void:
	super()
	mode_time = _big(self, "", _next_time)
	mode_time.position = Vector2(60, 1090)
	mode_time.size = Vector2(600, 80)
	mode_time.text = "Vaqt: " + NAMES[Clock.limit]

func _next_time() -> void:
	if get_tree().root.has_node("Net"):
		return  # qidiruv paytida rejim o'zgarmaydi
	var keys: Array = NAMES.keys()
	Clock.limit = keys[(keys.find(Clock.limit) + 1) % keys.size()]
	mode_time.text = "Vaqt: " + NAMES[Clock.limit]

func _search() -> void:
	if fb.token == "" or Game.nick == "":
		note.text = "Hisobga kirilmoqda, biroz kuting"
		return
	if get_tree().root.has_node("Net"):
		return
	var net := NetTime.new()
	net.name = "Net"
	net.fb = fb
	net.status.connect(func(t): note.text = t)
	get_tree().root.add_child(net)
	note.text = "Qidirilmoqda (%s)..." % NAMES[Clock.limit]
