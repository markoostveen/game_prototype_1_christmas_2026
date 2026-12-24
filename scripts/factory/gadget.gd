class_name Gadget
extends Node3D
## The hands-on part of a station. The player's minigame drives `pose`; `apply` turns skill into Zest.

var host: Building
var kind := "charge"            # charge mash stir plunge timing simon balance pet lever
var title := ""
var verb := "Use"
var hint := ""
var eye := Vector3(0, 1.75, 2.0)
var look := Vector3(0, 1.1, 0)
var parts: Array[GeometryInstance3D] = []
var pose := Callable()          # pose.call(value 0..1, phase) while in use
var idle_pose := Callable()     # idle_pose.call(dt) otherwise
var on_result := Callable()     # overrides the default Zest reward
var blocker := Callable()       # returns "" when usable, else the reason
var in_use := false
var reward := 1.0
var body: StaticBody3D


func setup(b: Building, k: String, title_: String, verb_: String, hint_: String) -> Gadget:
	host = b
	kind = k
	title = title_
	verb = verb_
	hint = hint_
	return self


func hit_box(p: Vector3, s: Vector3) -> void:
	if host.ghost: return
	body = StaticBody3D.new()
	body.collision_layer = DB.L_INTERACT
	body.collision_mask = 0
	body.set_meta("gadget", self)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = s
	cs.shape = bx
	cs.position = p
	body.add_child(cs)
	add_child(body)


func add_part(m: MeshInstance3D, p := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	m.position = p
	(parent if parent else self).add_child(m)
	parts.append(m)
	return m


func highlight(on: bool) -> void:
	for p in parts: p.material_overlay = Mats.highlight() if on else null


func idle(dt: float) -> void:
	if not in_use and idle_pose.is_valid(): idle_pose.call(dt)


func blocked() -> String:
	if blocker.is_valid(): return blocker.call()
	if host is Station and (host as Station).zest >= 0.97: return "Zest is already bubbling over"
	return ""


## score 0..1
func apply(score: float) -> void:
	if on_result.is_valid():
		on_result.call(score)
	elif host is Station:
		(host as Station).add_zest((0.18 + 0.5 * score) * reward)
