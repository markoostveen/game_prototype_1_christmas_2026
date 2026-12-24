extends Node
## Run-wide state: hearts, regions, unlocks, collectibles. UI and world objects listen to its signals.

signal hearts_changed(total: int, delta: int)
signal seeds_changed(total: int)
signal delivered(batch: Dictionary, hearts: int, bonus: float)
signal region_done(index: int)
signal world_fed
signal toast(text: String, kind: String)
signal said(text: String, mood: String)
signal progressed

var hearts := DB.START_HEARTS
var hearts_earned := 0
var seeds := 0
var tier := 0                     # regions fed so far
var given := {}                   # item id -> delivered to the current region
var delivered_total := {}
var launches := 0
var play_time := 0.0
var won := false
var sandbox := false              # dev / creative: everything unlocked and free
var taken_seeds: Array = []
var opened_crates: Array = []
var friends := {}                 # creature index (as text) -> friendship points; a key means you met
var pal_homes: Array = []         # [x, z, yaw] per creature
var isle := Isles.HOME            # where the player is: HOME or an index into DB.REGIONS
var dest := -1                    # island the rockets go to; -1 picks one by itself
var villages: Array[Dictionary] = _fresh_villages()   # {food, got, last, post}
var target_was := 0               # island the latest rocket was sent to
var home_pos: Array = []          # where the player stood on the home island before flying off
var tutorial_step := 0
var flags := {}                   # one-off hints already shown

var world: World
var factory: Factory
var player: Node3D
var hud: CanvasLayer
var main: Node


func reset() -> void:
	hearts = DB.START_HEARTS
	hearts_earned = 0
	seeds = 0
	tier = 0
	given = {}
	delivered_total = {}
	launches = 0
	play_time = 0.0
	won = false
	taken_seeds = []
	opened_crates = []
	friends = {}
	pal_homes = []
	isle = Isles.HOME
	dest = -1
	villages = _fresh_villages()
	home_pos = []
	tutorial_step = 0
	flags = {}


func add_hearts(n: int) -> void:
	if n == 0: return
	hearts += n
	if n > 0: hearts_earned += n
	hearts_changed.emit(hearts, n)


func can_afford(n: int) -> bool:
	return sandbox or hearts >= n


func spend(n: int) -> bool:
	if sandbox: return true
	if hearts < n: return false
	add_hearts(-n)
	return true


func add_seed(n: int) -> void:
	seeds += n
	seeds_changed.emit(seeds)


func unlocked(id: String) -> bool:
	return sandbox or DB.BUILDINGS[id].tier <= tier


func recipe_unlocked(r: Dictionary) -> bool:
	return sandbox or r.tier <= tier


func region() -> Dictionary:
	return DB.REGIONS[mini(tier, DB.REGIONS.size() - 1)]


func cargo_size() -> int:
	return region().cargo


## 0..1 progress on the current region, weighted by how much food each item is.
func region_frac() -> float:
	if tier >= DB.REGIONS.size(): return 1.0
	var a := 0.0
	var b := 0.0
	var need: Dictionary = region().need
	for k: String in need:
		var w: float = DB.ITEMS[k].food
		a += minf(given.get(k, 0), need[k]) * w
		b += need[k] * w
	return a / b


## World hunger, 100 -> 0.
func hunger() -> float:
	var h := 100.0
	for i in DB.REGIONS.size():
		if i < tier: h -= DB.REGIONS[i].weight
		elif i == tier: h -= DB.REGIONS[i].weight * region_frac()
	return maxf(h, 0.0)


func people_fed() -> float:
	var p := 0.0
	for i in DB.REGIONS.size():
		if i < tier: p += DB.REGIONS[i].pop
		elif i == tier: p += DB.REGIONS[i].pop * region_frac()
	return p


static func _fresh_villages() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in Isles.LIST.size(): out.append({"food": 0.0, "got": 0.0, "last": {}, "post": 0.0})
	return out


func isle_open(i: int) -> bool: return i < 0 or sandbox or i <= mini(tier, DB.REGIONS.size() - 1)


## The island the next rocket flies to: your choice, else the current goal, else whoever runs out of food first.
func target() -> int:
	if dest >= 0 and isle_open(dest): return dest
	if tier < DB.REGIONS.size(): return tier
	var best := 0
	for i in villages.size():
		if minutes_left(i) < minutes_left(best): best = i
	return best


func minutes_left(i: int) -> float: return villages[i].food / Isles.LIST[i].eat


