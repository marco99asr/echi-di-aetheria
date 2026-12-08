extends Node
class_name NetworkManager

# ============================================================================
# NETWORK MANAGER - Connects Godot client to backend server
# ============================================================================
#
# Features:
# - HTTP API calls (REST)
# - WebSocket real-time connection
# - Auto-reconnect on disconnect
# - JWT token management
# - Request queue for offline mode
#
# ============================================================================

signal connected()
signal disconnected()
signal message_received(type: String, data: Dictionary)
signal authenticated(user_data: Dictionary)
signal character_loaded(char_data: Dictionary)
signal request_completed(request_id: String, data: Variant)
signal request_failed(request_id: String, error: String)

var server_url: String = "http://localhost:3000"
var ws_url: String = "ws://localhost:3000"
var token: String = ""
var current_character_id: String = ""
var is_connected: bool = false
var is_offline: bool = true
var ws: WebSocketPeer = WebSocketPeer.new()
var request_queue: Array[Dictionary] = []

func _ready() -> void:
	# Try to connect to backend
	_connect_websocket()

func _connect_websocket() -> void:
	"""Connetti al server WebSocket"""
	var url = ws_url
	if token:
		url += "?token=" + token
	
	var err = ws.connect_to_url(url)
	if err == OK:
		print("🔄 Connecting to server...")
	else:
		print("⚠️  Server not available - running in offline mode")
		is_offline = true

func _process(_delta: float) -> void:
	"""Process WebSocket messages"""
	if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		_process_reconnection()
		return
	
	ws.poll()
	
	if ws.get_available_packet_count() > 0:
		var packet = ws.get_packet()
		if packet != null:
			var data = JSON.parse_string(packet.get_string_from_utf8())
			if data:
				_process_message(data)

func _process_message(data: Dictionary) -> void:
	"""Process incoming WebSocket message"""
	var msg_type = data.get("type", "")
	
	match msg_type:
		"welcome":
			is_connected = true
			is_offline = false
			connected.emit()
			print("✅ Connected to server")
			
		"auth_success":
			authenticated.emit(data.get("character", {}))
			print("✅ Authenticated on server")
			
		"auth_error":
			print("❌ Authentication failed: ", data.get("message", ""))
			
		"chat":
			message_received.emit("chat", data)
			
		"players_online":
			message_received.emit("players_online", data)
			
		"player_moved":
			message_received.emit("player_moved", data)
			
		"party_invite":
			message_received.emit("party_invite", data)
			
		"trade_request":
			message_received.emit("trade_request", data)
			
		"disconnected":
			is_connected = false
			disconnected.emit()

func _process_reconnection() -> void:
	"""Tenta riconnessione"""
	if not is_connected and not is_offline:
		_connect_websocket()

# ==================== AUTHENTICATION ====================

func register(username: String, email: String, password: String) -> void:
	"""Register new account"""
	var body = JSON.stringify({
		"username": username,
		"email": email,
		"password": password
	})
	
	var headers = ["Content-Type: application/json"]
	_http_post("/api/auth/register", body, headers, func(data):
		if data.has("token"):
			token = data.token
			is_offline = false
			autenticated.emit(data.user)
	)

func login(username: String, password: String) -> void:
	"""Login with credentials"""
	var body = JSON.stringify({
		"username": username,
		"password": password
	})
	
	var headers = ["Content-Type: application/json"]
	_http_post("/api/auth/login", body, headers, func(data):
		if data.has("token"):
			token = data.token
			is_offline = false
			authenticated.emit(data.user)
	)

# ==================== CHARACTER ====================

func create_character(name: String, race: String, char_class: String, gender: String) -> void:
	"""Create new character"""
	var body = JSON.stringify({
		"name": name,
		"race": race,
		"class": char_class,
		"gender": gender
	})
	
	_http_post("/api/characters", body, _auth_headers(), func(data):
		current_character_id = data.id
		character_loaded.emit(data)
	)

func load_character(character_id: String) -> void:
	"""Load character data from server"""
	_http_get("/api/characters/" + character_id, _auth_headers(), func(data):
		current_character_id = character_id
		character_loaded.emit(data)
	)

func save_character(data: Dictionary) -> void:
	"""Save character data to server"""
	if not current_character_id:
		return
	
	var body = JSON.stringify(data)
	_http_put("/api/characters/" + current_character_id + "/save", body, _auth_headers())

# ==================== QUESTS ====================

