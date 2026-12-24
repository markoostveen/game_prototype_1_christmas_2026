extends Node
## Static game data: the single source of truth for items, recipes, buildings and regions.
## Station axes: inputs on -X, outputs on +X, operator side on +Z.

# --- physics layers (bit values) ---
const L_WORLD := 1
const L_BUILD := 2
const L_PLAYER := 4
const L_INTERACT := 8
const L_BELT := 16
const L_SLAB := 32

const PORT_HEIGHT := 1.0

## food = hearts earned per item delivered. 0 means "not dinner": the launch pad refuses it.
const ITEMS := {
	"carrot": {"name": "Carrot", "food": 1, "color": Color("f58a1f")},
	"water": {"name": "Water", "food": 0, "color": Color("4bb6ea")},
	"soup": {"name": "Carrot Soup", "food": 5, "color": Color("ff9f3d")},
	"wheat": {"name": "Wheat", "food": 0, "color": Color("f2c14e")},
	"flour": {"name": "Flour", "food": 0, "color": Color("f6ecd6")},
	"dough": {"name": "Dough", "food": 0, "color": Color("f1d9a7")},
	"bread": {"name": "Bread", "food": 7, "color": Color("cf8a3c")},
	"milk": {"name": "Milk", "food": 3, "color": Color("f7fbff")},
	"cheese": {"name": "Cheese", "food": 10, "color": Color("ffcf3f")},
	"tomato": {"name": "Tomato", "food": 1, "color": Color("e8402f")},
	"pizza": {"name": "Pizza", "food": 32, "color": Color("ef6b3a")},
	"feast": {"name": "Feast Box", "food": 95, "color": Color("d8465f")},
}

const CATEGORIES := [
	{"id": "food", "name": "Food"},
	{"id": "logi", "name": "Logistics"},
	{"id": "power", "name": "Power"},
	{"id": "decor", "name": "Structures & Decor"},
]

