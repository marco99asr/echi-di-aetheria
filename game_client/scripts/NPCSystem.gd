extends Node
class_name NPCSystem

# ============================================================================
# NPC SYSTEM - NPC interattivi con dialoghi AI e shop
# ============================================================================
#
# Features:
# - Dynamic NPC dialog generation
# - Shop NPCs with items
# - Quest giver NPCs
# - NPC schedules (day/night)
# - NPC reputation/faction
# - Random NPC dialog variations
#
# ============================================================================

signal npc_interacted(npc_id: String, npc_name: String)
signal dialog_started(npc_id: String, dialog_id: String)
signal dialog_ended(npc_id: String)
signal quest_given(npc_id: String, quest_id: String)
signal shop_opened(npc_id: String, shop_type: String)
signal reputation_changed(faction: String, amount: int, new_level: int)

# NPC templates
const NPC_TEMPLATES = {
	"merchant": {
		"name": "Mercante Viaggiatore",
		"title": "Commerciante",
		"appearance": {"race": "human", "gender": "male", "outfit": "merchant_robes"},
		"dialogs": {
			"greeting": ["Benvenuto nel mio negozio!", "Cosa desideri acquistare?", "Ho merci fresche oggi!"],
			"farewell": ["Torna presto!", "Buona giornata!", "Arrivederci!"],
			"idle": ["*conta monete*", "*riordina merci*", "*scrolla un libro contabile*"],
			"shop": ["Cosa ti interessa?", "Ho armi, armature e pozioni!"],
		},
		"shop_type": "general",
		"items": ["potion_hp", "potion_mp", "sword_01", "shield_01", "armor_01"],
		"faction": "merchant_guild",
		"schedule": {"wake": 6, "sleep": 22},
	},
	"blacksmith": {
		"name": "Fabbro Ferraio",
		"title": "Maestro Fabbro",
		"appearance": {"race": "dwarf", "gender": "male", "outfit": "smith_apron"},
		"dialogs": {
			"greeting": ["Allora, hai bisogno di armi?", "Le mie lame sono le migliori!", "Un altro avventuriero... cosa vuoi?"],
			"farewell": ["Torna se hai bisogno!", "Batti il ferro finché è caldo!", "Attento là fuori!"],
			"idle": ["*martella sull'incudine*", "*affila una lama*", "*scalda il metallo*"],
			"shop": ["Armi di prima qualità!", "Scegli la tua lama!"],
			"quest": ["Ho bisogno di 10 minerali di ferro!", "Qualcuno ha rubato il mio martello magico..."],
		},
		"shop_type": "weapons",
		"items": ["sword_01", "sword_02", "axe_01", "hammer_01"],
		"faction": "blacksmith_guild",
		"schedule": {"wake": 5, "sleep": 21},
		"quests": [{"id": "q_blacksmith_01", "level": 5, "repeatable": false}],
	},
	"quest_giver": {
		"name": "Saggio Errante",
		"title": "Maestro delle Missioni",
		"appearance": {"race": "elf", "gender": "female", "outfit": "sage_robes"},
		"dialogs": {
			"greeting": ["Ah, un'anima coraggiosa!", "Ho molte missioni per te!", "Sei qui per le missioni?"],
			"farewell": ["Che la luce ti guidi!", "Buona fortuna, avventuriero!", "Torna quando hai completato le missioni!"],
			"idle": ["*legge un antico tomo*", "*scrive su un pergamena*", "*studia una mappa*"],
			"quest": ["Ho una missione urgente!", "I goblin stanno infestando la foresta!", "C'è un drago nelle montagne..."],
			"quest_complete": ["Ottimo lavoro!", "Sei degno di quest'arma!", "La ricompensa è tua!"],
		},
		"shop_type": "none",
		"items": [],
		"faction": "adventurer_guild",
		"schedule": {"wake": 7, "sleep": 23},
		"quests": [
			{"id": "q_001", "level": 1, "repeatable": true},
			{"id": "q_002", "level": 5, "repeatable": false},
			{"id": "q_003", "level": 10, "repeatable": false},
			{"id": "q_004", "level": 20, "repeatable": false},
			{"id": "q_005", "level": 35, "repeatable": true},
		],
	},
	"innkeeper": {
		"name": "Locandiera",
		"title": "Padrona della Locanda",
		"appearance": {"race": "human", "gender": "female", "outfit": "innkeeper_dress"},
		"dialogs": {
			"greeting": ["Benvenuto alla locanda!", "Vuoi riposare?", "Una birra fresca?"],
			"farewell": ["Dormi bene!", "Buon riposo!", "Alla prossima!"],
			"idle": ["*pulisce un boccale*", "*sistema i tavoli*", "*canta una canzone*"],
			"rest": ["Una notte costa 50 monete.", "Le stanze sono pulite!", "Riposati, domani sarà una lunga giornata."],
		},
		"shop_type": "rest",
		"items": [],
		"faction": "neutral",
		"schedule": {"wake": 6, "sleep": 2},
	},
}