func get_quests(character_id: String, callback: Callable) -> void:
	_http_get("/api/quests/" + character_id, _auth_headers(), callback)

func accept_quest(character_id: String, quest_id: String, callback: Callable) -> void:
	var body = JSON.stringify({"quest_id": quest_id})
	_http_post("/api/quests/" + character_id + "/accept", body, _auth_headers(), callback)

func update_quest_progress(character_id: String, quest_id: String, amount: int = 1, callback: Callable) -> void:
	var body = JSON.stringify({"quest_id": quest_id, "amount": amount})
	_http_put("/api/quests/" + character_id + "/progress", body, _auth_headers(), callback)

# ==================== INVENTORY ====================

func get_inventory(character_id: String, callback: Callable) -> void:
	_http_get("/api/inventory/" + character_id, _auth_headers(), callback)

func use_item(character_id: String, item_id: String, callback: Callable) -> void:
	_http_post("/api/inventory/" + character_id + "/use/" + item_id, "", _auth_headers(), callback)

func equip_item(character_id: String, item_id: String, slot: int, callback: Callable) -> void:
	var body = JSON.stringify({"item_id": item_id, "slot": slot})
	_http_put("/api/inventory/" + character_id + "/equip", body, _auth_headers(), callback)

# ==================== GUILD ====================

func get_guild(guild_id: String, callback: Callable) -> void:
	_http_get("/api/guilds/" + guild_id, _auth_headers(), callback)

func create_guild(name: String, character_id: String, callback: Callable) -> void:
	var body = JSON.stringify({"name": name, "characterId": character_id})
	_http_post("/api/guilds", body, _auth_headers(), callback)

func invite_to_guild(guild_id: String, character_id: String, callback: Callable) -> void:
	var body = JSON.stringify({"characterId": character_id})
	_http_post("/api/guilds/" + guild_id + "/invite", body, _auth_headers(), callback)

# ==================== MARKET ====================

func get_market_listings(callback: Callable) -> void:
	_http_get("/api/market", _auth_headers(), callback)

func create_listing(item_id: String, price: int, quantity: int, callback: Callable) -> void:
	var body = JSON.stringify({"item_id": item_id, "price": price, "quantity": quantity})
	_http_post("/api/market", body, _auth_headers(), callback)

func buy_listing(listing_id: String, buyer_id: String, callback: Callable) -> void:
	var body = JSON.stringify({"buyer_id": buyer_id})
	_http_post("/api/market/" + listing_id + "/buy", body, _auth_headers(), callback)

# ==================== ACHIEVEMENTS ====================

func get_achievements(character_id: String, callback: Callable) -> void:
	_http_get("/api/achievements/" + character_id, _auth_headers(), callback)

func unlock_achievement(character_id: String, achievement_id: String, callback: Callable) -> void:
	var body = JSON.stringify({"achievement_id": achievement_id})
	_http_post("/api/achievements/" + character_id + "/unlock", body, _auth_headers(), callback)

# ==================== LEADERBOARD ====================

func get_leaderboard(board_type: String, callback: Callable) -> void:
	_http_get("/api/leaderboard/" + board_type, _auth_headers(), callback)

# ==================== RAID ====================

func get_raids(callback: Callable) -> void:
	_http_get("/api/raid", _auth_headers(), callback)

func get_raid_details(raid_id: String, callback: Callable) -> void:
	_http_get("/api/raid/" + raid_id, _auth_headers(), callback)

# ==================== DAILY ORDERS ====================

func get_daily_orders(character_id: String, callback: Callable) -> void:
	_http_get("/api/daily/" + character_id, _auth_headers(), callback)

func accept_daily_order(character_id: String, order_id: String, callback: Callable) -> void:
	var body = JSON.stringify({"order_id": order_id})
	_http_post("/api/daily/" + character_id + "/accept", body, _auth_headers(), callback)

# ==================== SOCIAL ====================

func send_chat_message(channel: String, content: String, recipient_id: String = "") -> void:
	"""Send real-time chat message via WebSocket"""
	if is_connected:
		var msg = JSON.stringify({
			"type": "chat",
			"channel": channel,
			"content": content,
			"recipientId": recipient_id
		})
		ws.send(msg)
	else:
		# Fallback to HTTP
		var body = JSON.stringify({
			"channel": channel,
			"message": content,
			"recipient_id": recipient_id
		})
		_http_post("/api/social/message", body, _auth_headers())

