class_name SupplyPod
extends Node3D
## A crashed lunchbox from the old days. Crack it open for hearts.

var index := 0
var opened := false
var _lid: MeshInstance3D
var _beam: MeshInstance3D


func _ready() -> void:
	rotation = Vector3(deg_to_rad(9), index * 1.7, deg_to_rad(-13))
	var lp := LP.new()
	lp.box(Vector3(0, -0.25, 0), Vector3(1.7, 1.05, 1.15), Color("e2504c"), 0.16)
	lp.box(Vector3(0, 0.05, 0), Vector3(1.74, 0.2, 1.19), Color("f6ead2"), 0.04)
	lp.prism(Vector3(0, 0.35, 0.58), LP.heart_poly(0.2), 0.06, Color("fff6e2"))
	for k in 7:
		lp.ball(Vector3(cos(k * 0.9) * 1.25, -0.2, sin(k * 0.9) * 1.0), Vector3(0.4, 0.28, 0.36), Color("8a6a48"), 0)
	add_child(lp.node())
	var l := LP.new()
	l.box(Vector3(0, 0, 0.57), Vector3(1.72, 0.4, 1.17), Color("e2504c"), 0.14)
	l.tube([Vector3(-0.35, 0.36, 0.57), Vector3(-0.35, 0.58, 0.57), Vector3(0.35, 0.58, 0.57), Vector3(0.35, 0.36, 0.57)], 0.05, 5, Color("3b4452"))
	_lid = l.node()
	_lid.position = Vector3(0, 0.8, -0.57)
	add_child(_lid)
	_beam = MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.7; cy.bottom_radius = 0.35; cy.height = 46; cy.radial_segments = 8; cy.cap_top = false; cy.cap_bottom = false
	_beam.mesh = cy
	_beam.top_level = true
	_beam.material_override = Mats.unlit(Color(1.0, 0.45, 0.4, 0.13), true)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_beam.global_position = global_position + Vector3(0, 23, 0)
	var b := StaticBody3D.new()
	b.collision_layer = DB.L_BUILD | DB.L_INTERACT
	b.collision_mask = 0
	b.set_meta("pickup", self)
	b.set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.7, 1.5, 1.2)
	cs.shape = bx
	cs.position.y = 0.45
	b.add_child(cs)
	add_child(b)
	set_meta("prompt", "Crack open the supply pod")
	if opened: _set_open()


func _set_open() -> void:
	opened = true
	_lid.rotation.x = -1.9
	_beam.visible = false
	set_meta("prompt", "")


func use() -> void:
	if opened: return
	opened = true
	G.opened_crates.append(index)
	var n := 40 + 35 * G.opened_crates.size()
	G.add_hearts(n)
	_beam.visible = false
	set_meta("prompt", "")
	create_tween().tween_property(_lid, "rotation:x", -1.9, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.burst(G.main, global_position + Vector3(0, 1, 0), "heart", 26, 1.4)
	Fx.burst(G.main, global_position + Vector3(0, 1, 0), "confetti", 40, 0.6)
	Sfx.play("crate", 0.8)
	G.toast.emit("Supply pod: %d hearts!" % n, "gold")