# Faction reputation levels
const FACTION_LEVELS = {
	0: {"name": "Neutrale", "min": -100, "max": 100},
	1: {"name": "Amichevole", "min": 101, "max": 500},
	2: {"name": "Alleato", "min": 501, "max": 2000},
	3: {"name": "Eroe", "min": 2001, "max": 10000},
}

const FACTION_LEVELS_NEG = {
	-1: {"name": "Ostile", "min": -500, "max": -101},
	-2: {"name": "Nemico", "min": -2000, "max": -501},
	-3: {"name": "Giurato Nemico", "min": -10000, "max": -2001},
}

var reputation: Dictionary = {}  # faction -> points
var active_dialogs: Dictionary = {}  # player_id -> dialog_state
var spawned_npcs: Dictionary = {}  # npc_id -> npc_data
var dialog_history: Array = []

func _ready() -> void:
	# Initialize reputations
	for faction in _get_all_factions():
		reputation[faction] = 0

# ==================== NPC SPAWNING ====================

func spawn_npcs_in_village(village_poi: Dictionary) -> Array:
	"""Spawna NPC in un villaggio"""
	var spawned = []
	var npc_types = village_poi.get("npcs", ["merchant", "quest_giver"])
	
	for npc_type in npc_types:
		var template = NPC_TEMPLATES.get(npc_type)
		if template:
			var npc_id = "npc_%s_%d" % [npc_type, randi()]
			var npc = template.duplicate(true)
			npc["id"] = npc_id
			npc["type"] = npc_type
			npc["is_active"] = true
			npc["schedule_check"] = 0.0
			
			spawned_npcs[npc_id] = npc
			spawned.append(npc)
	
	return spawned

# ==================== DIALOG SYSTEM ====================

func start_dialog(npc_id: String, player_id: String, context: Dictionary = {}) -> Dictionary:
	"""Avvia dialogo con NPC"""
	var npc = spawned_npcs.get(npc_id)
	if not npc:
		return {"error": "NPC non trovato"}
	
	# Check schedule
	var hour = Time.get_time_dict_from_system()["hour"]
	var schedule = npc.get("schedule", {"wake": 6, "sleep": 22})
	if hour < schedule["wake"] or hour >= schedule["sleep"]:
		return {"error": "L'NPC sta dormendo", "available": true, "wait_time": schedule["wake"] - hour if hour < schedule["wake"] else 24 - hour + schedule["wake"]}
	
	# Generate dialog based on state
	var faction = npc.get("faction", "neutral")
	var rep_level = get_reputation_level(faction)
	
	var dialog = _generate_initial_dialog(npc, player_id, context, rep_level)
	
	active_dialogs[player_id] = {
		"npc_id": npc_id,
		"state": "talking",
		"menu": "main",
		"dialog_data": dialog,
	}
	
	dialog_started.emit(npc_id, dialog.get("dialog_id", "greeting"))
	
	npc_interacted.emit(npc_id, npc["name"])
	
	return dialog

func _generate_initial_dialog(npc: Dictionary, player_id: String, context: Dictionary, rep_level: int) -> Dictionary:
	"""Genera dialogo iniziale basato su NPC type e reputation"""
	var dialogs = npc.get("dialogs", {})
	var greeting = _get_random_line(dialogs, "greeting")
	var npc_type = npc.get("type", "merchant")
	
	var options = []
	
	# Options based on NPC type
	match npc_type:
		"merchant", "blacksmith":
			options.append({"id": "shop", "text": "🛒 Sfoglia merci", "action": "open_shop"})
			options.append({"id": "talk", "text": "💬 Chiedere informazioni", "action": "talk"})
		"quest_giver":
			options.append({"id": "quests", "text": "📜 Missioni disponibili", "action": "list_quests"})
			# Check player quests
			if context.get("active_quests", []).size() > 0:
				for q in context["active_quests"]:
					if q.get("npc_id") == npc.get("id"):
						options.append({"id": "quest_progress", "text": "✅ Riportare missione: %s" % q.get("name", ""), "action": "complete_quest"})
		"innkeeper":
			options.append({"id": "rest", "text": "😴 Riposare (50 monete)", "action": "rest"})
			options.append({"id": "info", "text": "🗺️ Informazioni sulla zona", "action": "info"})
	
	options.append({"id": "farewell", "text": "👋 Saluta", "action": "end_dialog"})
	
	# Reputation-based greeting variation
	var greeting_prefix = ""
	if rep_level >= 3:
		greeting_prefix = "[Eroe] "
	elif rep_level <= -2:
		greeting_prefix = "[Nemico] "
	
	return {
		"npc_id": npc["id"],
		"npc_name": npc["name"],
		"npc_title": npc.get("title", ""),
		"dialog_id": "greeting",
		"text": greeting_prefix + greeting,
		"options": options,
		"npc_type": npc_type,
	}

