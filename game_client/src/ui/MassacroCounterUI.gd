extends Control
class_name MassacroCounterUI
# Contatore Massacro (GDD cap. 02 §3.7): killstreak locale con finestra da 6 secondi.
# Mostra "MASSACRO xN" quando la catena raggiunge 3+ abbattimenti consecutivi.

const STREAK_WINDOW_SEC := 6.0
const MIN_STREAK_TO_SHOW := 3

var _net: NetClient = null
var _killstreak: int = 0
var _streak_timer: float = 0.0
var _label: Label = null

func bind(net: NetClient) -> void:
	_net = net
	if _net != null and not _net.entity_died.is_connected(_on_entity_died_track):
		_net.entity_died.connect(_on_entity_died_track)

func _ready() -> void:
	name = "MassacroCounterUI"
	add_to_group("ui_panels")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -90.0
	offset_right = 90.0
	offset_top = 120.0
	offset_bottom = 152.0

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.15))
	_label.visible = false
	add_child(_label)

func _process(delta: float) -> void:
	if _streak_timer > 0.0:
		_streak_timer -= delta
		if _streak_timer <= 0.0 and _killstreak > 0:
			_killstreak = 0
			_refresh()

func _on_entity_died_track(payload: Dictionary) -> void:
	if _net == null or str(payload.get("killerId", "")) != _net.local_entity_id:
		return
	_killstreak += 1
	_streak_timer = STREAK_WINDOW_SEC
	_refresh()

func _refresh() -> void:
	if _label == null:
		return
	if _killstreak >= MIN_STREAK_TO_SHOW:
		_label.visible = true
		_label.text = "MASSACRO x%d" % _killstreak
	else:
		_label.visible = false
