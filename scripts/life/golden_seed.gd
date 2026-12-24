class_name GoldenSeed
extends Node3D
## Floats, glows, hums. Walk into it to take it.

var index := 0
var _t := randf() * TAU
var _m: MeshInstance3D
var _got := false


func _ready() -> void:
	var lp := LP.new()
	lp.ball(Vector3.ZERO, Vector3(0.2, 0.32, 0.12), LP.glow(Color("ffcf3a"), 0.75), 1)
	lp.cone(Vector3(0, 0.26, 0), 0.07, 0.16, 5, LP.glow(Color("fff0a8"), 0.9))
	_m = lp.node()
	add_child(_m)
	var beam := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.02; cy.bottom_radius = 0.16; cy.height = 5; cy.radial_segments = 8; cy.cap_top = false; cy.cap_bottom = false
	beam.mesh = cy
	beam.position.y = 2.2
	beam.material_override = Mats.unlit(Color(1.0, 0.85, 0.3, 0.16), true)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	var p := Fx.plume(self, Vector3.ZERO, [Color(1, 0.9, 0.4, 0), Color(1, 0.93, 0.5, 1), Color(1, 0.85, 0.3, 0)], 8, 0.14, 0.7, 1.6, 70.0, "star")
	p.emitting = true


func _process(dt: float) -> void:
	if G.player == null: return
	var d := global_position.distance_to(G.player.global_position + Vector3(0, 0.9, 0))
	visible = d < 140.0
	if d > 50.0: return
	_t += dt
	_m.rotation.y += dt * 1.8
	_m.position.y = sin(_t * 2.0) * 0.12
	if d < 14.0 and fmod(_t, 1.6) < dt: Sfx.at("hum", global_position, 0.5, 1.0, 0.0)
	if d < 1.7 and not _got:
		_got = true
		G.taken_seeds.append(index)
		G.add_seed(1)
		Fx.burst(G.main, global_position, "spark", 40, 1.3)
		Sfx.play("seed", 0.8, 1.0, 0.0)
		G.toast.emit("Golden seed! %d of %d" % [G.taken_seeds.size(), G.world.data.seeds.size()], "gold")
		G.once("seed", "A golden seed! The very last level of any machine upgrade needs one of those.")
		queue_free()
