extends Control
class_name CharacterPanelUI

# ============================================================================
# CHARACTER PANEL UI - Statistiche e equipaggiamento
# ============================================================================
# Hotkey: C
# Mostra: Livello, Statistiche, Equipaggiamento (Paperdoll), Confronto
# ============================================================================

signal stat_allocated(stat_name: String, points: int)
signal equipment_compared(item_id: int)

@export var hotkey: String = "C"
@export var default_position: Vector2 = Vector2(100, 100)
@export var default_size: Vector2 = Vector2(500, 700)

var ui_enhancements
var network: NetworkManager
var is_visible_state := false

var char_panel: Panel
var stat_tree: TabContainer
var paperdoll_panel: Panel
var stat_allocate_panel: Panel

# Dati correnti
var character_data: Dictionary = {}
var available_stat_points: int = 0
var stat_allocations: Dictionary = {  # stat_name -> points_to_allocate
	"strength": 0,
	"dexterity": 0,
	"vitality": 0,
	"intelligence": 0,
	"wisdom": 0,
}

func _ready() -> void:
	ui_enhancements = UIEnhancements
	network = get_tree().root.get_node_or_null("NetworkManager")
	
	_build_ui()
	
	Input.action_just_pressed.connect(_on_input_action)

func _on_input_action(action: String) -> void:
	if action.to_lower() == hotkey.to_lower():
		toggle_visibility()

func toggle_visibility() -> void:
	is_visible_state = !is_visible_state
	if is_visible_state:
		char_panel.visible = true
		if ui_enhancements:
			ui_enhancements.animate_panel_open(char_panel)
		_refresh_character_data()
	else:
		if ui_enhancements:
			ui_enhancements.animate_panel_close(char_panel)
		else:
			char_panel.visible = false

func _build_ui() -> void:
	char_panel = Panel.new()
	char_panel.name = "CharacterPanel"
	char_panel.custom_minimum_size = default_size
	char_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	char_panel.offset_left = default_position.x
	char_panel.offset_top = default_position.y
	char_panel.offset_right = default_position.x + default_size.x
	char_panel.offset_bottom = default_position.y + default_size.y
	char_panel.visible = false
	add_child(char_panel)
	
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(char_panel)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 12
	vbox.offset_top = 12
	vbox.offset_right = -12
	vbox.offset_bottom = -12
	vbox.add_theme_constant_override("separation", 10)
	char_panel.add_child(vbox)
	
	# Titolo
	var title = Label.new()
	title.text = "STATISTICHE PERSONAGGIO"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	vbox.add_child(title)
	
	# Divisore
	vbox.add_child(HSeparator.new())
	
	# HBox: Info base + Paperdoll
	var info_hbox = HBoxContainer.new()
	info_hbox.add_theme_constant_override("separation", 15)
	vbox.add_child(info_hbox)
	
	# Panel sinistra: Info base
	var base_info_vbox = VBoxContainer.new()
	base_info_vbox.custom_minimum_size = Vector2(150, 0)
	info_hbox.add_child(base_info_vbox)
	
	_build_base_stats_section(base_info_vbox)
	
	# Panel destra: Paperdoll
	paperdoll_panel = Panel.new()
	paperdoll_panel.custom_minimum_size = Vector2(150, 250)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(paperdoll_panel, Color(0.5, 0.3, 0.1))
	info_hbox.add_child(paperdoll_panel)
	
	var paperdoll_label = Label.new()
	paperdoll_label.text = "[WIP] Paperdoll 3D"
	paperdoll_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	paperdoll_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	paperdoll_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	paperdoll_panel.add_child(paperdoll_label)
	
	# Tab container: Statistiche / Allocazione punti
	stat_tree = TabContainer.new()
	stat_tree.custom_minimum_size = Vector2(0, 300)
	vbox.add_child(stat_tree)
	
	var stats_tab = VBoxContainer.new()
	stats_tab.name = "Statistiche Base"
	stat_tree.add_child(stats_tab)
	_build_stats_tab(stats_tab)
	
	stat_allocate_panel = VBoxContainer.new()
	stat_allocate_panel.name = "Allocazione Punti"
	stat_tree.add_child(stat_allocate_panel)
	_build_stat_allocation_tab()

func _build_base_stats_section(container: VBoxContainer) -> void:
	"""Sezione info base carattere (nome, livello, exp, classe, etc.)"""
	
	var level_label = Label.new()
	level_label.text = "[b]Livello:[/b] 1"
	level_label.bbcode_enabled = true
	level_label.add_theme_font_size_override("font_size", 12)
	container.add_child(level_label)
	
	var exp_label = Label.new()
	exp_label.text = "[b]EXP:[/b] 0/100"
	exp_label.bbcode_enabled = true
	exp_label.add_theme_font_size_override("font_size", 11)
	container.add_child(exp_label)
	
	var class_label = Label.new()
	class_label.text = "[b]Classe:[/b] Guerriero"
	class_label.bbcode_enabled = true
	class_label.add_theme_font_size_override("font_size", 11)
	container.add_child(class_label)
	
	var race_label = Label.new()
	race_label.text = "[b]Razza:[/b] Umano"
	race_label.bbcode_enabled = true
	race_label.add_theme_font_size_override("font_size", 11)
	container.add_child(race_label)
	
	# Statistiche primarie in mini view
	for stat_name in ["STR", "DEX", "VIT", "INT", "WIS"]:
		var stat_label = Label.new()
		stat_label.text = "[color=gold]%s: 10[/color]" % stat_name
		stat_label.bbcode_enabled = true
		stat_label.add_theme_font_size_override("font_size", 10)
		container.add_child(stat_label)

