extends Control
class_name ChatBarUI
# Online chat bar: message log + input line with channel cycling.
# ENTER focuses the input, ESCAPE releases it. Channels: ZONE/KINGDOM/PARTY/WHISPER.

const CHANNEL_ORDER := ["ZONE", "KINGDOM", "PARTY", "WHISPER"]
const CHANNEL_LABELS := {
	"ZONE": "Zona",
	"KINGDOM": "Regno",
	"PARTY": "Party",
	"WHISPER": "Sussurro"
}
const MAX_LOG_LINES := 60

var _net: NetClient = null
var _channel_idx: int = 0
var _log: RichTextLabel = null
var _input: LineEdit = null
var _channel_btn: Button = null

func bind(net: NetClient) -> void:
	_net = net
	if _net != null and not _net.chat_message_received.is_connected(_on_chat_message):
		_net.chat_message_received.connect(_on_chat_message)

func _ready() -> void:
	name = "ChatBarUI"
	add_to_group("ui_panels")
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = 10.0
	offset_top = -230.0
	offset_right = 430.0
	offset_bottom = -10.0

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 4)
	add_child(vbox)

	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.fit_content = true
	_log.custom_minimum_size = Vector2(420.0, 170.0)
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var log_style := StyleBoxFlat.new()
	log_style.bg_color = Color(0.03, 0.02, 0.02, 0.45)
	log_style.content_margin_left = 8.0
	log_style.content_margin_right = 8.0
	log_style.content_margin_top = 6.0
	log_style.content_margin_bottom = 6.0
	_log.add_theme_stylebox_override("normal", log_style)
	vbox.add_child(_log)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	vbox.add_child(row)

	_channel_btn = Button.new()
	_channel_btn.text = "Zona"
	_channel_btn.focus_mode = Control.FOCUS_NONE
	_channel_btn.tooltip_text = "Clicca per cambiare canale"
	_channel_btn.pressed.connect(_cycle_channel)
	row.add_child(_channel_btn)

	_input = LineEdit.new()
	_input.placeholder_text = "Premi INVIO per chattare…"
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.max_length = 500
	_input.text_submitted.connect(_on_text_submitted)
	row.add_child(_input)

func _cycle_channel() -> void:
	_channel_idx = (_channel_idx + 1) % CHANNEL_ORDER.size()
	_channel_btn.text = str(CHANNEL_LABELS.get(_current_channel(), _current_channel()))

func _current_channel() -> String:
	return CHANNEL_ORDER[_channel_idx]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if _input != null and not _input.has_focus():
				_input.grab_focus()
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			if _input != null and _input.has_focus():
				_input.release_focus()
				get_viewport().set_input_as_handled()

func _on_text_submitted(text: String) -> void:
	var trimmed := text.strip_edges()
	if trimmed == "":
		return
	if _net != null:
		_net.send_chat(_current_channel(), trimmed)
	_input.text = ""

func _on_chat_message(payload: Dictionary) -> void:
	if _log == null:
		return
	var ch := str(payload.get("channel", "ZONE"))
	var sender := str(payload.get("senderName", "?"))
	var txt := str(payload.get("text", ""))
	var color := "#F0E6CC"
	match ch:
		"KINGDOM":
			color = "#7FD4FF"
		"PARTY":
			color = "#9EE08A"
		"WHISPER":
			color = "#E6A0C8"
		"SYSTEM":
			color = "#F2C14E"
	_log.append_text("[color=#B8A888][%s][/color] [color=%s]%s:[/color] [color=%s]%s[/color]\n" % [
		str(CHANNEL_LABELS.get(ch, ch)), color, sender, color, txt
	])
	# Trim del log per non crescere all'infinito
	var total_lines := _log.get_line_count()
	if total_lines > MAX_LOG_LINES:
		_log.scroll_to_line(maxi(0, total_lines - MAX_LOG_LINES))
