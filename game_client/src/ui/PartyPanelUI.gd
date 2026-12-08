extends Panel
class_name PartyPanelUI
# Party panel (S09 systems live): create/leave a party and watch members.
# Toggle with P. Server-authoritative via PARTY_ACTION / PARTY_UPDATE.

var _net: NetClient = null
var _members_label: Label = null
var _btn_create: Button = null
var _btn_leave: Button = null

func bind(net: NetClient) -> void:
	_net = net
	if _net != null and not _net.party_updated.is_connected(_on_party_update):
		_net.party_updated.connect(_on_party_update)

func _ready() -> void:
	name = "PartyPanelUI"
	add_to_group("ui_panels")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(240.0, 220.0)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_right = -10.0
	offset_left = offset_right - 240.0
	offset_top = 300.0
	offset_bottom = offset_top + 220.0
	add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_BRONZE, MetinUITheme.COL_MAHOGANY, 6))
	_build_layout()

func _build_layout() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 10.0
	root.offset_top = 8.0
	root.offset_right = -10.0
	root.offset_bottom = -8.0
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	var title := Label.new()
	title.text = "Party"
	title.add_theme_color_override("font_color", MetinUITheme.COL_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)

	_members_label = Label.new()
	_members_label.text = "Nessun party. Creane uno o attendi un invito."
	_members_label.add_theme_color_override("font_color", MetinUITheme.COL_TEXT_MUTED)
	_members_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_members_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_members_label)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	root.add_child(btn_row)

	_btn_create = Button.new()
	_btn_create.text = "Crea Party"
	_btn_create.pressed.connect(func() -> void:
		if _net != null:
			_net.send_party_action("CREATE")
	)
	btn_row.add_child(_btn_create)

	_btn_leave = Button.new()
	_btn_leave.text = "Esci"
	_btn_leave.disabled = true
	_btn_leave.pressed.connect(func() -> void:
		if _net != null:
			_net.send_party_action("LEAVE")
	)
	btn_row.add_child(_btn_leave)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_P:
			visible = not visible

func _on_party_update(payload: Dictionary) -> void:
	var party_id: String = str(payload.get("partyId", "") or "")
	var members: Array = payload.get("members", []) as Array
	if party_id == "" or members.is_empty():
		_members_label.text = "Nessun party. Crea un party o attendi un invito."
		_btn_leave.disabled = true
		return
	_btn_leave.disabled = false
	var lines: Array[String] = []
	for raw_member in members:
		if typeof(raw_member) != TYPE_DICTIONARY:
			continue
		var m: Dictionary = raw_member
		lines.append("%s — Lv.%d (%d/%d HP)" % [
			str(m.get("name", "?")),
			int(m.get("level", 1)),
			int(m.get("hp", 0)),
			int(m.get("maxHp", 0))
		])
	_members_label.text = "\n".join(lines)