# ==================== WEBSOCKET ACTIONS ====================

func update_position(position: Dictionary, rotation: Dictionary = {}, animation: String = "") -> void:
	"""Send player position update via WebSocket"""
	if is_connected:
		var msg = JSON.stringify({
			"type": "position_update",
			"position": position,
			"rotation": rotation,
			"animation": animation
		})
		ws.send(msg)

func invite_to_party(player_id: String, party_id: String) -> void:
	"""Invite player to party"""
	if is_connected:
		var msg = JSON.stringify({
			"type": "party_invite",
			"targetUserId": player_id,
			"partyId": party_id
		})
		ws.send(msg)

func request_trade(player_id: String) -> void:
	"""Request trade with player"""
	if is_connected:
		var msg = JSON.stringify({
			"type": "trade_request",
			"targetUserId": player_id
		})
		ws.send(msg)

# ==================== HTTP HELPERS ====================

func _auth_headers() -> PackedStringArray:
	var headers = ["Content-Type: application/json"]
	if token:
		headers.append("Authorization: Bearer " + token)
	return headers

func _http_get(endpoint: String, headers: PackedStringArray, callback: Callable = func(d): pass) -> void:
	"""Execute HTTP GET request"""
	if is_offline:
		# Return mock data from local
		callback(_get_mock_data(endpoint))
		return
	
	var http = HTTPRequest.new()
	add_child(http)
	
	var url = server_url + endpoint
	http.request_completed.connect(func(result, response_code, headers_result, body):
		if response_code == 200:
			var data = JSON.parse_string(body.get_string_from_utf8())
			callback(data)
		else:
			push_warning("HTTP GET failed: " + endpoint + " (" + str(response_code) + ")")
		http.queue_free()
	)
	
	http.request(url, headers, HTTPClient.METHOD_GET)

func _http_post(endpoint: String, body: String, headers: PackedStringArray, callback: Callable = func(d): pass) -> void:
	"""Execute HTTP POST request"""
	if is_offline:
		callback(_get_mock_data(endpoint))
		return
	
	var http = HTTPRequest.new()
	add_child(http)
	
	var url = server_url + endpoint
	http.request_completed.connect(func(result, response_code, headers_result, response_body):
		var data = JSON.parse_string(response_body.get_string_from_utf8()) if response_body.get_string_from_utf8() else {}
		if response_code == 200 || response_code == 201:
			callback(data)
		else:
			push_warning("HTTP POST failed: " + endpoint + " (" + str(response_code) + ")")
		http.queue_free()
	)
	
	http.request(url, headers, HTTPClient.METHOD_POST, body)

func _http_put(endpoint: String, body: String, headers: PackedStringArray, callback: Callable = func(d): pass) -> void:
	"""Execute HTTP PUT request"""
	if is_offline:
		callback(_get_mock_data(endpoint))
		return
	
	var http = HTTPRequest.new()
	add_child(http)
	
	var url = server_url + endpoint
	http.request_completed.connect(func(result, response_code, headers_result, response_body):
		var data = JSON.parse_string(response_body.get_string_from_utf8()) if response_body.get_string_from_utf8() else {}
		if response_code == 200:
			callback(data)
		else:
			push_warning("HTTP PUT failed: " + endpoint + " (" + str(response_code) + ")")
		http.queue_free()
	)
	
	http.request(url, headers, HTTPClient.METHOD_PUT, body)

func _get_mock_data(endpoint: String) -> Dictionary:
	"""Return mock data for offline fallback"""
	match endpoint:
		"/api/auth/login":
			return {
				"token": "mock-token",
				"user": {"id": "mock-user", "username": "TestPlayer", "email": "test@aetheria.com"},
				"characters": [{"id": "mock-char", "name": "ShadowKing", "race": "human", "class": "warrior", "level": 50}]
			}
		"/api/quests/mock-char":
			return [
				{"id": "q1", "quest_id": "q_001", "name": "Uccidi 10 Goblin", "status": "active", "progress": 5, "progress_max": 10},
				{"id": "q2", "quest_id": "q_002", "name": "Raccogli Cristalli", "status": "active", "progress": 2, "progress_max": 5},
			]
		"/api/leaderboard/level":
			return Array(10).fill(null).map(func(_, i): return {"rank": i + 1, "name": "Player" + str(i + 1), "level": 50 - i})
		_:
			return {"success": true, "message": "Offline mode"}