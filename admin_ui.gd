extends "res://board_fx.gd"

# Admin paneli: [O'zim yuraman] [soniya] [Bot yursin]
# Online'da bot faqat raqib BOSS o'yiniga rozi bo'lsa ishlaydi.
static var auto := false

var own_btn: Button
var bot_btn: Button
var spin: SpinBox
var state_label := Label.new()
var helping := -1

func _ready() -> void:
	super()
	if not admin:
		return
	if help:
		help.queue_free()
		help = null
	for n in get_children():
		if n is SpinBox:
			spin = n
	if spin:
		spin.position = Vector2(278, 900)
		spin.size = Vector2(170, 80)
		spin.suffix = "s"
	own_btn = _button(Button.new(), Vector2(36, 900), _own)
	own_btn.text = "O'zim yuraman"
	own_btn.size = Vector2(230, 80)
	bot_btn = _button(Button.new(), Vector2(460, 900), _auto)
	bot_btn.text = "Bot yursin"
	bot_btn.size = Vector2(224, 80)
	state_label.position = Vector2(36, 1060)
	state_label.size = Vector2(648, 40)
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state_label.add_theme_font_size_override("font_size", 24)
	add_child(state_label)

func _own() -> void:
	auto = false
	helping = -1
	_drive()

func _auto() -> void:
	if spin:
		spin.apply()  # yozilgan soniyani qabul qilish
		seconds = spin.value
	auto = true
	helping = -1

func _status() -> String:
	if ai == null:
		if not ClassDB.class_exists("QBot"):
			return "Bot kutubxonasi yuklanmagan: yangi APK o'rnating"
		return "Bot og'irliklari yuklanmadi"
	if me > 0 and not boss_ok:
		return "Raqib roziligi kutilmoqda"
	if not auto:
		return "O'zingiz yurasiz"
	if thread != null and _my_turn():
		return "Bot o'ylayapti (%d s)..." % int(seconds)
	return "Bot yoqilgan"

func _process(delta: float) -> void:
	super(delta)
	if not admin or own_btn == null:
		return
	own_btn.modulate.a = 0.5 if auto else 1.0
	bot_btn.modulate.a = 1.0 if auto else 0.5
	state_label.text = _status()
	if auto and _allowed() and _my_turn() and helping != job:
		_help()
		helping = job