## tier = number of regions that must be fed before it unlocks.
const BUILDINGS := {
	# ---- logistics ----
	"belt": {"name": "Conveyor", "cat": "logi", "cost": 1, "tier": 0, "size": Vector3(1.2, 1, 1.2), "power": 0.0,
		"desc": "Carries food from an orange OUT port to a blue IN port. Click a port, then another port, or drop poles on the way."},
	"belt2": {"name": "Conveyor Mk.2", "cat": "logi", "cost": 2, "tier": 2, "size": Vector3(1.2, 1, 1.2), "power": 0.0,
		"desc": "Twice as fast: 240 items a minute. Place it over an old belt to upgrade it."},
	"belt3": {"name": "Conveyor Mk.3", "cat": "logi", "cost": 4, "tier": 4, "size": Vector3(1.2, 1, 1.2), "power": 0.0,
		"desc": "480 items a minute. Hold on to your hat."},
	"splitter": {"name": "Splitter", "cat": "logi", "cost": 15, "tier": 1, "size": Vector3(2, 1.9, 2), "power": 0.0, "script": "splitter",
		"inputs": 1, "outputs": 3, "desc": "One belt in, up to three out. Shares items evenly."},
	"merger": {"name": "Merger", "cat": "logi", "cost": 15, "tier": 1, "size": Vector3(2, 1.9, 2), "power": 0.0, "script": "merger",
		"inputs": 3, "outputs": 1, "desc": "Up to three belts in, one out."},
	"sorter": {"name": "Smart Sorter", "cat": "logi", "cost": 60, "tier": 3, "size": Vector3(2.4, 2.4, 2.4), "power": 1.0, "script": "sorter",
		"inputs": 1, "outputs": 3, "desc": "Sends each item to the lane you choose for it. Everything else leaves by an 'Anything' lane."},
	"silo": {"name": "Pantry Silo", "cat": "logi", "cost": 90, "tier": 2, "size": Vector3(4, 7, 4), "power": 0.0, "script": "silo",
		"inputs": 1, "outputs": 1, "desc": "Stores 200 items, first in first out. Smooths out hiccups in a line."},

	# ---- food ----
	"farm": {"name": "Auto-Farm", "cat": "food", "cost": 30, "tier": 0, "size": Vector3(9, 3, 6), "power": 4.0, "script": "farm",
		"inputs": 1, "outputs": 1,
		"desc": "Grows and picks crops by itself. Fertile soil speeds it up, and a belt of water makes it grow 50% faster.",
		"gadget": "Sprinkler valve",
		"recipes": [
			{"id": "carrot", "in": {}, "out": "carrot", "n": 1, "time": 2.0, "tier": 0},
			{"id": "wheat", "in": {}, "out": "wheat", "n": 1, "time": 1.5, "tier": 2},
			{"id": "tomato", "in": {}, "out": "tomato", "n": 1, "time": 2.0, "tier": 4},
		]},
	"well": {"name": "Water Pump", "cat": "food", "cost": 30, "tier": 1, "size": Vector3(4, 4, 4), "power": 3.0, "script": "well",
		"inputs": 0, "outputs": 1,
		"desc": "Bottles fresh water from anywhere on the island. Works 50% faster near a river, lake or the sea.",
		"gadget": "Pump handle",
		"recipes": [{"id": "water", "in": {}, "out": "water", "n": 1, "time": 2.0, "tier": 1}]},
	"kettle": {"name": "Soup Kettle", "cat": "food", "cost": 80, "tier": 1, "size": Vector3(5, 4, 5), "power": 6.0, "script": "kettle",
		"inputs": 2, "outputs": 1, "desc": "Simmers carrots and water into hearty soup.",
		"gadget": "Giant ladle",
		"recipes": [{"id": "soup", "in": {"carrot": 2, "water": 1}, "out": "soup", "n": 1, "time": 4.0, "tier": 1}]},
	"mill": {"name": "Flour Mill", "cat": "food", "cost": 170, "tier": 2, "size": Vector3(5, 8, 5), "power": 8.0, "script": "mill",
		"inputs": 1, "outputs": 1, "desc": "Grinds wheat into flour between two very serious stones.",
		"gadget": "Millstone ratchet",
		"recipes": [{"id": "flour", "in": {"wheat": 2}, "out": "flour", "n": 1, "time": 2.0, "tier": 2}]},
	"mixer": {"name": "Dough Mixer", "cat": "food", "cost": 190, "tier": 2, "size": Vector3(5, 5, 4.6), "power": 8.0, "script": "mixer",
		"inputs": 2, "outputs": 1, "desc": "Kneads flour and water into dough, with feeling.",
		"gadget": "Mixing buttons",
		"recipes": [{"id": "dough", "in": {"flour": 1, "water": 1}, "out": "dough", "n": 1, "time": 2.0, "tier": 2}]},
	"oven": {"name": "Brick Oven", "cat": "food", "cost": 230, "tier": 2, "size": Vector3(6, 5.4, 5), "power": 10.0, "script": "oven",
		"inputs": 1, "outputs": 1, "desc": "Bakes dough into crusty bread. Smells incredible.",
		"gadget": "Bellows",
		"recipes": [{"id": "bread", "in": {"dough": 1}, "out": "bread", "n": 1, "time": 3.0, "tier": 2}]},
	"barn": {"name": "Happy Barn", "cat": "food", "cost": 480, "tier": 3, "size": Vector3(9, 6, 7), "power": 5.0, "script": "barn",
		"inputs": 2, "outputs": 1, "desc": "Contented cows turn wheat and water into milk. Petting encouraged.",
		"gadget": "Clover the cow",
		"recipes": [{"id": "milk", "in": {"wheat": 1, "water": 1}, "out": "milk", "n": 1, "time": 3.0, "tier": 3}]},
	"creamery": {"name": "Creamery", "cat": "food", "cost": 620, "tier": 3, "size": Vector3(5.6, 5, 5), "power": 10.0, "script": "creamery",
		"inputs": 1, "outputs": 1, "desc": "Turns milk into big golden wheels of cheese.",
		"gadget": "Butter churn",
		"recipes": [{"id": "cheese", "in": {"milk": 2}, "out": "cheese", "n": 1, "time": 4.0, "tier": 3}]},
	"pizzeria": {"name": "Pizzatron", "cat": "food", "cost": 1700, "tier": 4, "size": Vector3(7, 5.6, 5), "power": 16.0, "script": "pizzeria",
		"inputs": 3, "outputs": 1, "desc": "Dough, tomato and cheese go in. Joy comes out.",
		"gadget": "Topping dropper",
		"recipes": [{"id": "pizza", "in": {"dough": 1, "tomato": 2, "cheese": 1}, "out": "pizza", "n": 1, "time": 5.0, "tier": 4}]},
	"packer": {"name": "Feast Packer", "cat": "food", "cost": 4500, "tier": 5, "size": Vector3(7, 5, 5), "power": 18.0, "script": "packer",
		"inputs": 3, "outputs": 1, "desc": "Boxes soup, bread and pizza into a complete feast, tied with a ribbon.",
		"gadget": "Love stamp",
		"recipes": [{"id": "feast", "in": {"soup": 1, "bread": 1, "pizza": 1}, "out": "feast", "n": 1, "time": 5.0, "tier": 5}]},

	# ---- power ----
	"pylon": {"name": "Power Pylon", "cat": "power", "cost": 10, "tier": 0, "size": Vector3(1.4, 7, 1.4), "power": 0.0, "script": "pylon",
		"desc": "Strings its own cables to every machine within 20 m, and to other pylons within 36 m."},
	"turbine": {"name": "Wind Turbine", "cat": "power", "cost": 110, "tier": 1, "size": Vector3(3.6, 16, 3.6), "power": 0.0, "gen": 24.0, "script": "turbine",
		"desc": "Clean power from the breeze. The higher the ground, the stronger the wind.",
		"gadget": "Yaw wheel"},
	"sunflower": {"name": "Solar Sunflower", "cat": "power", "cost": 420, "tier": 3, "size": Vector3(3.2, 8, 3.2), "power": 0.0, "gen": 45.0, "script": "sunflower",
		"desc": "Follows the sun all day and naps at night, when it makes a third of its power."},

	# ---- not in the build menu ----
	"pole": {"name": "Conveyor Pole", "cat": "logi", "cost": 0, "tier": 0, "size": Vector3(0.7, 1.0, 0.7), "power": 0.0, "script": "pole", "hidden": true, "no_foundation": true, "desc": ""},
	"cannery": {"name": "The Old Cannery", "cat": "food", "cost": 0, "tier": 0, "size": Vector3(20, 11, 11), "power": 0.0, "script": "cannery", "hidden": true, "fixed": true, "no_foundation": true,
		"desc": "Home. Supplies 40 kW and strong tea."},
	"launchpad": {"name": "Launch Pad", "cat": "food", "cost": 0, "tier": 0, "size": Vector3(14, 18, 14), "power": 0.0, "script": "launchpad", "hidden": true, "fixed": true, "no_foundation": true,
		"desc": "Belts of food in, carrot rocket out. Anything edible is welcome.", "gadget": "Launch lever"},

	# ---- structures & decor ----
	"slab": {"name": "Concrete Slab", "cat": "decor", "cost": 4, "tier": 0, "size": Vector3(6, 0.4, 6), "power": 0.0, "script": "slab",
		"desc": "A flat floor for tidy factories. Slabs snap to each other, hold Ctrl to place freely."},
	"ramp": {"name": "Ramp", "cat": "decor", "cost": 4, "tier": 0, "size": Vector3(6, 2, 6), "power": 0.0, "script": "ramp",
		"desc": "Walk up to your slabs in style."},
	"lamp": {"name": "Lamp Post", "cat": "decor", "cost": 8, "tier": 0, "size": Vector3(0.9, 4.4, 0.9), "power": 0.0, "script": "lamp",
		"desc": "Lights up by itself at dusk."},
	"flowerbox": {"name": "Flower Box", "cat": "decor", "cost": 6, "tier": 0, "size": Vector3(2.4, 1, 1), "power": 0.0, "script": "flowerbox",
		"desc": "Morale. Beautiful, beautiful morale."},
	"bench": {"name": "Picnic Table", "cat": "decor", "cost": 8, "tier": 1, "size": Vector3(2.4, 1, 2.2), "power": 0.0, "script": "bench",
		"desc": "For taking a well-earned break."},
	"gnome": {"name": "Garden Gnome", "cat": "decor", "cost": 25, "tier": 1, "size": Vector3(0.9, 1.4, 0.9), "power": 0.0, "script": "gnome",
		"desc": "He has seen things. He will not elaborate."},
	"statue": {"name": "Golden Carrot", "cat": "decor", "cost": 10000, "tier": 6, "size": Vector3(3, 6, 3), "power": 0.0, "script": "statue",
		"desc": "Awarded to those who ended world hunger."},
}

