extends Panel
class_name AdventurePanelUI
# Quest Tracker & Avventura live (S13/S14): consume ADVENTURE_STATE dal Zone Server.
# Toggle con J. Azioni: accept/turn-in quest, monta/smonta, dungeon, raid — tutte
# autoritative lato server via ADVENTURE_ACTION.

var _net: NetClient = null
var _quest_root: VBoxContainer = null
var _status_label: Label = null
var _mount_root: VBoxContainer = null
var _dungeon_label: Label = null
var _instance_btn_root: VBoxContainer = null

func bind(net: NetClient) -> void:
	_net = net
	if _net != null and not _net.adventure_state_received.is_connected(_on_adventure_state):
		_net.adventure_state_received.connect(_on_adventure_state)
	if _net != null:
		_net.send_adventure_action("STATUS")

func _ready() -> void:
	name = "AdventurePanelUI"
	add_to_group("ui_panels")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(310.0, 430.0)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	offset_left = 10.0
	offset_top = 96.0
	offset_right = 330.0
	offset_bottom = 540.0
	add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_BRONZE, MetinUITheme.COL_MAHOGANY, 6))
	_build_layout()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_J:
			visible = not visible
			if visible and _net != null:
				_net.send_adventure_action("STATUS")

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
	title.text = "Quaderno dell'Avventuriero"
	title.add_theme_color_override("font_color", MetinUITheme.COL_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)

	_status_label = Label.new()
	_status_label.text = "In attesa del server…"
	_status_label.add_theme_color_override("font_color", MetinUITheme.COL_TEXT_MUTED)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_status_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 8)
	scroll.add_child(inner)

	var quest_header := Label.new()
	quest_header.text = "— Missioni —"
	quest_header.add_theme_color_override("font_color", MetinUITheme.COL_TEXT_IVORY)
	inner.add_child(quest_header)

	_quest_root = VBoxContainer.new()
	_quest_root.add_theme_constant_override("separation", 6)
	inner.add_child(_quest_root)

	var mount_header := Label.new()
	mount_header.text = "— Cavalcature (solo terrestre) —"
	mount_header.add_theme_color_override("font_color", MetinUITheme.COL_TEXT_IVORY)
	inner.add_child(mount_header)

	_mount_root = VBoxContainer.new()
	_mount_root.add_theme_constant_override("separation", 4)
	inner.add_child(_mount_root)

	_dungeon_label = Label.new()
	_dungeon_label.text = ""
	_dungeon_label.add_theme_color_override("font_color", MetinUITheme.COL_TEXT_MUTED)
	_dungeon_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(_dungeon_label)

	_instance_btn_root = VBoxContainer.new()
	_instance_btn_root.add_theme_constant_override("separation", 4)
	inner.add_child(_instance_btn_root)
	_rebuild_instance_buttons({}, {})

	var stone_header := Label.new()
	stone_header.text = "— Pietre del Viaggio —"
	stone_header.add_theme_color_override("font_color", MetinUITheme.COL_TEXT_IVORY)
	inner.add_child(stone_header)

	var stone_root := VBoxContainer.new()
	stone_root.add_theme_constant_override("separation", 4)
	inner.add_child(stone_root)
	_build_travel_stones(stone_root)

func _build_travel_stones(container: VBoxContainer) -> void:
	var zone_id := "village_solaris_1"
	if OnlineSessionBridge.is_online and OnlineSessionBridge.zone_id != "":
		zone_id = OnlineSessionBridge.zone_id
	for raw_stone in DataManager.get_travel_stones(zone_id):
		if typeof(raw_stone) != TYPE_DICTIONARY:
			continue
		var stone: Dictionary = raw_stone
		var btn := Button.new()
		btn.text = "✦ %s" % str(stone.get("name", "Pietra"))
		btn.pressed.connect(func() -> void:
			if _net != null:
				_net.send_teleport_travel_stone(str(stone.get("id", "")))
		)
		container.add_child(btn)

func _on_adventure_state(msg: Dictionary) -> void:
	var quests: Array = msg.get("quests", []) as Array
	var mounts: Array = msg.get("mounts", []) as Array
	var dungeon_raw: Variant = msg.get("dungeon", null)
	var raid_raw: Variant = msg.get("raid", null)
	var dungeon: Dictionary = dungeon_raw if dungeon_raw is Dictionary else {}
	var raid: Dictionary = raid_raw if raid_raw is Dictionary else {}
	var server_msg := str(msg.get("message", ""))

	_status_label.text = server_msg if server_msg != "" else "Stato sincronizzato dal Zone Server."

	for child in _quest_root.get_children():
		child.queue_free()
	for quest in quests:
		_quest_root.add_child(_make_quest_row(quest as Dictionary))

	for child in _mount_root.get_children():
		child.queue_free()
	_mount_root.add_child(_make_dismount_row(msg.get("activeMountId") != null))
	for mount in mounts:
		var m := mount as Dictionary
		if bool(m.get("active", false)):
			continue
		_mount_root.add_child(_make_mount_row(m))

	var dungeon_text := "Nessun dungeon attivo."
	if not dungeon.is_empty():
		dungeon_text = "Dungeon: %s — piano %d/%d (%s)" % [
			str(dungeon.get("name", "?")),
			int(dungeon.get("currentFloor", 1)),
			(dungeon.get("floors", []) as Array).size(),
			str(dungeon.get("status", "ACTIVE"))
		]
	if not raid.is_empty():
		dungeon_text += "\nRaid: %s (%s)" % [str(raid.get("name", "?")), str(raid.get("status", "ACTIVE"))]
	_dungeon_label.text = dungeon_text
	_rebuild_instance_buttons(dungeon, raid)

