extends "res://src/world/VillagePrototypeWorld.gd"
# S1-Q03 — Script root della scena di ingresso (contratto S1.3).
# Monta i tre campi di caccia di Solaris (S1.1) dentro il lifecycle ereditato:
# - Solaris (anche avvio offline): UNA sola istanza di SolarisHuntCamps.tscn
#   come figlio diretto del mondo; marker e CampVisual grounded al terreno
#   preservando gli offset orizzontali autoriale di Antigravity.
# - Altre zone: comportamento ereditato (super._build_hunt_camps).
# Fallback sicuro: se la scena di Antigravity non è committata/caricabile,
# il mount viene saltato senza errori (regola CONTRACTS §3).
# I mob online restano guidati via AOI (nessuno spawn locale introdotto).

const SOLARIS_ZONE_ID := "village_solaris_1"
const HUNT_CAMPS_SCENE_PATH := "res://scenes/solaris/SolarisHuntCamps.tscn"
const HUNT_CAMPS_NODE_NAME := "SolarisHuntCamps"
const CAMP_VISUAL_NAME := "CampVisual"

func _build_hunt_camps() -> void:
	if _active_zone_id() != SOLARIS_ZONE_ID:
		super._build_hunt_camps()
		return
	_mount_solaris_hunt_camps()

func _mount_solaris_hunt_camps() -> void:
	# Fallback sicuro: scena visuale non ancora consegnata da Antigravity.
	if not ResourceLoader.exists(HUNT_CAMPS_SCENE_PATH):
		push_warning("[SolarisWorld] %s non disponibile: mount campi saltato." % HUNT_CAMPS_SCENE_PATH)
		return
	var packed := load(HUNT_CAMPS_SCENE_PATH) as PackedScene
	if packed == null:
		push_warning("[SolarisWorld] Impossibile caricare %s." % HUNT_CAMPS_SCENE_PATH)
		return

	# Una sola istanza come figlio diretto del mondo (contratto S1.3).
	var existing := get_node_or_null(HUNT_CAMPS_NODE_NAME)
	if existing != null:
		existing.queue_free()
	var camps := packed.instantiate() as Node3D
	if camps == null:
		return
	camps.name = HUNT_CAMPS_NODE_NAME
	add_child(camps)

	# Grounding: marker e CampVisual alla quota del terreno sulla loro
	# posizione globale X/Z, preservando gli offset orizzontali.
	_ground_camps_tree(camps)

func _ground_camps_tree(camps: Node3D) -> void:
	for marker in camps.get_children():
		if not (marker is Node3D):
			continue
		var marker3d := marker as Node3D
		_ground_node_to_terrain(marker3d)
		for visual in marker3d.get_children():
			if not (visual is Node3D):
				continue
			var visual3d := visual as Node3D
			if visual3d.name == CAMP_VISUAL_NAME:
				_ground_node_to_terrain(visual3d)

func _ground_node_to_terrain(node: Node3D) -> void:
	var gp := node.global_position
	node.global_position = Vector3(gp.x, ProceduralTerrain.get_height_at(gp.x, gp.z), gp.z)
