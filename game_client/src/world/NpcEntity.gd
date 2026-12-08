extends Node3D
class_name NpcEntity
# Interactive village NPC spawned from data/npcs.json (S13).
# Shows a floating nameplate, proximity prompt, and opens NpcDialogueUI on E/click.

signal interact_requested(npc_data: Dictionary)

const INTERACT_RADIUS_M := 3.2

const ROLE_TITLES := {
	"blacksmith": "Mastro Forgiatore",
	"alchemist": "Alchimista",
	"instructor": "Istruttore",
	"guard": "Sentinella",
	"merchant": "Mercante"
}

var npc_data: Dictionary = {}
var _player: Node3D = null
var _nameplate: Label3D = null
var _prompt: Label3D = null
var _bob_time: float = 0.0

func setup(data: Dictionary, grounded_pos: Vector3) -> void:
	add_to_group("npcs")
	npc_data = data
	position = grounded_pos
	var role := str(data.get("role", "merchant"))
	NpcModelBuilder.build_npc_model(role, self)

	var display_name := str(data.get("name", "Sconosciuto"))
	var title := str(ROLE_TITLES.get(role, "Visitante"))

	_nameplate = Label3D.new()
	_nameplate.text = "%s\n%s" % [display_name, title]
	_nameplate.font_size = 34
	_nameplate.outline_size = 8
	_nameplate.modulate = Color(0.94, 0.89, 0.79)
	_nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_nameplate.position = Vector3(0.0, 1.95, 0.0)
	add_child(_nameplate)

	_prompt = Label3D.new()
	_prompt.text = "[E] Parla"
	_prompt.font_size = 30
	_prompt.outline_size = 8
	_prompt.modulate = Color(0.92, 0.74, 0.28)
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.position = Vector3(0.0, 1.62, 0.0)
	_prompt.visible = false
	add_child(_prompt)

func bind_player(player: Node3D) -> void:
	_player = player

func _process(delta: float) -> void:
	# Gentle idle sway so NPCs feel alive in the village
	_bob_time += delta
	rotation.y = sin(_bob_time * 1.4) * 0.03

	var in_range := false
	if _player != null and is_instance_valid(_player):
		var dist := global_position.distance_to(_player.global_position)
		in_range = dist <= INTERACT_RADIUS_M
	_prompt.visible = in_range

func _unhandled_input(event: InputEvent) -> void:
	if not _prompt.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			interact_requested.emit(npc_data)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		interact_requested.emit(npc_data)
		get_viewport().set_input_as_handled()
