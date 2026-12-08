extends Node
class_name TutorialSystem

# ============================================================================
# TUTORIAL SYSTEM - Guida interattiva per nuovi giocatori
# ============================================================================
#
# Features:
# - Step-by-step tutorial
# - Interactive highlights (glow su elementi UI)
# - Progress tracking
# - Skip option
# - Context-aware tips
# - Achievement-linked tutorials
#
# ============================================================================

signal tutorial_started(tutorial_id: String, step_count: int)
signal tutorial_step(tutorial_id: String, step: int, instruction: String)
signal tutorial_completed(tutorial_id: String)
signal tutorial_skipped(tutorial_id: String)
signal tip_shown(tip_id: String, message: String)

# Tutorial definitions
const TUTORIALS = {
	"welcome": {
		"name": "Benvenuto ad AETHERIA!",
		"description": "Impara le basi del gioco",
		"required_level": 1,
		"steps": [
			{"id": "move", "instruction": "Usa WASD per muoverti", "highlight": "", "wait_for": "move", "timeout": 0},
			{"id": "camera", "instruction": "Muovi il mouse per guardarti intorno", "highlight": "", "wait_for": "camera_move", "timeout": 0},
			{"id": "quest", "instruction": "Premi L per aprire il Quest Log", "highlight": "quest_log", "wait_for": "open_quest", "timeout": 30},
			{"id": "character", "instruction": "Premi C per vedere le statistiche", "highlight": "character_panel", "wait_for": "open_character", "timeout": 30},
			{"id": "inventory", "instruction": "Premi I per aprire l'inventario", "highlight": "inventory", "wait_for": "open_inventory", "timeout": 30},
			{"id": "skills", "instruction": "Premi K per vedere le abilità", "highlight": "skillbook", "wait_for": "open_skillbook", "timeout": 30},
			{"id": "interact", "instruction": "Avvicinati a un NPC e premi N per parlare", "highlight": "npc_dialog", "wait_for": "open_npc", "timeout": 60},
			{"id": "combat", "instruction": "Trova un Goblin e attaccalo! Clicca sinistro per colpire", "highlight": "combat", "wait_for": "combat_start", "timeout": 120},
			{"id": "loot", "instruction": "Raccogli il loot dal nemico sconfitto", "highlight": "", "wait_for": "loot_pickup", "timeout": 30},
			{"id": "level_up", "instruction": "Guadagna EXP per salire di livello! Premi C per vedere i progressi", "highlight": "character_panel", "wait_for": "level_up", "timeout": 300},
			{"id": "complete", "instruction": "Ottimo! Hai completato il tutorial! Ora esplora il mondo!", "highlight": "", "wait_for": "none", "timeout": 0},
		],
		"rewards": {"exp": 500, "gold": 1000, "items": [{"item": "potion_hp", "quantity": 10, "rarity": "common"}]},
		"auto_start": true,
	},
	"combat_basics": {
		"name": "Basi del Combattimento",
		"description": "Impara a combattere come un vero guerriero",
		"required_level": 5,
		"steps": [
			{"id": "skills", "instruction": "Usa i tasti 1-9 per attivare le abilità", "highlight": "hotbar", "wait_for": "use_skill", "timeout": 30},
			{"id": "dodge", "instruction": "Premi Spazio per schivare gli attacchi", "highlight": "", "wait_for": "dodge", "timeout": 30},
			{"id": "combo", "instruction": "Colpisci 3 volte rapide per attivare un combo", "highlight": "", "wait_for": "combo", "timeout": 60},
			{"id": "block", "instruction": "Premi Q per parare", "highlight": "", "wait_for": "block", "timeout": 30},
			{"id": "heal", "instruction": "Usa le pozioni (tasto 0) per curarti", "highlight": "inventory", "wait_for": "use_potion", "timeout": 30},
		],
		"rewards": {"exp": 2000, "gold": 5000, "items": [{"item": "potion_big_hp", "quantity": 5, "rarity": "uncommon"}]},
	},
	"party_and_social": {
		"name": "Gruppo e Social",
		"description": "Gioca con gli amici!",
		"required_level": 10,
		"steps": [
			{"id": "party", "instruction": "Premi P per creare un party", "highlight": "party", "wait_for": "open_party", "timeout": 30},
			{"id": "chat", "instruction": "Premi T per parlare nella chat globale", "highlight": "chat", "wait_for": "open_chat", "timeout": 30},
			{"id": "guild", "instruction": "Premi G per vedere le gilde", "highlight": "guild", "wait_for": "open_guild", "timeout": 60},
			{"id": "trade", "instruction": "Premi X per aprire il trading", "highlight": "trading", "wait_for": "open_trade", "timeout": 60},
		],
		"rewards": {"exp": 5000, "gold": 10000},
	},
	"dungeon_prep": {
		"name": "Preparazione Dungeon",
		"description": "Preparati per le sfide più dure",
		"required_level": 20,
		"steps": [
			{"id": "equip", "instruction": "Premi E per equipaggiare armi migliori", "highlight": "equipment", "wait_for": "open_equipment", "timeout": 30},
			{"id": "market", "instruction": "Premi Y per comprare equipaggiamento al mercato", "highlight": "market", "wait_for": "open_market", "timeout": 60},
			{"id": "raid", "instruction": "Premi O per vedere i raid disponibili", "highlight": "raid", "wait_for": "open_raid", "timeout": 30},
			{"id": "daily", "instruction": "Premi J per accettare missioni giornaliere", "highlight": "daily_orders", "wait_for": "open_daily", "timeout": 30},
		],
		"rewards": {"exp": 10000, "gold": 25000, "items": [{"item": "crystal_blue", "quantity": 5, "rarity": "rare"}]},
	},
}