const BELT_SPEED := {1: 1.4, 2: 2.8, 3: 5.6}
const BELT_COLOR := {1: Color("f4b93a"), 2: Color("3fa7d6"), 3: Color("e2504c")}
const ITEM_SPACING := 0.7

const REGIONS := [
	{"id": "cove", "name": "Crumb Cove", "pop": 1240, "weight": 3.0, "cargo": 12,
		"need": {"carrot": 24},
		"text": "A tiny fishing village. The fish have stopped returning their calls.",
		"thanks": "Crumb Cove is crunching happily!"},
	{"id": "parsnip", "name": "Port Parsnip", "pop": 86000, "weight": 9.0, "cargo": 20,
		"need": {"carrot": 60, "soup": 40},
		"text": "A harbour town where it always rains. They could really use something warm.",
		"thanks": "Port Parsnip is warm from the inside out!"},
	{"id": "rollington", "name": "Rollington", "pop": 3400000, "weight": 16.0, "cargo": 32,
		"need": {"bread": 80, "soup": 60},
		"text": "A city of bakers, and not a crumb of flour left in it.",
		"thanks": "Rollington is on a roll again!"},
	{"id": "fondue", "name": "Fondue Fjords", "pop": 96000000, "weight": 20.0, "cargo": 48,
		"need": {"cheese": 80, "bread": 120},
		"text": "Cold cliffs, long forks, empty pots.",
		"thanks": "The Fjords are stringy with joy!"},
	{"id": "slice", "name": "Slice City", "pop": 1150000000, "weight": 24.0, "cargo": 64,
		"need": {"pizza": 100, "soup": 150},
		"text": "A billion people arguing about toppings they do not have.",
		"thanks": "Slice City has stopped arguing. Mostly."},
	{"id": "world", "name": "The Whole Wide World", "pop": 7000000000, "weight": 28.0, "cargo": 90,
		"need": {"feast": 150, "pizza": 100},
		"text": "Everyone else. Every table, every plate, every last hungry belly.",
		"thanks": "Nobody on Earth is hungry tonight."},
]