func _build_stats_tab(container: VBoxContainer) -> void:
	"""Tab che mostra tutte le statistiche dettagliate"""
	
	var scroll = ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 10
	scroll.offset_top = 10
	scroll.offset_right = -10
	scroll.offset_bottom = -10
	container.add_child(scroll)
	
	var stats_vbox = VBoxContainer.new()
	scroll.add_child(stats_vbox)
	
	var stat_groups = {
		"Danni": ["Attacco Fisico", "Attacco Magico", "Penetrazione"],
		"Difesa": ["Armatura", "Riduzione Magica", "Schivata"],
		"Vitalità": ["HP", "MP", "Rigenerazione"],
		"Altro": ["Velocità di Movimento", "Velocità di Attacco", "Probabilità Critico"],
	}
	
	for group_name: String in stat_groups.keys():
		var group_label = Label.new()
		group_label.text = "[b]%s[/b]" % group_name
		group_label.bbcode_enabled = true
		group_label.add_theme_font_size_override("font_size", 12)
		group_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
		stats_vbox.add_child(group_label)
		
		for stat: String in stat_groups[group_name]:
			var stat_line = Label.new()
			stat_line.text = "%s: 100" % stat
			stat_line.add_theme_font_size_override("font_size", 11)
			stat_line.add_theme_color_override("font_color", Color(0.95, 0.90, 0.80))
			stats_vbox.add_child(stat_line)
		
		stats_vbox.add_child(HSeparator.new())

func _build_stat_allocation_tab() -> void:
	"""Tab per allocare punti abilità"""
	
	var info_label = Label.new()
	info_label.text = "[color=gold]Punti disponibili: 0[/color]"
	info_label.bbcode_enabled = true
	info_label.add_theme_font_size_override("font_size", 12)
	stat_allocate_panel.add_child(info_label)
	
	stat_allocate_panel.add_child(HSeparator.new())
	
	var stats = ["Forza", "Destrezza", "Vitalità", "Intelligenza", "Saggezza"]
	
	for stat_name in stats:
		var hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		hbox.custom_minimum_size = Vector2(0, 40)
		stat_allocate_panel.add_child(hbox)
		
		var label = Label.new()
		label.text = stat_name
		label.custom_minimum_size = Vector2(100, 0)
		label.add_theme_font_size_override("font_size", 11)
		hbox.add_child(label)
		
		var minus_btn = Button.new()
		minus_btn.text = "−"
		minus_btn.custom_minimum_size = Vector2(32, 32)
		minus_btn.pressed.connect(func(): _adjust_stat_allocation(stat_name, -1))
		if ui_enhancements:
			ui_enhancements.apply_theme_to_button(minus_btn)
		hbox.add_child(minus_btn)
		
		var value_label = Label.new()
		value_label.text = "0"
		value_label.custom_minimum_size = Vector2(40, 0)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hbox.add_child(value_label)
		
		var plus_btn = Button.new()
		plus_btn.text = "+"
		plus_btn.custom_minimum_size = Vector2(32, 32)
		plus_btn.pressed.connect(func(): _adjust_stat_allocation(stat_name, 1))
		if ui_enhancements:
			ui_enhancements.apply_theme_to_button(plus_btn)
		hbox.add_child(plus_btn)
	
	# Bottone conferma
	stat_allocate_panel.add_child(HSeparator.new())
	var confirm_btn = Button.new()
	confirm_btn.text = "CONFERMA ALLOCAZIONE"
	confirm_btn.pressed.connect(_on_confirm_stat_allocation)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(confirm_btn, Color(0.2, 0.8, 0.2))
	stat_allocate_panel.add_child(confirm_btn)

func _adjust_stat_allocation(stat_name: String, delta: int) -> void:
	"""Aggiusta l'allocazione di un singolo stat"""
	var current = stat_allocations.get(stat_name, 0)
	stat_allocations[stat_name] = max(0, current + delta)
	print("Allocazione aggiornata: %s = %d" % [stat_name, stat_allocations[stat_name]])

func _on_confirm_stat_allocation() -> void:
	"""Invia l'allocazione al server"""
	# TODO: POST /character/allocate-stats con i dati
	for stat_name: String in stat_allocations.keys():
		if stat_allocations[stat_name] > 0:
			stat_allocated.emit(stat_name, stat_allocations[stat_name])
	
	if ui_enhancements:
		ui_enhancements.show_notification("Statistiche allocate!", "success")

func _refresh_character_data() -> void:
	"""Aggiorna i dati del personaggio dal server"""
	# TODO: GET /character/stats
	print("Ricaricamento dati personaggio...")
