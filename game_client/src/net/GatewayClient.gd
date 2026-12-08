extends Node
class_name GatewayClient
# REST client for @aetheria/gateway (Step S03):
# Handles account register/login, Bearer JWT session, and character CRUD / zone ticket handoff.

signal auth_succeeded(account: Dictionary, access_token: String)
signal auth_failed(error_message: String)
signal characters_loaded(characters: Array)
signal character_created(character: Dictionary)
signal character_deleted(char_id: String)
signal world_ticket_ready(ticket_payload: Dictionary)
signal request_error(error_message: String)

@export var gateway_url: String = "http://127.0.0.1:8080"

var access_token: String = ""
var refresh_token: String = ""
var current_account: Dictionary = {}
var last_zone_ticket: Dictionary = {}

var _http: HTTPRequest = null
var _pending_action: String = ""

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.name = "GatewayHTTPRequest"
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)

func register_account(email: String, username: String, password: String) -> void:
	_send_json(
		"register",
		HTTPClient.METHOD_POST,
		"/auth/register",
		{ "email": email, "username": username, "password": password },
		false
	)

func login_account(identifier: String, password: String) -> void:
	_send_json(
		"login",
		HTTPClient.METHOD_POST,
		"/auth/login",
		{ "identifier": identifier, "password": password },
		false
	)

func fetch_characters() -> void:
	_send_json("list_chars", HTTPClient.METHOD_GET, "/characters", {}, true)

func create_character(char_name: String, race_id: String, class_id: String, kingdom: String) -> void:
	_send_json(
		"create_char",
		HTTPClient.METHOD_POST,
		"/characters",
		{ "name": char_name, "raceId": race_id, "classId": class_id, "kingdom": kingdom },
		true
	)

func delete_character(char_id: String) -> void:
	_send_json("delete_char", HTTPClient.METHOD_DELETE, "/characters/%s" % char_id, {}, true)

func enter_world(char_id: String) -> void:
	_send_json("enter_world", HTTPClient.METHOD_POST, "/characters/%s/enter" % char_id, {}, true)

func _send_json(action: String, method: int, endpoint: String, body: Dictionary, with_auth: bool) -> void:
	if not is_instance_valid(_http):
		emit_signal("request_error", "HTTPRequest non inizializzato.")
		return
	if _pending_action != "":
		emit_signal("request_error", "Richiesta gia in corso, attendi...")
		return

	var headers := PackedStringArray(["Content-Type: application/json"])
	if with_auth and access_token != "":
		headers.append("Authorization: Bearer %s" % access_token)

	var url := gateway_url.rstrip("/") + endpoint
	var payload_str := "" if method == HTTPClient.METHOD_GET or method == HTTPClient.METHOD_DELETE else JSON.stringify(body)
	_pending_action = action
	var err := _http.request(url, headers, method, payload_str)
	if err != OK:
		_pending_action = ""
		emit_signal("request_error", "Impossibile contattare il Gateway (%s)." % url)

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body_bytes: PackedByteArray) -> void:
	var action := _pending_action
	_pending_action = ""

	if result != HTTPRequest.RESULT_SUCCESS:
		var net_msg := "Connessione al Gateway fallita (codice %d). Avvia server/apps/gateway oppure usa Offline." % result
		if action == "login" or action == "register":
			emit_signal("auth_failed", net_msg)
		else:
			emit_signal("request_error", net_msg)
		return

	var raw_text := body_bytes.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		var bad_msg := "Il server su %s non risponde come Gateway REST (risposta non JSON). Uso modalita locale." % gateway_url
		if action == "login" or action == "register":
			emit_signal("auth_failed", bad_msg)
		else:
			emit_signal("request_error", bad_msg)
		return
	var data: Dictionary = parsed as Dictionary

	if response_code < 200 or response_code >= 300:
		var err_msg := str(data.get("message", data.get("error", "Errore HTTP %d" % response_code)))
		if data.has("issues") and data["issues"] is Array and (data["issues"] as Array).size() > 0:
			var first_issue: Variant = (data["issues"] as Array)[0]
			if first_issue is Dictionary and (first_issue as Dictionary).has("message"):
				err_msg = str((first_issue as Dictionary)["message"])
		if action == "login" or action == "register":
			emit_signal("auth_failed", err_msg)
		else:
			emit_signal("request_error", err_msg)
		return

	match action:
		"register", "login":
			var tok := str(data.get("accessToken", ""))
			if tok == "":
				emit_signal("auth_failed", "Risposta Gateway senza token di sessione.")
				return
			access_token = tok
			refresh_token = str(data.get("refreshToken", ""))
			current_account = data.get("account", {}) as Dictionary
			emit_signal("auth_succeeded", current_account, access_token)
		"list_chars":
			var chars: Array = data.get("characters", []) as Array
			emit_signal("characters_loaded", chars)
		"create_char":
			var created: Dictionary = data.get("character", {}) as Dictionary
			if created.is_empty():
				emit_signal("request_error", "Il Gateway non ha restituito il personaggio creato.")
				return
			emit_signal("character_created", created)
		"delete_char":
			emit_signal("character_deleted", str(data.get("id", "")))
		"enter_world":
			last_zone_ticket = data
			emit_signal("world_ticket_ready", data)