var active_tutorial: Dictionary = {}
var current_step: int = 0
var completed_tutorials: Array = []
var tips_queue: Array = []
var tutorial_active: bool = false
var tutorial_overlay: Control = null
var highlight_node: Control = null

func _ready() -> void:
	_create_tutorial_overlay()

func _create_tutorial_overlay() -> void:
	"""Crea overlay tutorial (sempre presente, nascosto)"""
	tutorial_overlay = Control.new()
	tutorial_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	tutorial_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tutorial_overlay.visible = false
	add_child(tutorial_overlay)

# ==================== TUTORIAL FLOW ====================

func start_tutorial(tutorial_id: String, auto: bool = false) -> void:
	"""Avvia tutorial"""
	if tutorial_active or not TUTORIALS.has(tutorial_id):
		return
	
	if completed_tutorials.has(tutorial_id):
		return
	
	var tutorial = TUTORIALS[tutorial_id]
	active_tutorial = tutorial
	current_step = 0
	tutorial_active = true
	
	tutorial_overlay.visible = true
	tutorial_started.emit(tutorial_id, tutorial["steps"].size())
	
	_show_step(0)

func _show_step(step_index: int) -> void:
	"""Mostra step corrente"""
	if step_index >= active_tutorial["steps"].size():
		_complete_tutorial()
		return
	
	current_step = step_index
	var step = active_tutorial["steps"][step_index]
	
	_show_instruction(step["instruction"])
	_highlight_element(step.get("highlight", ""))
	
	tutorial_step.emit(active_tutorial["name"], step_index, step["instruction"])
	
	# Auto-advance for steps without wait condition
	if step.get("wait_for", "") == "none" or step.get("wait_for", "") == "":
		await get_tree().create_timer(3.0).timeout
		_advance_step()

func _advance_step() -> void:
	"""Vai allo step successivo"""
	_show_step(current_step + 1)

func _complete_tutorial() -> void:
	"""Completa tutorial"""
	if not active_tutorial:
		return
	
	var tutorial_id = _get_current_tutorial_id()
	completed_tutorials.append(tutorial_id)
	tutorial_active = false
	tutorial_overlay.visible = false
	
	_clear_highlight()
	
	tutorial_completed.emit(tutorial_id)
	
	# Distribute rewards
	var rewards = active_tutorial.get("rewards", {})
	if rewards:
		_distribute_rewards(rewards)
	
	active_tutorial = {}

func skip_tutorial() -> void:
	"""Salta tutorial"""
	if not tutorial_active:
		return
	
	var tutorial_id = _get_current_tutorial_id()
	tutorial_active = false
	tutorial_overlay.visible = false
	_clear_highlight()
	
	tutorial_skipped.emit(tutorial_id)
	active_tutorial = {}

# ==================== UI ELEMENTS ====================

func _show_instruction(text: String) -> void:
	"""Mostra istruzione tutorial"""
	# Clear previous
	for child in tutorial_overlay.get_children():
		child.queue_free()
	
	# Instruction panel (bottom center)
	var panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_CENTER)
	panel.offset_bottom = -100
	panel.custom_minimum_size = Vector2(600, 80)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.06, 0.04, 0.95)
	style.border_color = Color(1.0, 0.84, 0.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)
	
	var label = Label.new()
	label.text = "📖 " + text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)
	
	# Skip button
	var skip_btn = Button.new()
	skip_btn.text = "Salta Tutorial"
	skip_btn.pressed.connect(skip_tutorial)
	skip_btn.position = Vector2(panel.size.x - 100, 0)
	panel.add_child(skip_btn)
	
	tutorial_overlay.add_child(panel)

