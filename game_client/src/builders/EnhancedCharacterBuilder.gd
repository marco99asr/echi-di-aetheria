extends Node3D
class_name EnhancedCharacterBuilder

# ============================================================================
# ENHANCED CHARACTER BUILDER - Creazione modelli personaggi migliorata
# ============================================================================
#
# Costruisce personaggi parametrici con:
# - Razza + Classe + Genere
# - Armature equipaggiabili
# - Armi visualizzabili
# - Animazioni base
# - Effetti di classe
#
# ============================================================================

const RACES = {
	"human": {
		"scale": 1.0,
		"color": Color(0.8, 0.6, 0.4),
		"height": 1.8,
	},
	"elf": {
		"scale": 0.95,
		"color": Color(0.9, 0.7, 0.5),
		"height": 1.7,
	},
	"dwarf": {
		"scale": 0.75,
		"color": Color(0.7, 0.5, 0.3),
		"height": 1.3,
	},
	"demon": {
		"scale": 1.1,
		"color": Color(0.9, 0.3, 0.3),
		"height": 1.9,
	},
}

const CLASSES = {
	"warrior": {
		"primary_color": Color(0.7, 0.5, 0.2),     # Gold
		"secondary_color": Color(0.3, 0.3, 0.3),   # Gray
		"armor_type": "heavy",
		"weapon_type": "sword",
		"aura_color": Color(1.0, 0.7, 0.0),
	},
	"mage": {
		"primary_color": Color(0.3, 0.6, 1.0),     # Blue
		"secondary_color": Color(0.6, 0.6, 1.0),   # Light blue
		"armor_type": "light",
		"weapon_type": "staff",
		"aura_color": Color(0.5, 0.8, 1.0),
	},
	"ranger": {
		"primary_color": Color(0.3, 0.8, 0.3),     # Green
		"secondary_color": Color(0.6, 0.6, 0.3),   # Brown
		"armor_type": "leather",
		"weapon_type": "bow",
		"aura_color": Color(0.5, 1.0, 0.5),
	},
	"priest": {
		"primary_color": Color(0.9, 0.9, 0.5),     # Yellow
		"secondary_color": Color(0.8, 0.8, 0.9),   # White
		"armor_type": "cloth",
		"weapon_type": "mace",
		"aura_color": Color(1.0, 1.0, 0.7),
	},
}

# Nodi
var body: MeshInstance3D
var head: MeshInstance3D
var left_arm: MeshInstance3D
var right_arm: MeshInstance3D
var left_leg: MeshInstance3D
var right_leg: MeshInstance3D
var weapon: MeshInstance3D
var armor: MeshInstance3D

# Dati attuali
var current_race: String = "human"
var current_class: String = "warrior"
var current_gender: String = "male"
var skin_color: Color = Color(0.8, 0.6, 0.4)
var hair_color: Color = Color.BLACK

func _ready() -> void:
	pass

func build_character(race: String, char_class: String, gender: String, 
					 skin: Color = Color(0.8, 0.6, 0.4), 
					 hair: Color = Color.BLACK) -> void:
	"""Costruisce un personaggio completo"""
	current_race = race
	current_class = char_class
	current_gender = gender
	skin_color = skin
	hair_color = hair
	
	# Pulisci modello vecchio
	for child in get_children():
		child.queue_free()
	
	# Costruisci nuovo
	_build_skeleton()
	_apply_class_styling()
	_add_equipment()
	_add_effects()

func _build_skeleton() -> void:
	"""Costruisce lo scheletro del personaggio"""
	var race_data = RACES.get(current_race, RACES["human"])
	var scale_factor = race_data["scale"]
	
	# Testa
	head = MeshInstance3D.new()
	head.mesh = SphereMesh.new()
	head.mesh.radius = 0.2 * scale_factor
	head.mesh.height = 0.4 * scale_factor
	head.position = Vector3(0, 1.5 * scale_factor, 0)
	add_child(head)
	
	# Capelli
	var hair_mesh = MeshInstance3D.new()
	hair_mesh.mesh = SphereMesh.new()
	hair_mesh.mesh.radius = 0.22 * scale_factor
	hair_mesh.position = head.position
	var hair_material = StandardMaterial3D.new()
	hair_material.albedo_color = hair_color
	hair_mesh.material_override = hair_material
	add_child(hair_mesh)
	
	# Corpo
	body = MeshInstance3D.new()
	body.mesh = CapsuleMesh.new()
	body.mesh.radius = 0.3 * scale_factor
	body.mesh.height = 1.0 * scale_factor
	body.position = Vector3(0, 0.8 * scale_factor, 0)
	add_child(body)
	
	# Braccio sinistro
	left_arm = MeshInstance3D.new()
	left_arm.mesh = CapsuleMesh.new()
	left_arm.mesh.radius = 0.1 * scale_factor
	left_arm.mesh.height = 0.8 * scale_factor
	left_arm.position = Vector3(-0.4 * scale_factor, 1.2 * scale_factor, 0)
	add_child(left_arm)
	
	# Braccio destro
	right_arm = MeshInstance3D.new()
	right_arm.mesh = CapsuleMesh.new()
	right_arm.mesh.radius = 0.1 * scale_factor
	right_arm.mesh.height = 0.8 * scale_factor
	right_arm.position = Vector3(0.4 * scale_factor, 1.2 * scale_factor, 0)
	add_child(right_arm)
	
	# Gamba sinistra
	left_leg = MeshInstance3D.new()
	left_leg.mesh = CapsuleMesh.new()
	left_leg.mesh.radius = 0.12 * scale_factor
	left_leg.mesh.height = 0.9 * scale_factor
	left_leg.position = Vector3(-0.2 * scale_factor, 0.3 * scale_factor, 0)
	add_child(left_leg)
	
	# Gamba destra
	right_leg = MeshInstance3D.new()
	right_leg.mesh = CapsuleMesh.new()
	right_leg.mesh.radius = 0.12 * scale_factor
	right_leg.mesh.height = 0.9 * scale_factor
	right_leg.position = Vector3(0.2 * scale_factor, 0.3 * scale_factor, 0)
	add_child(right_leg)
	
	# Applica colore pelle
	var skin_material = StandardMaterial3D.new()
	skin_material.albedo_color = skin_color
	
	for mesh_node in [body, head, left_arm, right_arm, left_leg, right_leg]:
		mesh_node.material_override = skin_material

