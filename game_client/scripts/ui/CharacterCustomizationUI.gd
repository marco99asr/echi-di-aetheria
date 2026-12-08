extends Control
class_name CharacterCustomizationUI

# ============================================================================
# CHARACTER CUSTOMIZATION UI - Creazione personaggio
# ============================================================================
#
# Features:
# - Selezione razza (Umano, Elfo, Nano, Demone)
# - Selezione classe (Guerriero, Mago, Ranger, Sacerdote)
# - Personalizzazione aspetto (capelli, colore pelle, genere)
# - Anteprima 3D in real-time
# - Nomi personalizzati
#
# ============================================================================

signal character_created(char_data: Dictionary)

var network: NetworkManager
var ui_enhancements
var character_model: Node3D

# Dati personaggio
var race: String = "human"
var class_name: String = "warrior"
var gender: String = "male"
var hair_style: int = 0
var hair_color: Color = Color.BLACK
var skin_color: Color = Color(0.8, 0.6, 0.4)
var character_name: String = ""

# UI References
var race_buttons: Dictionary = {}
var class_buttons: Dictionary = {}
var preview_viewport: SubViewport
var preview_rect: TextureRect
var name_input: LineEdit
var create_button: Button

func _ready() -> void:
	network = get_tree().root.get_node_or_null("NetworkManager")
	ui_enhancements = UIEnhancements
	
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Background
	var bg = ColorRect.new()
	bg.color = Color(0.05, 0.03, 0.02, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	# Main layout
	var main_hbox = HBoxContainer.new()
	main_hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_hbox.offset_left = 20
	main_hbox.offset_top = 20
	main_hbox.offset_right = -20
	main_hbox.offset_bottom = -20
	main_hbox.add_theme_constant_override("separation", 20)
	add_child(main_hbox)
	
	# Left panel - Selezioni
	var left_panel = PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(400, 0)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(left_panel as Panel)
	main_hbox.add_child(left_panel)
	
	var left_vbox = VBoxContainer.new()
	left_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left_vbox.offset_left = 15
	left_vbox.offset_top = 15
	left_vbox.offset_right = -15
	left_vbox.offset_bottom = -15
	left_vbox.add_theme_constant_override("separation", 10)
	left_panel.add_child(left_vbox)
	
	# Title
	var title = Label.new()
	title.text = "CREA IL TUO PERSONAGGIO"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	left_vbox.add_child(title)
	
	left_vbox.add_child(HSeparator.new())
	
	# Nome
	var name_label = Label.new()
	name_label.text = "Nome Personaggio"
	name_label.add_theme_font_size_override("font_size", 12)
	left_vbox.add_child(name_label)
	
	name_input = LineEdit.new()
	name_input.placeholder_text = "Il tuo nome epico..."
	name_input.custom_minimum_size = Vector2(0, 40)
	_style_input(name_input)
	left_vbox.add_child(name_input)
	
	left_vbox.add_child(HSeparator.new())
	
	# Genere
	var gender_label = Label.new()
	gender_label.text = "Genere"
	gender_label.add_theme_font_size_override("font_size", 12)
	left_vbox.add_child(gender_label)
	
	var gender_hbox = HBoxContainer.new()
	gender_hbox.add_theme_constant_override("separation", 10)
	left_vbox.add_child(gender_hbox)
	
	var male_btn = Button.new()
	male_btn.text = "♂ Maschio"
	male_btn.pressed.connect(func(): _set_gender("male"))
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(male_btn)
	gender_hbox.add_child(male_btn)
	
	var female_btn = Button.new()
	female_btn.text = "♀ Femmina"
	female_btn.pressed.connect(func(): _set_gender("female"))
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(female_btn)
	gender_hbox.add_child(female_btn)
	
	left_vbox.add_child(HSeparator.new())
	
	# Razza
	var race_label = Label.new()
	race_label.text = "Razza"
	race_label.add_theme_font_size_override("font_size", 12)
	left_vbox.add_child(race_label)
	
	var race_vbox = VBoxContainer.new()
	race_vbox.add_theme_constant_override("separation", 6)
	left_vbox.add_child(race_vbox)
	
	for r in ["human", "elf", "dwarf", "demon"]:
		var race_btn = Button.new()
		race_btn.text = _get_race_display_name(r)
		race_btn.pressed.connect(func(): _set_race(r))
		if ui_enhancements:
			ui_enhancements.apply_theme_to_button(race_btn)
		race_vbox.add_child(race_btn)
		race_buttons[r] = race_btn
	
	left_vbox.add_child(HSeparator.new())
	
	# Classe
	var class_label = Label.new()
	class_label.text = "Classe"
	class_label.add_theme_font_size_override("font_size", 12)
	left_vbox.add_child(class_label)
	
	var class_vbox = VBoxContainer.new()
	class_vbox.add_theme_constant_override("separation", 6)
	left_vbox.add_child(class_vbox)
	
	for cls in ["warrior", "mage", "ranger", "priest"]:
		var class_btn = Button.new()
		class_btn.text = _get_class_display_name(cls)
		class_btn.pressed.connect(func(): _set_class(cls))
		if ui_enhancements:
			ui_enhancements.apply_theme_to_button(class_btn)
		class_vbox.add_child(class_btn)
		class_buttons[cls] = class_btn
	
	left_vbox.add_child(HSeparator.new())
	
	# Colori
	var color_label = Label.new()
	color_label.text = "Personalizzazione"
	color_label.add_theme_font_size_override("font_size", 12)
	left_vbox.add_child(color_label)
	
	# Colore pelle
	var skin_hbox = HBoxContainer.new()
	skin_hbox.add_theme_constant_override("separation", 10)
	left_vbox.add_child(skin_hbox)
	
	var skin_label = Label.new()
	skin_label.text = "Colore pelle:"
	skin_label.custom_minimum_size = Vector2(100, 0)
	skin_hbox.add_child(skin_label)
	
	var skin_colors_hbox = HBoxContainer.new()
	skin_colors_hbox.add_theme_constant_override("separation", 5)
	skin_hbox.add_child(skin_colors_hbox)
	
	for color_name in ["light", "medium", "dark", "olive"]:
		var color_btn = ColorPickerButton.new()
		color_btn.color = _get_skin_color(color_name)
		color_btn.custom_minimum_size = Vector2(30, 30)
		color_btn.color_changed.connect(func(c): skin_color = c; _update_preview())
		skin_colors_hbox.add_child(color_btn)
	
	# Colore capelli
	var hair_hbox = HBoxContainer.new()
	hair_hbox.add_theme_constant_override("separation", 10)
	left_vbox.add_child(hair_hbox)
	
	var hair_label = Label.new()
	hair_label.text = "Colore capelli:"
	hair_label.custom_minimum_size = Vector2(100, 0)
	hair_hbox.add_child(hair_label)
	
	var hair_colors_hbox = HBoxContainer.new()
	hair_colors_hbox.add_theme_constant_override("separation", 5)
	hair_hbox.add_child(hair_colors_hbox)
	
	for color_name in ["black", "brown", "blonde", "red"]:
		var color_btn = ColorPickerButton.new()
		color_btn.color = _get_hair_color(color_name)
		color_btn.custom_minimum_size = Vector2(30, 30)
		color_btn.color_changed.connect(func(c): hair_color = c; _update_preview())
		hair_colors_hbox.add_child(color_btn)
	
	left_vbox.add_child(HSeparator.new())
	
	# Pulsante crea
	create_button = Button.new()
	create_button.text = "CREA PERSONAGGIO"
	create_button.custom_minimum_size = Vector2(0, 50)
	create_button.pressed.connect(_on_create_pressed)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(create_button, Color(0.2, 0.8, 0.2))
	left_vbox.add_child(create_button)
	
	# Right panel - Anteprima
	var right_panel = PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(500, 0)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(right_panel as Panel)
	main_hbox.add_child(right_panel)
	
	var right_vbox = VBoxContainer.new()
	right_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	right_vbox.offset_left = 15
	right_vbox.offset_top = 15
	right_vbox.offset_right = -15
	right_vbox.offset_bottom = -15
	right_panel.add_child(right_vbox)
	
	var preview_title = Label.new()
	preview_title.text = "ANTEPRIMA"
	preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_title.add_theme_font_size_override("font_size", 16)
	preview_title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	right_vbox.add_child(preview_title)
	
	# Preview 3D viewport
	preview_viewport = SubViewport.new()
	preview_viewport.size = Vector2(400, 500)
	preview_viewport.transparent_bg = true
	right_vbox.add_child(preview_viewport)
	
	# Setup camera e lighting per preview
	var camera = Camera3D.new()
	camera.position = Vector3(0, 1.5, 3.0)
	camera.look_at(Vector3(0, 1, 0), Vector3.UP)
	preview_viewport.add_child(camera)
	camera.current = true
	
	var light = DirectionalLight3D.new()
	light.position = Vector3(2, 2, 2)
	preview_viewport.add_child(light)
	
	# Texture rect per mostrare preview
	preview_rect = TextureRect.new()
	preview_rect.texture = preview_viewport.get_texture()
	preview_rect.custom_minimum_size = Vector2(400, 500)
	right_vbox.add_child(preview_rect)
	
	# Crea modello preview iniziale
	_create_preview_model()
	_update_preview()

func _create_preview_model() -> void:
	"""Crea il modello 3D per l'anteprima"""
	if character_model:
		character_model.queue_free()
	
	character_model = Node3D.new()
	preview_viewport.add_child(character_model)
	
	# Corpo (simple capsule)
	var body = MeshInstance3D.new()
	body.mesh = CapsuleMesh.new()
	body.mesh.radius = 0.3
	body.mesh.height = 2.0
	character_model.add_child(body)
	
	# Materiale corpo
	var material = StandardMaterial3D.new()
	material.albedo_color = skin_color
	body.material_override = material

func _update_preview() -> void:
	"""Aggiorna il modello preview con selezioni correnti"""
	if not character_model:
		return
	
	# Aggiorna colori
	for child in character_model.get_children():
		if child is MeshInstance3D:
			var mat = StandardMaterial3D.new()
			mat.albedo_color = skin_color
			child.material_override = mat

func _set_gender(g: String) -> void:
	gender = g
	_update_preview()

func _set_race(r: String) -> void:
	race = r
	_update_preview()

func _set_class(c: String) -> void:
	class_name = c
	_update_preview()

func _get_race_display_name(r: String) -> String:
	match r:
		"human": return "👤 Umano"
		"elf": return "🌳 Elfo"
		"dwarf": return "⛏️ Nano"
		"demon": return "👹 Demone"
		_: return r

func _get_class_display_name(c: String) -> String:
	match c:
		"warrior": return "⚔️ Guerriero"
		"mage": return "🔮 Mago"
		"ranger": return "🏹 Ranger"
		"priest": return "✨ Sacerdote"
		_: return c

func _get_skin_color(name: String) -> Color:
	match name:
		"light": return Color(0.95, 0.80, 0.70)
		"medium": return Color(0.80, 0.60, 0.40)
		"dark": return Color(0.60, 0.40, 0.25)
		"olive": return Color(0.70, 0.65, 0.50)
		_: return Color.WHITE

func _get_hair_color(name: String) -> Color:
	match name:
		"black": return Color(0.1, 0.1, 0.1)
		"brown": return Color(0.4, 0.3, 0.2)
		"blonde": return Color(0.9, 0.85, 0.5)
		"red": return Color(0.8, 0.3, 0.1)
		_: return Color.BLACK

func _style_input(input: LineEdit) -> void:
	"""Applica stile coerente agli input"""
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.07, 0.04, 0.95)
	style.border_color = Color(0.76, 0.58, 0.24)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	input.add_theme_stylebox_override("normal", style)
	input.add_theme_color_override("font_color", Color(0.98, 0.94, 0.85))

func _on_create_pressed() -> void:
	"""Crea il personaggio"""
	var name = name_input.text.strip_edges()
	
	if name.length() < 3:
		return
	
	var char_data = {
		"name": name,
		"race": race,
		"class": class_name,
		"gender": gender,
		"hair_color": hair_color,
		"skin_color": skin_color,
	}
	
	character_created.emit(char_data)
	
	# TODO: Collegare a NetworkManager per creazione personaggio