func _rebuild_instance_buttons(dungeon: Dictionary, raid: Dictionary) -> void:
	for child in _instance_btn_root.get_children():
		child.queue_free()

	var dungeon_status := str(dungeon.get("status", "")) if not dungeon.is_empty() else ""
	if dungeon_status == "":
		_instance_btn_root.add_child(_make_action_btn("Entra nel Dungeon (Torre delle Anime)", "DUNGEON_CREATE"))
	elif dungeon_status == "ACTIVE":
		_instance_btn_root.add_child(_make_action_btn("Registra abbattimento (piano corrente)", "DUNGEON_KILL"))
	elif dungeon_status == "COMPLETED":
		_instance_btn_root.add_child(_make_action_btn("Ritira la cassa finale", "DUNGEON_CLAIM"))

	if raid.is_empty() or str(raid.get("status", "")) != "ACTIVE":
		_instance_btn_root.add_child(_make_action_btn("Raid: Cittadella dell'Eclissi (12G)", "RAID_CREATE"))
	else:
		var encounters: Array = raid.get("encounters", []) as Array
		for raw_enc in encounters:
			if typeof(raw_enc) != TYPE_DICTIONARY:
				continue
			var enc: Dictionary = raw_enc
			if bool(enc.get("defeated", false)):
				continue
			_instance_btn_root.add_child(_make_boss_btn("Sconfiggi: %s" % str(enc.get("name", "?")), str(enc.get("bossId", ""))))

func _make_action_btn(label_text: String, action: String) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.pressed.connect(func() -> void:
		if _net != null:
			_net.send_adventure_action(action)
	)
	return btn

func _make_boss_btn(label_text: String, boss_id: String) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.pressed.connect(func() -> void:
		if _net != null:
			_net.send_adventure_action("RAID_DEFEAT", "", "", "", boss_id)
	)
	return btn

func _make_quest_row(quest: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)

	var name_lbl := Label.new()
	var status := str(quest.get("status", "AVAILABLE"))
	name_lbl.text = "%s [%s]" % [str(quest.get("title", "?")), status]
	name_lbl.add_theme_color_override("font_color", MetinUITheme.COL_TEXT_IVORY)
	box.add_child(name_lbl)

	var progress_lbl := Label.new()
	progress_lbl.text = "%d/%d — Lv %d — +%d XP, +%d Yang" % [
		int(quest.get("progress", 0)),
		int(quest.get("requiredCount", 1)),
		int(quest.get("minLevel", 1)),
		int(quest.get("rewardXp", 0)),
		int(quest.get("rewardYang", 0))
	]
	progress_lbl.add_theme_color_override("font_color", MetinUITheme.COL_TEXT_MUTED)
	box.add_child(progress_lbl)

	var quest_id := str(quest.get("questId", ""))
	match status:
		"AVAILABLE":
			var accept_btn := Button.new()
			accept_btn.text = "Accetta"
			accept_btn.pressed.connect(func() -> void:
				if _net != null:
					_net.send_adventure_action("QUEST_ACCEPT", quest_id)
			)
			box.add_child(accept_btn)
		"READY_TO_TURN_IN":
			var turnin_btn := Button.new()
			turnin_btn.text = "Consegna"
			turnin_btn.pressed.connect(func() -> void:
				if _net != null:
					_net.send_adventure_action("QUEST_TURN_IN", quest_id)
			)
			box.add_child(turnin_btn)
	return box

func _make_mount_row(mount: Dictionary) -> Control:
	var btn := Button.new()
	btn.text = "Monta: %s (+%d%%)" % [
		str(mount.get("name", "?")),
		int(round(float(mount.get("speedBonusPct", 0.0)) * 100.0))
	]
	btn.pressed.connect(func() -> void:
		if _net != null:
			_net.send_adventure_action("MOUNT_SUMMON", "", str(mount.get("id", "")))
	)
	return btn

func _make_dismount_row(has_active_mount: bool) -> Control:
	var btn := Button.new()
	btn.text = "Smonta"
	btn.disabled = not has_active_mount
	btn.pressed.connect(func() -> void:
		if _net != null:
			_net.send_adventure_action("MOUNT_DISMOUNT")
	)
	return btn
