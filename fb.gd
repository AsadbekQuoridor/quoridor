extends Node

# Firebase: kirish va ma'lumotlar bazasi (REST)
const KEY := "AIzaSyC1ftk_BuX12dsS7R7tKY8U3IN8PHAzqF0"
const DB := "https://quoridor-f87d7-default-rtdb.europe-west1.firebasedatabase.app/"
const SESSION := "user://fb.json"

var uid := ""
var token := ""
var refresh := ""
var expires := 0.0
var error := ""
var net_result := 0  # HTTPRequest natijasi (0 = muvaffaqiyatli)

func http(method: int, url: String, body := "", type := "application/json") -> Array:
	var h := HTTPRequest.new()
	h.timeout = 20
	add_child(h)
	var headers := PackedStringArray(["Content-Type: " + type])
	# IPv6 da qotib qolmaslik uchun IPv4 manzilga ulanamiz
	var host := url.get_slice("/", 2)
	var ip := IP.resolve_hostname(host, IP.TYPE_IPV4)
	if ip != "":
		url = "https://" + ip + url.substr(8 + host.length())
		headers.append("Host: " + host)
		h.set_tls_options(TLSOptions.client(null, host))
	var err := h.request(url, headers, method, body)
	if err != OK:
		h.queue_free()
		net_result = 100 + err
		return [0, null]
	var r: Array = await h.request_completed
	h.queue_free()
	net_result = r[0]
	return [r[1], JSON.parse_string(r[3].get_string_from_utf8())]

func _fail(r: Array) -> bool:
	error = "Xato %d" % r[0]
	if r[0] == 0:
		var why := {2: "serverga ulanib bo'lmadi", 3: "server manzili topilmadi (DNS)", 4: "aloqa uzildi", 5: "xavfsiz ulanish (TLS) xatosi", 13: "vaqt tugadi"}
		error = "Ulanmadi: %s [kod %d]" % [why.get(net_result, "noma'lum"), net_result]
	elif r[1] is Dictionary and r[1].get("error") is Dictionary:
		error = str(r[1].error.get("message", error))
	return false

func sign(email: String, password: String, register: bool) -> bool:
	var act := "signUp" if register else "signInWithPassword"
	var r: Array = await http(HTTPClient.METHOD_POST, "https://identitytoolkit.googleapis.com/v1/accounts:%s?key=%s" % [act, KEY], JSON.stringify({"email": email, "password": password, "returnSecureToken": true}))
	if r[0] != 200:
		return _fail(r)
	_keep(r[1].localId, r[1].idToken, r[1].refreshToken)
	return true

func renew() -> bool:
	if refresh == "" and FileAccess.file_exists(SESSION):
		refresh = FileAccess.get_file_as_string(SESSION)
	if refresh == "":
		return false
	var r: Array = await http(HTTPClient.METHOD_POST, "https://securetoken.googleapis.com/v1/token?key=" + KEY, "grant_type=refresh_token&refresh_token=" + refresh.uri_encode(), "application/x-www-form-urlencoded")
	if r[0] != 200:
		return _fail(r)
	_keep(r[1].user_id, r[1].id_token, r[1].refresh_token)
	return true

func _keep(u: String, t: String, rt: String) -> void:
	uid = u
	token = t
	refresh = rt
	expires = Time.get_unix_time_from_system() + 3300
	var f := FileAccess.open(SESSION, FileAccess.WRITE)
	if f:
		f.store_string(rt)

func db(method: int, path: String, data = null) -> Array:
	if Time.get_unix_time_from_system() > expires:
		await renew()
	var body := "" if data == null else JSON.stringify(data)
	return await http(method, DB + path + ".json?auth=" + token, body)
