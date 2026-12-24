class_name Avatar
extends Node3D
## The chef-engineer seen in third person (and as a shadow in first person).

var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var torso: Node3D
var head: Node3D
var pack: Node3D
var meshes: Array[MeshInstance3D] = []
var _t := 0.0


func _ready() -> void:
	var blue := Color("3f7fb8")
	var white := Color("faf6ee")
	var skin := Color("e9b48c")
	for s: float in [-1.0, 1.0]:
		var l := _limb(Vector3(s * 0.13, 0.78, 0), self)
		var lp := LP.new()
		lp.box(Vector3(0, -0.62, 0), Vector3(0.2, 0.64, 0.22), blue, 0.04)
		lp.box(Vector3(0, -0.78, 0.04), Vector3(0.22, 0.18, 0.34), Color("6b4326"), 0.04)
		_put(lp, l)
		legs.append(l)
	torso = _limb(Vector3(0, 0.74, 0), self)
	var t := LP.new()
	t.box(Vector3.ZERO, Vector3(0.52, 0.3, 0.32), blue, 0.07)
	t.box(Vector3(0, 0.24, 0), Vector3(0.54, 0.38, 0.34), white, 0.09)
	t.box(Vector3(0, 0.2, 0.15), Vector3(0.34, 0.3, 0.06), blue, 0.02)
	for s: float in [-0.13, 0.13]:
		t.box(Vector3(s, 0.44, 0.02), Vector3(0.07, 0.2, 0.36), blue, 0.01)
		t.cbox(Vector3(s, 0.47, 0.19), Vector3(0.06, 0.06, 0.03), Color("ffc93c"))
	t.cbox(Vector3(0, 0.62, 0), Vector3(0.36, 0.1, 0.36), Color("e2504c"), 0.04)
	t.cbox(Vector3(0.05, 0.54, 0.17), Vector3(0.13, 0.15, 0.05), Color("e2504c"), 0.02)
	_put(t, torso)
	pack = _limb(Vector3(0, 0.3, -0.24), torso)
	var pk := LP.new()
	for s: float in [-0.12, 0.12]:
		pk.cyl(Vector3(s, -0.18, 0), 0.1, 0.1, 0.4, 8, Color("f58a1f"), 0.03)
		pk.cone(Vector3(s, 0.22, 0), 0.1, 0.13, 8, Color("5fbf4d"))
		pk.cyl(Vector3(s, -0.28, 0), 0.09, 0.05, 0.1, 8, Color("4a5260"))
	_put(pk, pack)
	pack.visible = false
	for s: float in [-1.0, 1.0]:
		var a := _limb(Vector3(s * 0.34, 0.56, 0), torso)
		var lp := LP.new()
		lp.box(Vector3(0, -0.34, 0), Vector3(0.15, 0.38, 0.17), white, 0.04)
		lp.box(Vector3(0, -0.5, 0), Vector3(0.14, 0.18, 0.15), Color("f3c94b"), 0.04)
		_put(lp, a)
		arms.append(a)
	head = _limb(Vector3(0, 0.68, 0), torso)
	var h := LP.new()
	h.box(Vector3(0, 0, 0), Vector3(0.36, 0.34, 0.34), skin, 0.09)
	h.box(Vector3(0, 0.12, -0.05), Vector3(0.4, 0.22, 0.32), Color("5a3825"), 0.07)
	for s: float in [-0.08, 0.08]: h.cbox(Vector3(s, 0.18, 0.172), Vector3(0.045, 0.07, 0.015), Color("20283a"))
	h.cbox(Vector3(0, 0.12, 0.185), Vector3(0.06, 0.05, 0.05), LP.shade(skin, 0.93), 0.02)
	h.cbox(Vector3(0, 0.055, 0.172), Vector3(0.1, 0.02, 0.01), Color("a5563f"))
	h.cyl(Vector3(0, 0.32, 0), 0.19, 0.2, 0.17, 10, Color.WHITE)
	h.ball(Vector3(0, 0.56, 0), Vector3(0.27, 0.15, 0.27), Color.WHITE, 1, Color("dfe4ea"), 0.05, 3)
	_put(h, head)


func _limb(p: Vector3, parent: Node3D) -> Node3D:
	var n := Node3D.new()
	n.position = p
	parent.add_child(n)
	return n


func _put(lp: LP, parent: Node3D) -> void:
	var m := lp.node()
	parent.add_child(m)
	meshes.append(m)


func set_shadow_only(on: bool) -> void:
	for m in meshes:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func animate(dt: float, speed: float, grounded: bool, swim: bool, pitch: float) -> void:
	_t += dt * (3.0 + speed * 1.45)
	var k := clampf(speed / 5.0, 0.0, 1.3)
	var sw := sin(_t) * 0.75 * k
	if not grounded and not swim: sw = 0.5
	if swim: sw = sin(_t * 1.5) * 0.4
	legs[0].rotation.x = lerpf(legs[0].rotation.x, sw, 1.0 - exp(-dt * 14.0))
	legs[1].rotation.x = lerpf(legs[1].rotation.x, -sw, 1.0 - exp(-dt * 14.0))
	arms[0].rotation = Vector3(-sw * 0.9, 0, -0.1)
	arms[1].rotation = Vector3(sw * 0.9, 0, 0.1)
	torso.position.y = 0.74 + absf(cos(_t)) * 0.05 * k + sin(_t * 0.6) * 0.008
	torso.rotation.x = lerpf(torso.rotation.x, 0.09 * k + (0.9 if swim else 0.0), 1.0 - exp(-dt * 8.0))
	head.rotation.x = -pitch * 0.6
