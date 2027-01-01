extends "res://game_bot.gd"

# Vaqt cheklovi, Elo reyting va chiqib ketganga mag'lubiyat
# k = 3 yurishi: c.x o'yinchi yutqazdi (vaqt tugadi yoki chiqib ketdi)
const GRACE := 8.0  # raqib vaqti tugagach, aloqa uchun kutish

static var limit := 0  # soniya, 0 = cheksiz

var clock := [0.0, 0.0]
var timer := Label.new()

func _ready() -> void:
	super()
	clock = [float(limit), float(limit)]
	timer.position = Vector2(36, 995)
	timer.size = Vector2(648, 60)
	timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer.add_theme_font_size_override("font_size", 40)
	timer.visible = limit > 0
	add_child(timer)

func _time(s: float) -> String:
	var n: int = maxi(0, ceili(s))
	return "%d:%02d" % [n / 60, n % 60]

func _process(delta: float) -> void:
	super(delta)
	if limit == 0:
		return
	timer.text = "%s  %s   |   %s  %s" % [player_name(0), _time(clock[0]), player_name(1), _time(clock[1])]
	if over or (me > 0 and (not checked or waiting)) or (bot and turn == 1):
		return
	clock[turn] -= delta
	var mine: bool = me == 0 or turn == me - 1
	if clock[turn] <= (0.0 if mine else -GRACE):
		act(3, Vector2i(turn, 0))

func _elo(before: int, won: bool) -> void:
	var expected: float = 1.0 / (1.0 + pow(10.0, (other_rating - before) / 400.0))
	var change: int = roundi(32.0 * ((1.0 if won else 0.0) - expected))
	if boss:
		change = 100 if won and not admin else 0
	my_rating = before + change
	save_account()
	label.text += "\nReyting: %d (%+d)" % [my_rating, change]
	var net: Node = get_tree().root.get_node_or_null("Net")
	if net:
		net.fb.db(HTTPClient.METHOD_PATCH, "users/" + net.fb.uid, {"rating": my_rating})

func act(k: int, c: Vector2i) -> bool:
	var before: int = my_rating
	if k != 3:
		var ok: bool = super(k, c)
		if ok and over and me > 0:
			_elo(before, turn == me - 1)
		return ok
	if over:
		return false
	over = true
	_halt()
	stop_all()
	label.text = "%s yutdi! (raqib vaqti tugadi yoki chiqdi)" % player_name(1 - c.x)
	var net: Node = get_tree().root.get_node_or_null("Net")
	if me > 0 and net:
		# faqat o'zimiz e'lon qilgan natija yuboriladi
		if not net.get("receiving"):
			net.send_move(3, c)
		_elo(before, c.x != me - 1)
	queue_redraw()
	return true

func _exit_tree() -> void:
	if me > 0 and not over and checked and not waiting:
		act(3, Vector2i(me - 1, 0))
	super()
