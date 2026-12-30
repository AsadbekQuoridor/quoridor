extends Control

const APK_VERSION := 1
const API := "https://api.github.com/repos/AsadbekQuoridor/quoridor/releases/latest"
const PCK := "user://update.pck"
const TMP := "user://update.tmp"
const VER := "user://version.txt"

var http := HTTPRequest.new()
var label := Label.new()
var box := VBoxContainer.new()
var url := ""
var new_ver := 0
var size_bytes := 0
var downloading := false

func _ready() -> void:
	box.position = Vector2(60, 300)
	box.custom_minimum_size = Vector2(600, 0)
	add_child(box)
	box.add_child(label)
	add_child(http)
	http.timeout = 10
	label.text = "Yangilanish tekshirilmoqda..."
	http.request_completed.connect(_checked, CONNECT_ONE_SHOT)
	if http.request(API, ["User-Agent: Quoridor"]) != OK:
		_play()

func current() -> int:
	if FileAccess.file_exists(PCK) and FileAccess.file_exists(VER):
		return maxi(APK_VERSION, int(FileAccess.get_file_as_string(VER)))
	return APK_VERSION

func _checked(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_play()
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if data is Dictionary:
		new_ver = int(str(data.get("tag_name", "0")).trim_prefix("v"))
		for a in data.get("assets", []):
			if a.name == "update.pck":
				url = a.browser_download_url
				size_bytes = int(a.size)
	if new_ver <= current() or url == "":
		_play()
		return
	label.text = "Yangi versiya: v%d\nInternet sarfi: %.2f MB" % [new_ver, size_bytes / 1048576.0]
	_button("Yangilash", _download)
	_button("Keyinroq", _play)

func _button(t: String, f: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(600, 80)
	b.pressed.connect(f)
	box.add_child(b)

func _clear_buttons() -> void:
	for c in box.get_children():
		if c is Button:
			c.queue_free()

func _download() -> void:
	_clear_buttons()
	http.timeout = 0
	http.download_file = TMP
	http.request_completed.connect(_downloaded, CONNECT_ONE_SHOT)
	downloading = http.request(url, ["User-Agent: Quoridor"]) == OK
	if not downloading:
		_play()

func _process(_d: float) -> void:
	if downloading:
		label.text = "Yuklanmoqda: %.2f / %.2f MB" % [http.get_downloaded_bytes() / 1048576.0, size_bytes / 1048576.0]

func _downloaded(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	downloading = false
	var f := FileAccess.open(TMP, FileAccess.READ)
	var ok := result == HTTPRequest.RESULT_SUCCESS and code == 200 and f != null and f.get_length() == size_bytes
	if f:
		f.close()
	if ok:
		DirAccess.rename_absolute(TMP, PCK)
		FileAccess.open(VER, FileAccess.WRITE).store_string(str(new_ver))
	else:
		label.text = "Yuklab bo'lmadi"
		await get_tree().create_timer(2.0).timeout
	_play()

func _play() -> void:
	if current() > APK_VERSION:
		ProjectSettings.load_resource_pack(PCK)
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")