func _highlight_element(element_name: String) -> void:
	"""Evidenzia elemento UI con glow"""
	_clear_highlight()
	
	if element_name.is_empty():
		return
	
	# Find element in UIManager
	var ui_mgr = get_tree().root.get_node_or_null("UIManager")
	if not ui_mgr:
		return
	
	var ui = ui_mgr.get_ui_system(element_name)
	if ui:
		highlight_node = ui
		# Add glow effect
		var tween = create_tween().set_loops()
		tween.tween_property(ui, "modulate:a", 0.7, 0.5)
		tween.tween_property(ui, "modulate:a", 1.0, 0.5)

func _clear_highlight() -> void:
	"""Rimuovi highlight"""
	if highlight_node:
		highlight_node.modulate.a = 1.0
		highlight_node = null

# ==================== EVENT LISTENERS ====================

func on_action(action: String) -> void:
	"""Chiamato quando il giocatore fa un'azione"""
	if not tutorial_active:
		return
	
	var step = active_tutorial["steps"][current_step]
	var expected = step.get("wait_for", "")
	
	if expected == action:
		_advance_step()

func on_move() -> void:
	on_action("move")

func on_camera_move() -> void:
	on_action("camera_move")

func on_open_ui(ui_name: String) -> void:
	on_action("open_" + ui_name)

func on_combat_start() -> void:
	on_action("combat_start")

func on_loot_pickup() -> void:
	on_action("loot_pickup")

func on_level_up() -> void:
	on_action("level_up")

func on_use_skill() -> void:
	on_action("use_skill")

func on_dodge() -> void:
	on_action("dodge")

func on_combo() -> void:
	on_action("combo")

func on_block() -> void:
	on_action("block")

func on_use_potion() -> void:
	on_action("use_potion")

# ==================== TIPS ====================

func show_contextual_tip(tip_id: String, message: String, duration: float = 5.0) -> void:
	"""Mostra consiglio contestuale"""
	tip_shown.emit(tip_id, message)
	
	# Show tip in notification area
	var notification = UIEnhancements
	if notification:
		notification.show_notification(message, "info", duration)

func show_loading_tip() -> void:
	"""Mostra consiglio durante loading"""
	var tips = [
		"Ricorda di equipaggiare le armi migliori (E)!",
		"Le missioni giornaliere danno EXP bonus!",
		"Unisciti a una gilda per bonus sociali!",
		"I cristalli si trovano nelle Metin Stones!",
		"Usa le pozioni per sopravvivere in dungeon!",
		"Il party condivide EXP e loot!",
		"Premi M per vedere la mappa del mondo!",
		"Ogni classe ha 4 abilità uniche!",
	]
	show_contextual_tip("loading", tips[randi() % tips.size()], 4.0)

# ==================== HELPERS ====================

func _distribute_rewards(rewards: Dictionary) -> void:
	"""Distribuisce ricompense tutorial"""
	print("✅ Tutorial rewards: %d EXP, %d Gold" % [rewards.get("exp", 0), rewards.get("gold", 0)])

func _get_current_tutorial_id() -> String:
	for id in TUTORIALS.keys():
		if TUTORIALS[id] == active_tutorial:
			return id
	return ""

func is_tutorial_active() -> bool:
	return tutorial_active

func get_completed_tutorials() -> Array:
	return completed_tutorials

func get_tutorial_progress(tutorial_id: String) -> Dictionary:
	if TUTORIALS.has(tutorial_id):
		var tutorial = TUTORIALS[tutorial_id]
		var completed = completed_tutorials.has(tutorial_id)
		return {
			"completed": completed,
			"total_steps": tutorial["steps"].size(),
			"current_step": current_step if tutorial_active else (tutorial["steps"].size() if completed else 0),
		}
	return {}

func check_auto_start_tutorials(player_level: int) -> void:
	"""Avvia automaticamente tutorial non completati"""
	for tutorial_id in TUTORIALS.keys():
		var tutorial = TUTORIALS[tutorial_id]
		if tutorial.get("auto_start", false) and not completed_tutorials.has(tutorial_id):
			if player_level >= tutorial["required_level"]:
				start_tutorial(tutorial_id)