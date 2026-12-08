extends Control
class_name LoginScreen
# Aetheria Online Gateway UI (Step S03):
# - Login & Registration against @aetheria/gateway
# - Character Selection (up to 4 slots) + Character Creation (Race/Class/Kingdom from res://data/*.json)
# - Quick Offline Vertical Slice fallback for local playtesting without backend.

const LOCAL_CHARS_PATH := "user://local_characters.json"

var _gateway: GatewayClient = null
var _offline_mode: bool = false
var _races_data: Array = []
var _classes_data: Array = []
var _characters: Array = []
var _selected_char_id: String = ""

var _status_lbl: Label = null
var _auth_panel: PanelContainer = null
var _select_panel: PanelContainer = null
var _create_panel: PanelContainer = null

var _url_input: LineEdit = null
var _email_row: HBoxContainer = null
var _email_input: LineEdit = null
var _user_input: LineEdit = null
var _pass_input: LineEdit = null
var _tab_login_btn: Button = null
var _tab_reg_btn: Button = null
var _submit_login_btn: Button = null
var _submit_reg_btn: Button = null
var _auth_mode: String = "login"

var _char_list_box: VBoxContainer = null
var _enter_btn: Button = null
var _delete_btn: Button = null
var _new_char_btn: Button = null

var _char_name_input: LineEdit = null
var _race_opt: OptionButton = null
var _class_opt: OptionButton = null
var _kingdom_opt: OptionButton = null
var _stats_preview_lbl: Label = null

func _ready() -> void:
	name = "LoginScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_shared_catalog()

	_gateway = GatewayClient.new()
	add_child(_gateway)
	_gateway.auth_succeeded.connect(_on_auth_succeeded)
	_gateway.auth_failed.connect(_on_error)
	_gateway.characters_loaded.connect(_on_characters_loaded)
	_gateway.character_created.connect(_on_character_created)
	_gateway.character_deleted.connect(_on_character_deleted)
	_gateway.world_ticket_ready.connect(_on_world_ticket_ready)
	_gateway.request_error.connect(_on_error)

	_build_ui()
	_show_view("auth")

func _load_shared_catalog() -> void:
	var races_raw := _read_json_dict("res://data/races.json")
	for r_item in races_raw.get("races", []):
		if r_item is Dictionary and str((r_item as Dictionary).get("releasePhase", "launch")) == "launch":
			_races_data.append(r_item)

	var classes_raw := _read_json_dict("res://data/classes.json")
	for c_item in classes_raw.get("classes", []):
		if c_item is Dictionary and str((c_item as Dictionary).get("releasePhase", "launch")) == "launch":
			_classes_data.append(c_item)

func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	return parsed if parsed is Dictionary else {}

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.025, 0.032, 0.065, 1.0)
	var gate_shader := load("res://assets/shaders/solo_gate_bg.gdshader") as Shader
	if gate_shader:
		var smat := ShaderMaterial.new()
		smat.shader = gate_shader
		bg.material = smat
	add_child(bg)

	# Optional ComfyUI painted splash backdrop layered softly behind the System UI
	var splash_tex := ProceduralTerrain.load_texture_safe("res://assets/ui/login_splash_aetheria.png")
	if splash_tex:
		var splash_rect := TextureRect.new()
		splash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		splash_rect.texture = splash_tex
		splash_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		splash_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		splash_rect.modulate = Color(0.68, 0.76, 0.92, 0.42)
		add_child(splash_rect)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var root_vb := VBoxContainer.new()
	root_vb.custom_minimum_size = Vector2(540.0, 0.0)
	root_vb.add_theme_constant_override("separation", 12)
	center.add_child(root_vb)

	var sys_tag := Label.new()
	sys_tag.text = "[ SYSTEM · AETHER GATE INITIALIZED ]"
	sys_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MetinUITheme.style_label_shadow(sys_tag, MetinUITheme.COL_SYSTEM_CYAN, 11, 3)
	root_vb.add_child(sys_tag)

	var title := Label.new()
	title.text = "AETHERIA: GUERRA DEI TRE REGNI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MetinUITheme.style_label_shadow(title, MetinUITheme.COL_GOLD, 26, 5)
	root_vb.add_child(title)

	_status_lbl = Label.new()
	_status_lbl.text = "Accedi o crea un account sul Gateway, oppure avvia il Vertical Slice offline."
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MetinUITheme.style_label_shadow(_status_lbl, MetinUITheme.COL_TEXT_IVORY, 12, 2)
	root_vb.add_child(_status_lbl)

	_build_auth_panel(root_vb)
	_build_select_panel(root_vb)
	_build_create_panel(root_vb)