## Houses standing on an island: three to start with, more as food arrives.
func houses(i: int) -> int: return 3 + mini(5, int(villages[i].got / Isles.LIST[i].grow))


## People eat, and islands with food in the pantry write thank-you letters. Runs wherever the player is.
func tick_villages(dt: float) -> void:
	var gift := 0
	var from := 0
	for i in villages.size():
		var v := villages[i]
		if v.food <= 0.0: continue
		v.food = maxf(0.0, v.food - Isles.LIST[i].eat * dt / 60.0)
		v.post += dt
		if v.post >= 180.0:
			v.post = 0.0
			gift += Isles.LIST[i].gift
			from += 1
	if gift > 0:
		add_hearts(gift)
		toast.emit("Thank-you post from %d island%s: +%d hearts" % [from, "" if from == 1 else "s", gift], "good")


## A rocket left with this cargo ({item index: count}). bonus 0.25 = +25% hearts.
func deliver(batch: Dictionary, bonus := 0.0) -> int:
	var h := 0.0
	var to := target()
	target_was = to
	var last := {}
	for ix: int in batch:
		var k: String = DB.item_ids[ix]
		h += DB.ITEMS[k].food * batch[ix]
		last[k] = batch[ix]
		if to == tier: given[k] = given.get(k, 0) + batch[ix]
		delivered_total[k] = delivered_total.get(k, 0) + batch[ix]
	var total := int(roundf(h * (1.0 + bonus)))
	launches += 1
	villages[to].food += h
	villages[to].got += h
	villages[to].last = last
	add_hearts(total)
	delivered.emit(batch, total, bonus)
	if to == tier: _check_region()
	progressed.emit()
	return total


func _check_region() -> void:
	if tier >= DB.REGIONS.size(): return
	var need: Dictionary = region().need
	for k: String in need:
		if given.get(k, 0) < need[k]: return
	var done := tier
	tier += 1
	given = {}
	region_done.emit(done)
	if tier >= DB.REGIONS.size() and not won:
		won = true
		world_fed.emit()


func say(text: String, mood := "happy") -> void:
	said.emit(text, mood)


## Show a hint only once per save.
func once(key: String, text: String, mood := "happy") -> void:
	if flags.has(key): return
	flags[key] = true
	say(text, mood)


func save_data() -> Dictionary:
	return {"hearts": hearts, "earned": hearts_earned, "seeds": seeds, "tier": tier, "given": given, "total": delivered_total, "launches": launches,
		"time": play_time, "won": won, "taken": taken_seeds, "crates": opened_crates, "friends": friends, "homes": pal_homes, "isle": isle, "home_pos": home_pos, "dest": dest, "villages": villages, "tut": tutorial_step, "flags": flags, "sandbox": sandbox}


func load_data(d: Dictionary) -> void:
	reset()
	hearts = int(d.get("hearts", hearts))
	hearts_earned = int(d.get("earned", 0))
	seeds = int(d.get("seeds", 0))
	tier = int(d.get("tier", 0))
	for k: String in d.get("given", {}): given[k] = int(d.given[k])
	for k: String in d.get("total", {}): delivered_total[k] = int(d.total[k])
	launches = int(d.get("launches", 0))
	play_time = d.get("time", 0.0)
	won = d.get("won", false)
	taken_seeds = Array(d.get("taken", [])).map(func(v: Variant) -> int: return int(v))
	opened_crates = Array(d.get("crates", [])).map(func(v: Variant) -> int: return int(v))
	for k: String in d.get("friends", {}): friends[k] = int(d.friends[k])
	pal_homes = d.get("homes", [])
	dest = int(d.get("dest", -1))
	home_pos = d.get("home_pos", [])
	var vs: Array = d.get("villages", [])
	for i in villages.size():
		if i < vs.size(): villages[i] = {"food": float(vs[i].food), "got": float(vs[i].got), "last": vs[i].last, "post": float(vs[i].post)}
		elif i < int(d.get("tier", 0)):
			# saves from before the islands: what was delivered then counts now
			var w := 0.0
			for k: String in DB.REGIONS[i].need: w += DB.REGIONS[i].need[k] * DB.ITEMS[k].food
			villages[i].got = w
			villages[i].food = Isles.LIST[i].eat * 5.0
			villages[i].last = DB.REGIONS[i].need
	tutorial_step = int(d.get("tut", 0))
	flags = d.get("flags", {})
	sandbox = d.get("sandbox", false)
