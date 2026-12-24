class_name Pals
extends Node3D
## Who lives on the island and where. Homes are chosen once and then saved.

const B := WorldData.B
const KINDS := {
	"loafling": {"name": "Loafling", "col": Color("e0a052"), "snack": "carrot", "pitch": 0.95, "where": "the Old Cannery and the meadows", "text": "Fresh from the oven and never quite left it. Smells wonderful in the rain."},
	"leeflet": {"name": "Leeflet", "col": Color("7ccf62"), "snack": "water", "pitch": 1.25, "where": "sunny meadows", "text": "Turns its leaves to the sun and hums. Naps in flower pots."},
	"berrimp": {"name": "Berrimp", "col": Color("7d78e6"), "snack": "tomato", "pitch": 1.4, "where": "deep woods and pines", "text": "Hides behind trees, giggles, then forgets it was hiding."},
	"mapluff": {"name": "Mapluff", "col": Color("ef7b3a"), "snack": "cheese", "pitch": 1.05, "where": "amber groves", "text": "Grows a new leaf tail every autumn and is very proud of it."},
	"petalop": {"name": "Petalop", "col": Color("ff9dbd"), "snack": "bread", "pitch": 1.15, "where": "blossom valleys", "text": "Sheds petals when happy. The valley is pink for a reason."},
	"puddlit": {"name": "Puddlit", "col": Color("5fcde2"), "snack": "milk", "pitch": 1.32, "where": "beaches and reedbanks", "text": "Always a little damp. Offers hugs anyway."},
	"frostuff": {"name": "Frostuff", "col": Color("9fd0f5"), "snack": "soup", "pitch": 0.8, "where": "highlands and snow", "text": "Its horns are ice, its heart is not. Loves soup, slowly."}}
const LIST := [["loafling", "Toasty", [B.YARD]], ["loafling", "Crouton", [B.MEADOW]], ["leeflet", "Basil", [B.MEADOW]], ["leeflet", "Clover", [B.MEADOW, B.WETLAND]],
	["berrimp", "Jam", [B.FOREST]], ["berrimp", "Bramble", [B.PINE, B.FOREST]], ["mapluff", "Ember", [B.AUTUMN]], ["mapluff", "Russet", [B.AUTUMN]],
	["petalop", "Rosie", [B.BLOSSOM]], ["petalop", "Sherbet", [B.BLOSSOM]], ["puddlit", "Splosh", [B.BEACH, B.WETLAND]], ["puddlit", "Brook", [B.WETLAND, B.BEACH]],
	["frostuff", "Flurry", [B.HIGHLAND, B.SNOW]], ["frostuff", "Mochi", [B.SNOW, B.HIGHLAND]]]
const HALF := Vector2(1.5, 0.9)

var all: Array[Pal] = []


func _ready() -> void:
	if G.pal_homes.size() != LIST.size(): _settle_in()
	for i in LIST.size():
		var h: Array = G.pal_homes[i]
		var p := Pal.new()
		p.index = i
		p.kind = LIST[i][0]
		p.nick = LIST[i][1]
		p.mat_yaw = h[2]
		p.home = Vector3(h[0], _top(h[0], h[1], h[2]), h[1])
		G.main.world.clear_area(Transform3D(Basis(Vector3.UP, h[2]), p.home), HALF + Vector2(0.3, 0.9), false)
		# no trees or bushes where the player stands to talk; the grass may stay
		G.main.world.flora.clear_rect(Transform3D(Basis(Vector3.UP, h[2]), p.home), HALF + Vector2(0.8, 2.8))
		add_child(p)
		all.append(p)
	G.main.world.refresh_ground()


func _corners(x: float, z: float, yaw: float) -> Array[float]:
	var out: Array[float] = []
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2.ZERO]:
		var c := Basis(Vector3.UP, yaw) * Vector3(q.x * HALF.x, 0, q.y * HALF.y)
		out.append(G.main.world.ground(x + c.x, z + c.z))
	return out


func _top(x: float, z: float, yaw: float) -> float: return _corners(x, z, yaw).max()


func _settle_in() -> void:
	G.pal_homes = []
	var rng := RandomNumberGenerator.new()
	rng.seed = G.main.world.data.seed_value + 90210
	for i in LIST.size():
		var got := false
		if i == 0:
			# Toasty lives in the yard, in view of where you start
			for q: Vector2 in [Vector2(3, 13), Vector2(-3, 16), Vector2(-14, 0), Vector2(6, 22), Vector2(-20, 8), Vector2(24, 18), Vector2(-26, -8), Vector2(28, -14)]:
				var yaw := atan2(-2 - q.x, -7 - q.y)
				if _fits(q.x, q.y, yaw, 0.5):
					G.pal_homes.append([q.x, q.y, yaw])
					got = true
					break
		var tries := 0
		while not got:
			tries += 1
			var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(44.0 if i > 2 else 40.0, 205.0 if i > 2 else 120.0)
			var yaw := rng.randf() * TAU
			# be less picky the longer it takes: first the biome, then the slope
			if tries < 9000 and not G.main.world.data.biome_at(p.x, p.y) in LIST[i][2]: continue
			if tries < 14000 and not _fits(p.x, p.y, yaw, minf(0.75, 0.35 + tries * 0.0001)): continue
			G.pal_homes.append([p.x, p.y, yaw])
			got = true


func _fits(x: float, z: float, yaw: float, slope: float) -> bool:
	var c := _corners(x, z, yaw)
	if c.min() < 0.6 or c.max() - c.min() > slope: return false
	var at := Vector2(x, z)
	for h: Array in G.pal_homes: if at.distance_to(Vector2(h[0], h[1])) < 26.0: return false
	for s in G.main.world.data.crates: if at.distance_to(Vector2(s.x, s.z)) < 7.0: return false
	for s in G.main.world.data.bridges: if at.distance_to(s.pos) < 14.0: return false
	for b in G.factory.buildings: if at.distance_to(Vector2(b.global_position.x, b.global_position.z)) < b.half.length() + 2.4: return false
	for t in G.factory.belts:
		for p in t.path.pts: if at.distance_to(Vector2(p.x, p.z)) < 2.6: return false
	return true


static func hearts(p: int) -> int: return p / 2
