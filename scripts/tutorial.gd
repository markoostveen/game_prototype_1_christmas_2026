class_name Tutorial
extends Node
## Step-by-step goals with Crumb's comments, then a standing hint per region.

var _walk := 0.0
var _last := Vector3.INF
var _t := 0.0
var _told := false
var steps := []
var trip := []                  # the flying lesson; starts once the first island is fed, also in older saves


func _ready() -> void:
	var k := func(a: String) -> String: return Settings.key_name(a)
	steps = [
		["Stretch your legs", "Walk with %s %s %s %s, look with the mouse. The launch pad is just ahead." % [k.call("fwd"), k.call("left"), k.call("back"), k.call("right")],
			func() -> bool: return _walk > 9.0, "Morning, chef! I'm Crumb. The whole world is hungry and we have one old cannery. Good odds, I'd say."],
		["Plant an Auto-Farm", "Press %s for the build menu and place an Auto-Farm. Its orange side should face the launch pad." % k.call("build"),
			func() -> bool: return _has("farm") > 0, "First things first: carrots. An Auto-Farm plants and picks all by itself."],
		["Connect it", "Take the Conveyor (%s). Click the farm's orange port, then a blue port on the launch pad. For long trips, click the ground to add a pole." % k.call("belt"),
			func() -> bool: return _pad_fed(), "Orange ports push food out, blue ports take it in. Join them with a conveyor."],
		["Give it some zest", "Walk up to the farm's red valve and press %s. Stop in the green." % k.call("use"),
			func() -> bool: return G.flags.has("gadget") and _any(func(s: Station) -> bool: return s.zest > 0.1), "Machines like attention. Play with that valve and the farm runs up to twice as fast!"],
		["Launch the carrot", "Once the rocket has food in it, pull the lever at the launch pad. Good timing earns extra hearts.",
			func() -> bool: return G.launches > 0, "See that giant carrot? It flies. Fill it up, then pull the lever yourself for a bonus."],
		["Feed Crumb Cove", "Deliver 24 carrots. A second farm helps a lot.",
			func() -> bool: return G.tier >= 1, "Hearts are how the world says thank you. Spend them on more machines."],
		["Make soup", "A Water Pump and a carrot farm feed a Soup Kettle. Belt the soup to the launch pad.",
			func() -> bool: return G.factory.total_made[DB.item_idx.soup] > 0, "Soup is worth five carrots! It needs two carrots and one water."],
		["Upgrade a machine", "Look at any machine, press %s and buy an upgrade." % k.call("use"),
			func() -> bool: return _any(func(s: Station) -> bool: return s.rank() > 0), "Turbo Motor, Precision Kit or a tiny robot friend. All good choices."],
		["More power", "The Cannery gives 40 kW. Build a Wind Turbine, high ground is best, and link it with pylons.",
			func() -> bool: return _has("turbine") + _has("sunflower") > 0, "All these motors get thirsty. If power runs short, everything slows down."],
		["Put your goggles on", "Press %s to see how busy every machine is. Fix the slow ones." % k.call("goggles"),
			func() -> bool: return G.hud.goggles, "My favourite toy: efficiency goggles. Green is good, red is a bottleneck."],
	]
	trip = [
		["Whistle for a ride", "Press %s. Someone very large will land next to you." % k.call("bird"),
			func() -> bool: return G.flags.has("bird"), "They want to meet you! It is too far to swim, but I know a bird. Press %s and whistle." % k.call("bird")],
		["Fly to Crumb Cove", "Walk up to Gusty, press %s and pick an island. Or press %s again when Gusty is close." % [k.call("use"), k.call("bird")],
			func() -> bool: return G.isle >= 0, "That's Gusty. Seats one. Holds on to nobody, so hold on yourself."],
		["Meet the neighbours", "Say hello to someone with %s. They work, play, eat together at noon and dance at night." % k.call("use"),
			func() -> bool: return G.flags.has("talked"), "People! Real ones! Go and say hello."],
		["Fly home", "Press %s, hop on and choose Home." % k.call("bird"),
			func() -> bool: return G.isle < 0, "Your factory kept running the whole time. Whistle again when you want to go back."],
		["Choose who gets the food", "Open the tablet with %s and look at Islands. You decide where the rockets go." % k.call("tablet"),
			func() -> bool: return G.flags.has("isles"), "Every island eats a little all day. Keep pantries filled and they send hearts, and build more houses."],
	]


