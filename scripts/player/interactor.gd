class_name Interactor
extends Node3D
## Finds what the player is looking at and offers one action for E.

var what: Variant = null        # Gadget, Building, pick Dictionary, or a pickup Node3D
var text := ""
var sub := ""
var usable := true
var _lit: Gadget = null


func clear() -> void:
	what = null
	text = ""
	sub = ""
	if _lit and is_instance_valid(_lit): _lit.highlight(false)
	_lit = null


func scan() -> void:
	var pl: Player = G.player
	if pl == null or pl.frozen:
		clear()
		return
	var from := pl.eye_pos()
	var reach := 4.6 + (4.4 if pl.third else 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + pl.aim() * reach, DB.L_WORLD | DB.L_BUILD | DB.L_INTERACT | DB.L_SLAB, [pl.get_rid()])
	q.collide_with_areas = true
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	var gad: Gadget = null
	what = null
	text = ""
	sub = ""
	usable = true
	if not h.is_empty():
		if h.collider is Node:
			var n := h.collider as Node
			if n.has_meta("gadget"): gad = n.get_meta("gadget")
			elif n.has_meta("pickup"): what = n.get_meta("pickup")
			elif n.has_meta("building"): what = n.get_meta("building")
		else:
			var info: Dictionary = G.world.flora.pick_info(h.rid, h.shape)
			if not info.is_empty(): what = info
	if gad:
		what = gad
		var why := gad.blocked()
		usable = why == ""
		text = "%s the %s" % [gad.verb, gad.title.to_lower()] if gad.kind != "pet" else "Pet %s" % gad.title
		sub = why if not usable else ("Adds zest: up to double speed" if gad.host is Station else "")
	elif what is Building:
		var b := what as Building
		if b is Station or b is Sorter or b is Silo or b is Pylon or b is Launchpad:
			text = "Open %s" % b.title()
			if b is Station: sub = _status(b as Station)
		else: what = null
	elif what is Dictionary: text = "%s %s" % [what.verb, (what.name as String).to_lower()]
	elif what is Node:
		text = (what as Node).get_meta("prompt", "Open")
		sub = (what as Node).get_meta("sub", "")
	if gad != _lit:
		if _lit and is_instance_valid(_lit): _lit.highlight(false)
		_lit = gad
		if _lit: _lit.highlight(true)


static func _status(s: Station) -> String:
	if s.wrong_item >= 0: return "It has no use for %s" % DB.ITEMS[DB.item_ids[s.wrong_item]].name.to_lower()
	if s.state == Station.St.STARVED:
		var miss := []
		for k: int in s.need:
			if s.in_buf[k] < s.need[k]: miss.append(DB.ITEMS[DB.item_ids[k]].name.to_lower())
		if not miss.is_empty(): return "Waiting for %s" % " and ".join(miss)
	if s.state == Station.St.WORKING and s.powered < 0.99: return "Working slowly: not enough power"
	return Station.STATE_TEXT[s.state]


func use() -> void:
	if what == null: return
	if what is Gadget:
		if not usable:
			Sfx.play("error", 0.35)
			return
		G.hud.minigame.start(what)
		G.flags["gadget"] = true
		clear()
	elif what is Building:
		G.hud.screens.open_station(what)
	elif what is Dictionary:
		var info: Dictionary = what
		G.world.flora.do_pick(info)
		G.add_hearts(info.hearts)
		Fx.burst(G.main, info.pos, "leaf", 10, 0.7)
		Fx.text(G.main, info.pos + Vector3(0, 0.5, 0), "+%d" % info.hearts, Color("ff9ab0"), 56, 0.7)
		Sfx.play("pick", 0.6)
		G.player.swing()
	elif what is Node and (what as Node).has_method("use"):
		(what as Node).call("use")