func get_dialog_choice(player_id: String, choice_id: String, context: Dictionary = {}) -> Dictionary:
	"""Processa scelta nel dialogo"""
	var dialog_state = active_dialogs.get(player_id)
	if not dialog_state:
		return {"error": "Nessun dialogo attivo"}
	
	var npc = spawned_npcs.get(dialog_state["npc_id"])
	if not npc:
		return {"error": "NPC non trovato"}
	
	match choice_id:
		"shop":
			return _handle_shop_dialog(npc, player_id, context)
		"quests":
			return _handle_quest_list(npc, player_id, context)
		"quest_progress":
			return _handle_quest_complete(npc, player_id, context)
		"rest":
			return _handle_rest(npc, player_id)
		"talk":
			return _handle_talk(npc, player_id, context)
		"info":
			return _handle_info(npc, player_id)
		"farewell":
			return _handle_farewell(npc, player_id)
		_:
			return {"error": "Scelta non valida"}

func _handle_shop_dialog(npc: Dictionary, player_id: String, context: Dictionary = {}) -> Dictionary:
	"""Gestisce apertura shop"""
	var text = _get_random_line(npc.get("dialogs", {}), "shop")
	
	shop_opened.emit(npc["id"], npc.get("shop_type", "general"))
	
	return {
		"type": "shop",
		"npc_name": npc["name"],
		"text": text,
		"shop_type": npc.get("shop_type", "general"),
		"items": npc.get("items", []),
		"options": [{"id": "back", "text": "🔙 Indietro", "action": "back"}],
	}

func _handle_quest_list(npc: Dictionary, player_id: String, context: Dictionary = {}) -> Dictionary:
	"""Mostra quest disponibili"""
	var quests = npc.get("quests", [])
	var player_level = context.get("player_level", 1)
	
	var available_quests = []
	var options = []
	
	for quest in quests:
		if quest["level"] <= player_level:
			if not quest.get("repeatable", true):
				# Check if already completed
				pass
			
			available_quests.append(quest)
			options.append({
				"id": "accept_%s" % quest["id"],
				"text": "📌 %s (Lv.%d)" % [_get_quest_name(quest["id"]), quest["level"]],
				"action": "accept_quest",
				"quest_id": quest["id"],
			})
	
	if available_quests.size() == 0:
		return {
			"type": "dialog",
			"npc_name": npc["name"],
			"text": "Non ho missioni per te al momento...",
			"options": [{"id": "back", "text": "🔙 Indietro", "action": "back"}],
		}
	
	options.append({"id": "back", "text": "🔙 Indietro", "action": "back"})
	
	return {
		"type": "quest_list",
		"npc_name": npc["name"],
		"text": "Queste sono le missioni che ho per te:",
		"quests": available_quests,
		"options": options,
	}

func _handle_talk(npc: Dictionary, player_id: String, context: Dictionary = {}) -> Dictionary:
	"""Dialogo informativo random"""
	var info_dialogs = {
		"merchant": ["I prezzi sono aumentati a causa dei goblin...", "Ho sentito che nelle montagne c'è un drago!"],
		"blacksmith": ["L'acciaio migliore viene dalle montagne.", "Se trovi minerali rari, posso forgiarti armi potenti!"],
		"quest_giver": ["La foresta oscura nasconde molti segreti...", "I dungeon più pericolosi sono a est."],
		"innkeeper": ["Attenzione ai lupi mannari durante la luna piena!", "La locanda è un luogo sicuro... di solito."],
	}
	
	var npc_type = npc.get("type", "merchant")
	var info = info_dialogs.get(npc_type, ["Non ho molto da dire..."])
	var text = info[randi() % info.size()]
	
	return {
		"type": "dialog",
		"npc_name": npc["name"],
		"text": text,
		"options": [{"id": "back", "text": "🔙 Indietro", "action": "back"}, {"id": "shop", "text": "🛒 Vedi merci", "action": "view_items"}] if npc.get("shop_type") != "none" else [{"id": "back", "text": "🔙 Indietro", "action": "back"}],
	}