func _lesson() -> bool: return G.tier >= 1 and int(G.flags.get("trip", 0)) < trip.size()


func start() -> void:
	_show(true)


func _has(id: String) -> int:
	var n := 0
	for b in G.factory.buildings:
		if b.id == id: n += 1
	return n


func _any(f: Callable) -> bool:
	for b in G.factory.buildings:
		if b is Station and f.call(b): return true
	return false


func _pad_fed() -> bool:
	for t in G.factory.belts:
		if t.to.b is Launchpad:
			var c := t
			while c.from.b is BeltPole and c.from.b.ports[0].belt: c = c.from.b.ports[0].belt
			if c.from.b is Station: return true
	return false


func _process(dt: float) -> void:
	if G.player == null or G.factory == null or not G.main.playing: return
	var p := G.player.global_position
	if _last != Vector3.INF: _walk += minf(p.distance_to(_last), 1.0)
	_last = p
	_t -= dt
	if _t > 0: return
	_t = 0.3
	if _lesson():
		var j := int(G.flags.get("trip", 0))
		if trip[j][2].call():
			G.flags["trip"] = j + 1
			Sfx.play("goal", 0.6, 1.0, 0.0)
			_told = false
			if not _lesson(): _show(true)
		elif not _told:
			_told = true
			G.hud.set_goal(trip[j][0], trip[j][1])
			G.say(trip[j][3])
		_hints()
		return
	var i := G.tutorial_step
	if i < steps.size():
		if steps[i][2].call():
			G.tutorial_step += 1
			Sfx.play("goal", 0.6, 1.0, 0.0)
			_show(true)
	else: _region_goal()
	_hints()


func _show(speak: bool) -> void:
	if _lesson(): return
	var i := G.tutorial_step
	if i >= steps.size():
		_region_goal()
		return
	G.hud.set_goal(steps[i][0], steps[i][1])
	if speak: G.say(steps[i][3])


const REGION_HINT := [
	["Feed Crumb Cove", "Carrots into the launch pad. Easy as that."],
	["Feed Port Parsnip", "Carrots plus water make soup. Send both soup and spare carrots."],
	["Feed Rollington", "Wheat, mill, mixer (add water), oven. Set a farm to wheat in its panel."],
	["Feed Fondue Fjords", "Barns turn wheat and water into milk, the creamery makes cheese. Your jetpack: hold Space in the air."],
	["Feed Slice City", "The Pizzatron needs dough, two tomatoes and cheese."],
	["Feed everyone", "Soup, bread and pizza make a Feast Box. 150 of them end world hunger."],
]


func _region_goal() -> void:
	if G.tier >= DB.REGIONS.size(): G.hud.set_goal("You did it", "World hunger is over. Build whatever makes you smile.")
	else: G.hud.set_goal(REGION_HINT[G.tier][0], REGION_HINT[G.tier][1])


func _hints() -> void:
	var sup := 0.0
	var dem := 0.0
	for n in G.factory.grid.nets:
		sup += n.supply; dem += n.demand
	if dem > sup + 0.1: G.once("brownout", "We're short on power, so everything runs slower. Turbines on a hill would fix that.")
	for b in G.factory.buildings:
		if b is Station:
			var s := b as Station
			if s.wrong_item >= 0: G.once("wrong", "Uh oh, something is on the wrong belt. That %s has no use for %s." % [s.def.name, DB.ITEMS[DB.item_ids[s.wrong_item]].name.to_lower()])
			if s.needs_power() and s.powered <= 0.0: G.once("nopower", "That %s has no power. Put a pylon near it, within reach of another pylon." % s.def.name)
	if G.factory.pad and G.factory.pad.wrong_item >= 0: G.once("notfood", "The launch pad only takes finished food. Nobody wants a box of %s." % DB.ITEMS[DB.item_ids[G.factory.pad.wrong_item]].name.to_lower())
	if G.world.sky.night > 0.6: G.once("night", "Getting dark! Press %s for your head lamp. Lamp posts light up on their own." % Settings.key_name("lamp"))