func _build_auth_panel(parent: VBoxContainer) -> void:
	_auth_panel = PanelContainer.new()
	_auth_panel.add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_SYSTEM_CYAN))
	parent.add_child(_auth_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	_auth_panel.add_child(vb)

	# Tab switcher: ACCEDI | REGISTRATI
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	vb.add_child(tabs)

	_tab_login_btn = Button.new()
	_tab_login_btn.text = "ACCEDI"
	_tab_login_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_login_btn.pressed.connect(func() -> void: _set_auth_mode("login"))
	tabs.add_child(_tab_login_btn)

	_tab_reg_btn = Button.new()
	_tab_reg_btn.text = "REGISTRATI"
	_tab_reg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_reg_btn.pressed.connect(func() -> void: _set_auth_mode("register"))
	tabs.add_child(_tab_reg_btn)

	_url_input = _add_field(vb, "Gateway URL", "http://127.0.0.1:8080")
	_email_input = _add_field(vb, "Email", "eroe@aetheria.gg")
	_email_row = _email_input.get_parent() as HBoxContainer
	_user_input = _add_field(vb, "Username / Email", "SolarisHero")
	_pass_input = _add_field(vb, "Password (min 8 caratteri)", "Aetheria123!", true)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vb.add_child(btn_row)

	_submit_login_btn = Button.new()
	_submit_login_btn.text = "Accedi ad Aetheria"
	_submit_login_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MetinUITheme.style_button(_submit_login_btn, MetinUITheme.COL_GOLD)
	_submit_login_btn.pressed.connect(_on_login_pressed)
	btn_row.add_child(_submit_login_btn)

	_submit_reg_btn = Button.new()
	_submit_reg_btn.text = "Crea Account"
	_submit_reg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MetinUITheme.style_button(_submit_reg_btn, MetinUITheme.COL_MONARCH_VIOLET)
	_submit_reg_btn.pressed.connect(_on_register_pressed)
	btn_row.add_child(_submit_reg_btn)

	var offline_btn := Button.new()
	offline_btn.text = "Gioca Offline (Vertical Slice)"
	MetinUITheme.style_button(offline_btn, MetinUITheme.COL_CRIMSON)
	offline_btn.pressed.connect(_enter_vertical_slice_scene)
	vb.add_child(offline_btn)

	_set_auth_mode("login")

func _set_auth_mode(mode: String) -> void:
	_auth_mode = mode
	var is_reg := (mode == "register")
	if is_instance_valid(_email_row):
		_email_row.visible = is_reg
	if is_instance_valid(_submit_login_btn):
		_submit_login_btn.visible = not is_reg
	if is_instance_valid(_submit_reg_btn):
		_submit_reg_btn.visible = is_reg
	MetinUITheme.style_button(_tab_login_btn, MetinUITheme.COL_GOLD if not is_reg else MetinUITheme.COL_BRONZE)
	MetinUITheme.style_button(_tab_reg_btn, MetinUITheme.COL_MONARCH_VIOLET if is_reg else MetinUITheme.COL_BRONZE)

func _build_select_panel(parent: VBoxContainer) -> void:
	_select_panel = PanelContainer.new()
	_select_panel.add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_GOLD))
	parent.add_child(_select_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_select_panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "SELEZIONA PERSONAGGIO (Max 4 Slot)"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MetinUITheme.style_label_shadow(hdr, MetinUITheme.COL_GOLD, 14, 3)
	vb.add_child(hdr)

	_char_list_box = VBoxContainer.new()
	_char_list_box.add_theme_constant_override("separation", 6)
	vb.add_child(_char_list_box)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	vb.add_child(actions)

	_enter_btn = Button.new()
	_enter_btn.text = "Entra ad Aetheria"
	_enter_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MetinUITheme.style_button(_enter_btn, MetinUITheme.COL_GOLD)
	_enter_btn.pressed.connect(_on_enter_world_pressed)
	actions.add_child(_enter_btn)

	_new_char_btn = Button.new()
	_new_char_btn.text = "Nuovo Personaggio"
	MetinUITheme.style_button(_new_char_btn, MetinUITheme.COL_BRONZE)
	_new_char_btn.pressed.connect(func() -> void: _show_view("create"))
	actions.add_child(_new_char_btn)

	_delete_btn = Button.new()
	_delete_btn.text = "Elimina"
	MetinUITheme.style_button(_delete_btn, MetinUITheme.COL_CRIMSON)
	_delete_btn.pressed.connect(_on_delete_char_pressed)
	actions.add_child(_delete_btn)

func _build_create_panel(parent: VBoxContainer) -> void:
	_create_panel = PanelContainer.new()
	_create_panel.add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_GOLD))
	parent.add_child(_create_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_create_panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "CREA NUOVO PERSONAGGIO"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MetinUITheme.style_label_shadow(hdr, MetinUITheme.COL_GOLD, 14, 3)
	vb.add_child(hdr)

	_char_name_input = _add_field(vb, "Nome Personaggio (3-16 caratteri)", "Kaelen")

	_race_opt = OptionButton.new()
	for r_item in _races_data:
		var rd: Dictionary = r_item
		_race_opt.add_item("%s — %s" % [str(rd.get("name", "")), str(rd.get("passiveDesc", ""))])
	vb.add_child(_race_opt)

	_class_opt = OptionButton.new()
	for c_item in _classes_data:
		var cd: Dictionary = c_item
		_class_opt.add_item(str(cd.get("name", "")))
	_class_opt.item_selected.connect(func(_idx: int) -> void: _refresh_class_preview())
	vb.add_child(_class_opt)

	_kingdom_opt = OptionButton.new()
	_kingdom_opt.add_item("Regno di Solaris")
	_kingdom_opt.add_item("Impero di Kharun")
	_kingdom_opt.add_item("Santuario di Lunaris")
	vb.add_child(_kingdom_opt)

	_stats_preview_lbl = Label.new()
	MetinUITheme.style_label_shadow(_stats_preview_lbl, MetinUITheme.COL_TEXT_IVORY, 11, 2)
	vb.add_child(_stats_preview_lbl)
	_refresh_class_preview()

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)

	var confirm_btn := Button.new()
	confirm_btn.text = "Crea Personaggio"
	confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MetinUITheme.style_button(confirm_btn, MetinUITheme.COL_GOLD)
	confirm_btn.pressed.connect(_on_create_char_pressed)
	row.add_child(confirm_btn)

	var back_btn := Button.new()
	back_btn.text = "Indietro"
	MetinUITheme.style_button(back_btn, MetinUITheme.COL_BRONZE)
	back_btn.pressed.connect(func() -> void: _show_view("select"))
	row.add_child(back_btn)