func _handle_quest_complete(npc: Dictionary, player_id: String, context: Dictionary = {}) -> Dictionary:
	"""Consegna quest completata"""
	var text = _get_random_line(npc.get("dialogs", {}), "quest_complete")
	
	return {
		"type": "quest_complete",
		"npc_name": npc["name"],
		"text": text,
		"rewards": {"exp": 1000, "gold": 500},
		"options": [{"id": "back", "text": "🔙 Indietro", "action": "back"}],
	}

func _handle_rest(npc: Dictionary, player_id: String) -> Dictionary:
	"""Riposa alla locanda"""
	
	return {
		"type": "rest",
		"npc_name": npc["name"],
		"text": "Trascorri la notte alla locanda. Ti senti riposato!",
		"healed_hp": 5000,
		"healed_mp": 2500,
		"cost": 50,
		"options": [{"id": "back", "text": "🔙 Indietro", "action": "back"}],
	}

func _handle_info(npc: Dictionary, player_id: String) -> Dictionary:
	"""Informazioni sulla zona"""
	var zone_info = [
		"A nord ci sono le Montagne Rocciose.",
		"A est si estende la Foresta Oscura.",
		"A sud c'è il Deserto Infuocato.",
		"A ovest troverai le Terre Gelate.",
		"Attenzione ai dungeon, sono pieni di trappole!",
	]
	
	return {
		"type": "dialog",
		"npc_name": npc["name"],
		"text": zone_info[randi() % zone_info.size()],
		"options": [{"id": "back", "text": "🔙 Indietro", "action": "back"}],
	}

func _handle_farewell(npc: Dictionary, player_id: String) -> Dictionary:
	"""Saluta e termina dialogo"""
	var text = _get_random_line(npc.get("dialogs", {}), "farewell")
	
	dialog_ended.emit(npc["id"])
	active_dialogs.erase(player_id)
	
	return {
		"type": "farewell",
		"npc_name": npc["name"],
		"text": text,
	}

# ==================== REPUTATION ====================

func add_reputation(faction: String, amount: int) -> int:
	"""Aggiunge reputation"""
	reputation[faction] = reputation.get(faction, 0) + amount
	
	var new_level = get_reputation_level(faction)
	reputation_changed.emit(faction, amount, new_level)
	
	return reputation[faction]

func get_reputation(faction: String) -> int:
	return reputation.get(faction, 0)

func get_reputation_level(faction: String) -> int:
	"""Ritorna livello reputation"""
	var points = reputation.get(faction, 0)
	
	for level in FACTION_LEVELS.keys():
		if points >= FACTION_LEVELS[level]["min"] and points <= FACTION_LEVELS[level]["max"]:
			return level
	
	for level in FACTION_LEVELS_NEG.keys():
		if points >= FACTION_LEVELS_NEG[level]["min"] and points <= FACTION_LEVELS_NEG[level]["max"]:
			return level
	
	return 0

func get_reputation_name(level: int) -> String:
	if level >= 0:
		return FACTION_LEVELS.get(level, {}).get("name", "Neutrale")
	return FACTION_LEVELS_NEG.get(level, {}).get("name", "Giurato Nemico")

# ==================== HELPERS ====================

func _get_random_line(dialogs: Dictionary, key: String) -> String:
	var lines = dialogs.get(key, ["..."])
	return lines[randi() % lines.size()]

func _get_quest_name(quest_id: String) -> String:
	var names = {
		"q_001": "Uccidi Goblin",
		"q_002": "Raccogli Cristalli",
		"q_003": "Sconfiggi il Boss",
		"q_004": "Esplora le Rovine",
		"q_005": "Aiuta il Villaggio",
		"q_blacksmith_01": "Minerali di Ferro",
	}
	return names.get(quest_id, quest_id)

func _get_all_factions() -> Array:
	var factions = []
	for template in NPC_TEMPLATES.values():
		var faction = template.get("faction", "neutral")
		if not factions.has(faction):
			factions.append(faction)
	return factions

func update_npc_schedules(delta: float) -> void:
	"""Aggiorna schedule NPC (day/night)"""
	var hour = Time.get_time_dict_from_system()["hour"]
	
	for npc_id in spawned_npcs.keys():
		var npc = spawned_npcs[npc_id]
		var schedule = npc.get("schedule", {"wake": 6, "sleep": 22})
		
		if hour >= schedule["wake"] and hour < schedule["sleep"]:
			if not npc.get("is_active", true):
				npc["is_active"] = true
		else:
			if npc.get("is_active", true):
				npc["is_active"] = false

func get_dialog_history() -> Array:
	return dialog_history

func get_all_npcs() -> Dictionary:
	return spawned_npcs