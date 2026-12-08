extends Panel
class_name NpcDialogueUI
# NPC dialogue window driven by the data-driven dialogueNodes in npcs.json (S13).
# Nodes hold <= 300 chars of text; options navigate by nextId, empty options close.

signal closed

const MAX_DIALOGUE_W := 460.0

var _npc_name: Label = null
var _npc_text: Label = null
var _options_box: VBoxContainer = null
var _current_npc: Dictionary = {}
var _current_node_id: String = ""

func _ready() -> void:
	name = "NpcDialogueUI"
	add_to_group("ui_panels")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(MAX_DIALOGUE_W, 190.0)
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -MAX_DIALOGUE_W / 2.0
	offset_right = MAX_DIALOGUE_W / 2.0
	offset_top = -250.0
	offset_bottom = -60.0
	add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_BRONZE, MetinUITheme.COL_MAHOGANY, 6))
	_build_layout()

func _build_layout() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 14.0
	root.offset_top = 10.0
	root.offset_right = -14.0
	root.offset_bottom = -10.0
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	_npc_name = Label.new()
	_npc_name.add_theme_color_override("font_color", MetinUITheme.COL_GOLD)
	_npc_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_npc_name)

	_npc_text = Label.new()
	_npc_text.add_theme_color_override("font_color", MetinUITheme.COL_TEXT_IVORY)
	_npc_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_npc_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_npc_text)

	_options_box = VBoxContainer.new()
	_options_box.add_theme_constant_override("separation", 4)
	root.add_child(_options_box)

func open_dialogue(npc: Dictionary) -> void:
	_current_npc = npc
	_npc_name.text = str(npc.get("name", "Sconosciuto"))
	var nodes: Array = npc.get("dialogueNodes", []) as Array
	var start_id := ""
	for node in nodes:
		if typeof(node) == TYPE_DICTIONARY:
			start_id = str((node as Dictionary).get("id", ""))
			break
	_show_node(start_id)
	visible = true

func _show_node(node_id: String) -> void:
	_current_node_id = node_id
	var nodes: Array = _current_npc.get("dialogueNodes", []) as Array
	var dialogue_node: Dictionary = {}
	for raw in nodes:
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("id", "")) == node_id:
			dialogue_node = raw as Dictionary
			break

	if dialogue_node.is_empty():
		close_dialogue()
		return

	_npc_text.text = str(dialogue_node.get("text", ""))

	for child in _options_box.get_children():
		child.queue_free()

	var options: Array = dialogue_node.get("options", []) as Array
	if options.is_empty():
		var close_btn := Button.new()
		close_btn.text = "Chiudi"
		close_btn.pressed.connect(close_dialogue)
		_options_box.add_child(close_btn)
		return

	for raw_opt in options:
		if typeof(raw_opt) != TYPE_DICTIONARY:
			continue
		var opt := raw_opt as Dictionary
		var btn := Button.new()
		btn.text = str(opt.get("label", "…"))
		var next_id := str(opt.get("nextId", ""))
		btn.pressed.connect(func() -> void:
			_show_node(next_id)
		)
		_options_box.add_child(btn)

func close_dialogue() -> void:
	visible = false
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			close_dialogue()
			get_viewport().set_input_as_handled()