func _add_field(parent: VBoxContainer, label_txt: String, default_val: String, secret: bool = false) -> LineEdit:
	var lbl := Label.new()
	lbl.text = label_txt
	MetinUITheme.style_label_shadow(lbl, MetinUITheme.COL_TEXT_IVORY, 11, 2)
	parent.add_child(lbl)
	var le := LineEdit.new()
	le.text = default_val
	le.secret = secret
	parent.add_child(le)
	return le

func _show_view(view_name: String) -> void:
	_auth_panel.visible = (view_name == "auth")
	_select_panel.visible = (view_name == "select")
	_create_panel.visible = (view_name == "create")

func _refresh_class_preview() -> void:
	if _classes_data.is_empty() or not is_instance_valid(_stats_preview_lbl):
		return
	var idx := clampi(_class_opt.selected, 0, _classes_data.size() - 1)
	var cd: Dictionary = _classes_data[idx]
	var bs: Dictionary = cd.get("baseStats", {})
	_stats_preview_lbl.text = "Statistiche Base — HP: %d | MP: %d | VIT: %d | INT: %d | STR: %d | DEX: %d" % [
		int(bs.get("baseHp", 500)),
		int(bs.get("baseMp", 200)),
		int(bs.get("vit", 10)),
		int(bs.get("intel", 10)),
		int(bs.get("str", 10)),
		int(bs.get("dex", 10))
	]

