extends Node
class_name HousingSystem

# ============================================================================
# HOUSING SYSTEM PRIORITY 7.4 - Casa giocatore con decorazioni
# ============================================================================

signal house_bought(player_id: String, house_id: String, location: String)
signal furniture_placed(player_id: String, item_id: String, slot: int)
signal furniture_removed(player_id: String, slot: int)
signal house_visitor_joined(player_id: String, visitor_id: String)

const HOUSES = {
	"cottage": {"name": "Casetta", "price": 50000, "capacity": 20, "rooms": 2, "level": 1},
	"house": {"name": "Casa", "price": 200000, "capacity": 40, "rooms": 4, "level": 10},
	"villa": {"name": "Villa", "price": 500000, "capacity": 80, "rooms": 6, "level": 25},
	"mansion": {"name": "Magione", "price": 2000000, "capacity": 150, "rooms": 10, "level": 50},
	"castle": {"name": "Castello", "price": 10000000, "capacity": 300, "rooms": 20, "level": 80},
}

const FURNITURE_TYPES = {
	"chair": {"name": "Sedia", "size": 1, "comfort": 1},
	"table": {"name": "Tavolo", "size": 2, "comfort": 2},
	"bed": {"name": "Letto", "size": 3, "comfort": 5},
	"bookshelf": {"name": "Libreria", "size": 2, "wisdom": 1},
	"painting": {"name": "Quadro", "size": 1, "beauty": 2},
	"lamp": {"name": "Lampada", "size": 1, "comfort": 2},
	"carpet": {"name": "Tappeto", "size": 3, "beauty": 3, "comfort": 3},
	"trophy": {"name": "Trofeo", "size": 1, "prestige": 5},
	"plant": {"name": "Pianta", "size": 1, "beauty": 1},
	"fountain": {"name": "Fontana", "size": 4, "beauty": 5, "prestige": 3},
}

var player_house: String = ""
var placed_furniture: Dictionary = {} # slot -> item_id
var house_visitors: Array = []
var next_slot: int = 0

func buy_house(player_level: int, house_type: String, gold: int) -> Dictionary:
	if not HOUSES.has(house_type): return {"success": false, "error": "Invalid house"}
	var house = HOUSES[house_type]
	if player_level < house["level"]: return {"success": false, "error": "Level too low"}
	if gold < house["price"]: return {"success": false, "error": "Not enough gold"}
	
	player_house = house_type
	house_bought.emit("player", house_type, "")
	return {"success": true, "house": house}

func place_furniture(furniture_type: String) -> Dictionary:
	if not FURNITURE_TYPES.has(furniture_type): return {"success": false}
	var house = HOUSES.get(player_house)
	if not house: return {"success": false, "error": "No house"}
	if placed_furniture.size() >= house["capacity"]: return {"success": false, "error": "House full"}
	
	var slot = next_slot
	next_slot += 1
	placed_furniture[str(slot)] = {
		"type": furniture_type,
		"data": FURNITURE_TYPES[furniture_type],
		"position": Vector3.ZERO,
		"rotation": 0.0,
	}
	furniture_placed.emit("player", furniture_type, slot)
	return {"success": true, "slot": slot}

func remove_furniture(slot: int) -> void:
	placed_furniture.erase(str(slot))
	furniture_removed.emit("player", slot)

func get_house_prestige() -> int:
	var total = 0
	for slot_data in placed_furniture.values():
		total += slot_data["data"].get("prestige", 0) * 5
		total += slot_data["data"].get("beauty", 0) * 3
		total += slot_data["data"].get("comfort", 0) * 2
		total += slot_data["data"].get("wisdom", 0) * 4
	return total

func get_house() -> String: return player_house
func get_furniture() -> Dictionary: return placed_furniture
func get_furniture_count() -> int: return placed_furniture.size()