const UPGRADES := {
	"speed": {"name": "Turbo Motor", "desc": "+50% speed, uses more power", "cost": [1.2, 3.5, 9.0]},
	"yield": {"name": "Precision Kit", "desc": "+20% chance of a free extra", "cost": [1.4, 4.0, 10.0]},
	"bot": {"name": "Helper Bot", "desc": "Works the gadget for you", "cost": [1.6, 4.5, 11.0]},
}
const BOT_ZEST := [0.0, 0.35, 0.65, 1.0]
const START_HEARTS := 130
const HQ_POWER := 40.0
const PYLON_LINK := 36.0
const PYLON_REACH := 20.0

var item_ids: Array[String] = []
var item_idx := {}


func _init() -> void:
	for id: String in ITEMS:
		item_idx[id] = item_ids.size()
		item_ids.append(id)


func item_name(id: String) -> String:
	return ITEMS[id].name


func building(id: String) -> Dictionary:
	return BUILDINGS[id]


func recipe(building_id: String, recipe_id: String) -> Dictionary:
	for r: Dictionary in BUILDINGS[building_id].get("recipes", []):
		if r.id == recipe_id:
			return r
	return {}


func belt_mk(id: String) -> int:
	match id:
		"belt": return 1
		"belt2": return 2
		"belt3": return 3
	return 0


func belt_id(mk: int) -> String:
	return ["", "belt", "belt2", "belt3"][mk]


## Everything that opens up once `tier` regions are fed: buildings and extra recipes.
func unlocks_at(tier: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in BUILDINGS:
		var b: Dictionary = BUILDINGS[id]
		if b.tier == tier:
			out.append({"kind": "building", "id": id, "name": b.name})
		for r: Dictionary in b.get("recipes", []):
			if r.tier == tier and b.tier < tier:
				out.append({"kind": "recipe", "id": r.out, "name": "%s crop" % ITEMS[r.out].name})
	return out


static func fmt(n: float) -> String:
	## 1234 -> 1,234 / 3400000 -> 3.4M / 8.2B
	if n >= 1e9: return "%.2fB" % (n / 1e9)
	if n >= 1e6: return "%.1fM" % (n / 1e6)
	var s := str(int(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out