func _apply_class_styling() -> void:
	"""Applica styling visivo della classe"""
	var class_data = CLASSES.get(current_class, CLASSES["warrior"])
	
	# Applica colori classe all'armatura/vestiti
	var armor_material = StandardMaterial3D.new()
	armor_material.albedo_color = class_data["primary_color"]
	armor_material.metallic = 0.3 if class_data["armor_type"] == "heavy" else 0.0
	armor_material.roughness = 0.6
	
	# TODO: Applica vestiti procedurali basati su classe

func _add_equipment() -> void:
	"""Aggiunge arma e armatura"""
	var class_data = CLASSES.get(current_class, CLASSES["warrior"])
	var weapon_type = class_data["weapon_type"]
	
	# Crea arma
	weapon = _create_weapon(weapon_type)
	right_arm.add_child(weapon)
	weapon.position = Vector3(0, -0.4, 0)

func _create_weapon(weapon_type: String) -> MeshInstance3D:
	"""Crea mesh arma parametrica"""
	var weapon_mesh = MeshInstance3D.new()
	var material = StandardMaterial3D.new()
	
	match weapon_type:
		"sword":
			# Lama quadrata
			var blade = BoxMesh.new()
			blade.size = Vector3(0.1, 0.8, 0.02)
			weapon_mesh.mesh = blade
			material.albedo_color = Color(0.7, 0.7, 0.8)  # Steel
			material.metallic = 1.0
			material.roughness = 0.3
		
		"staff":
			# Staff cilindrico
			var staff = CylinderMesh.new()
			staff.radius = 0.05
			staff.height = 1.5
			weapon_mesh.mesh = staff
			material.albedo_color = Color(0.6, 0.4, 0.2)  # Wood
			material.roughness = 0.8
		
		"bow":
			# Arco
			var bow = BoxMesh.new()
			bow.size = Vector3(0.08, 1.2, 0.02)
			weapon_mesh.mesh = bow
			material.albedo_color = Color(0.5, 0.3, 0.1)  # Dark wood
			material.roughness = 0.7
		
		"mace":
			# Mazza (sfera su cilindro)
			var mace_head = SphereMesh.new()
			mace_head.radius = 0.15
			weapon_mesh.mesh = mace_head
			material.albedo_color = Color(0.8, 0.6, 0.2)  # Gold
			material.metallic = 0.8
			material.roughness = 0.4
	
	weapon_mesh.material_override = material
	return weapon_mesh

func _add_effects() -> void:
	"""Aggiunge effetti visuali di classe"""
	var class_data = CLASSES.get(current_class, CLASSES["warrior"])
	var aura_color = class_data["aura_color"]
	
	# Crea aura attorno al personaggio (per ora semplice, può essere migliorata con particle)
	# TODO: Aggiungere GPUParticles3D per classe aura
	pass

func add_armor_visuals(armor_type: String, color: Color) -> void:
	"""Aggiungi armatura visuale"""
	# TODO: Implementare armature equipaggiabili
	pass

func apply_gender_variations() -> void:
	"""Applica variazioni di genere"""
	if current_gender == "female":
		# Aggiusta proporzioni per femminili
		if head:
			head.position.y += 0.05
		# Curva il corpo
		# TODO: Aggiungere varianti corpo femminile
	pass

func animate_idle() -> void:
	"""Anima il personaggio in idle"""
	# TODO: Aggiungere animazione di idle bobbing
	pass

func animate_attack(weapon_type: String) -> void:
	"""Anima attacco con arma"""
	# TODO: Aggiungere animazione di attacco
	pass

func animate_cast_spell() -> void:
	"""Anima lancio incantesimo"""
	# TODO: Aggiungere animazione cast
	pass