func _on_login_pressed() -> void:
	_gateway.gateway_url = _url_input.text.strip_edges()
	_status_lbl.text = "Accesso in corso..."
	_gateway.login_account(_user_input.text.strip_edges(), _pass_input.text)

func _on_register_pressed() -> void:
	_gateway.gateway_url = _url_input.text.strip_edges()
	_status_lbl.text = "Registrazione account..."
	_gateway.register_account(_email_input.text.strip_edges(), _user_input.text.strip_edges(), _pass_input.text)

func _on_auth_succeeded(account: Dictionary, _token: String) -> void:
	_offline_mode = false
	_status_lbl.text = "Benvenuto, %s! Caricamento personaggi..." % str(account.get("username", "Eroe"))
	_gateway.fetch_characters()

func _enter_offline_char_select(reason: String = "") -> void:
	_offline_mode = true
	var loaded := _load_local_characters()
	if reason != "":
		_status_lbl.text = "%s — Modalita Locale attiva: crea o scegli il tuo personaggio!" % reason
	else:
		_status_lbl.text = "Modalita Locale attiva — Seleziona o crea un personaggio!"
	_on_characters_loaded(loaded)

func _load_local_characters() -> Array:
	if not FileAccess.file_exists(LOCAL_CHARS_PATH):
		return []
	var txt := FileAccess.get_file_as_string(LOCAL_CHARS_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	return parsed if parsed is Array else []

func _save_local_characters(chars: Array) -> void:
	var f := FileAccess.open(LOCAL_CHARS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(chars, "\t"))
		f.close()

func _on_characters_loaded(chars: Array) -> void:
	_characters = chars
	_selected_char_id = ""
	for child_node in _char_list_box.get_children():
		child_node.queue_free()

	if _characters.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Nessun personaggio presente. Creane uno nuovo!"
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_char_list_box.add_child(empty_lbl)
	else:
		for ch_item in _characters:
			var ch: Dictionary = ch_item
			var cid := str(ch.get("id", ""))
			if _selected_char_id == "":
				_selected_char_id = cid
			var btn := Button.new()
			btn.text = "%s — Lv.%d %s (%s / %s)" % [
				str(ch.get("name", "Eroe")),
				int(ch.get("level", 1)),
				str(ch.get("class_id", "warrior")).capitalize(),
				str(ch.get("race_id", "hanren")).capitalize(),
				str(ch.get("kingdom", "solaris")).capitalize()
			]
			MetinUITheme.style_button(btn, MetinUITheme.COL_BRONZE)
			btn.pressed.connect(func() -> void:
				_selected_char_id = cid
				_status_lbl.text = "Selezionato: %s" % str(ch.get("name", ""))
			)
			_char_list_box.add_child(btn)

	_enter_btn.disabled = (_selected_char_id == "")
	_delete_btn.disabled = (_selected_char_id == "")
	_new_char_btn.disabled = (_characters.size() >= 4)
	_show_view("select")

func _on_create_char_pressed() -> void:
	if _races_data.is_empty() or _classes_data.is_empty():
		_on_error("Catalogo razze/classi non caricato.")
		return
	var char_name := _char_name_input.text.strip_edges()
	var name_rx := RegEx.new()
	name_rx.compile("^[a-zA-Z0-9_]{3,16}$")
	if name_rx.search(char_name) == null:
		_on_error("Nome non valido: usa 3-16 caratteri alfanumerici (lettere, numeri o _).")
		return
	var r_idx := clampi(_race_opt.selected, 0, _races_data.size() - 1)
	var c_idx := clampi(_class_opt.selected, 0, _classes_data.size() - 1)
	var kingdoms := ["solaris", "kharun", "lunaris"]
	var k_idx := clampi(_kingdom_opt.selected, 0, kingdoms.size() - 1)
	var race_id := str((_races_data[r_idx] as Dictionary).get("id", "hanren"))
	var class_id := str((_classes_data[c_idx] as Dictionary).get("id", "warrior"))

	if _offline_mode or _gateway.access_token == "":
		_offline_mode = true
		var local_chars := _load_local_characters()
		if local_chars.size() >= 4:
			_on_error("Limite massimo di 4 personaggi raggiunto.")
			return
		for existing in local_chars:
			if existing is Dictionary and str((existing as Dictionary).get("name", "")).to_lower() == char_name.to_lower():
				_on_error("Nome personaggio gia in uso.")
				return
		var new_char := {
			"id": "local_%d" % Time.get_ticks_msec(),
			"name": char_name,
			"race_id": race_id,
			"class_id": class_id,
			"kingdom": kingdoms[k_idx],
			"level": 1
		}
		local_chars.append(new_char)
		_save_local_characters(local_chars)
		_status_lbl.text = "Personaggio '%s' creato con successo!" % char_name
		_on_characters_loaded(local_chars)
		return

	_status_lbl.text = "Creazione personaggio..."
	_gateway.create_character(char_name, race_id, class_id, kingdoms[k_idx])

func _on_character_created(_character: Dictionary) -> void:
	_status_lbl.text = "Personaggio creato!"
	_gateway.fetch_characters()

func _on_delete_char_pressed() -> void:
	if _selected_char_id == "":
		return
	if _offline_mode or _gateway.access_token == "":
		var local_chars := _load_local_characters()
		var kept: Array = []
		for ch in local_chars:
			if ch is Dictionary and str((ch as Dictionary).get("id", "")) != _selected_char_id:
				kept.append(ch)
		_save_local_characters(kept)
		_status_lbl.text = "Personaggio eliminato."
		_on_characters_loaded(kept)
		return
	_status_lbl.text = "Eliminazione personaggio..."
	_gateway.delete_character(_selected_char_id)

func _on_character_deleted(_char_id: String) -> void:
	_status_lbl.text = "Personaggio eliminato."
	_gateway.fetch_characters()

func _on_enter_world_pressed() -> void:
	if _selected_char_id == "":
		return
	if _offline_mode or _gateway.access_token == "":
		OnlineSessionBridge.clear_session()
		for ch in _characters:
			if ch is Dictionary and str((ch as Dictionary).get("id", "")) == _selected_char_id:
				var kingdom := str((ch as Dictionary).get("kingdom", "solaris"))
				match kingdom:
					"kharun": WorldRegionPresets.active_region_id = "kharun_steppe"
					"lunaris": WorldRegionPresets.active_region_id = "lunaris_sanctuary"
					_: WorldRegionPresets.active_region_id = "solaris_valley"
				break
		_enter_vertical_slice_scene()
		return
	_status_lbl.text = "Richiesta ticket di ingresso zona..."
	_gateway.enter_world(_selected_char_id)

func _on_world_ticket_ready(ticket_payload: Dictionary) -> void:
	OnlineSessionBridge.set_session(_gateway.gateway_url, ticket_payload)
	_status_lbl.text = "Ticket ricevuto per %s! Caricamento mondo..." % str(ticket_payload.get("zoneId", "aetheria"))
	_enter_vertical_slice_scene()

func _enter_vertical_slice_scene() -> void:
	LoadingScreen.next_scene_path = "res://scenes/VerticalSlice.tscn"
	if ResourceLoader.exists("res://scenes/Loading.tscn"):
		get_tree().change_scene_to_file("res://scenes/Loading.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/VerticalSlice.tscn")

func _on_error(msg: String) -> void:
	# Se il Gateway REST non risponde o sulla porta 8080 gira il Zone Server, passa automaticamente alla selezione/creazione locale
	if _auth_panel.visible and (msg.find("Gateway") != -1 or msg.find("non JSON") != -1):
		_enter_offline_char_select("Gateway REST offline")
		return
	_status_lbl.text = "[ERRORE] %s" % msg
