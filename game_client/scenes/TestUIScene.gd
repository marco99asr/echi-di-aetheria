extends Node3D
class_name TestUIScene

# ============================================================================
# TEST UI SCENE - Scene di test per verificare UI systems
# ============================================================================

func _ready() -> void:
	print("\n🎮 TEST UI SCENE - Inizio test...")
	
	print("✅ Scene inizializzata")
	print("\n📋 HOTKEY DISPONIBILI:")
	print("  L = Quest Log")
	print("  C = Character Panel")
	print("  H = Achievements")
	print("  B = Wardrobe")
	print("  G = Guild")
	print("  Y = Market")
	print("  N = NPC Dialog")
	print("  O = Raid")
	print("  J = Daily Orders")
	print("  I = Inventory")
	print("  M = World Map")
	print("  T = Chat")
	print("  K = Skillbook")
	print("  E = Equipment")
	print("  P = Party")
	print("  X = Trading")
	print("  V = PvP Arena")
	print("  ESC = Settings")
	print("\n🎮 Prova a premere un tasto!\n")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_SPACE:
			print("\n📊 Hotkey Test - Spacebar premuto")
			print("✅ Input system funzionante!")
