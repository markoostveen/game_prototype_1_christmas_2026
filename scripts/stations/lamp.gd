class_name LampPost
extends Building

var light: OmniLight3D


func _visual() -> void:
	var lp := LP.new()
	var c := Color("2f5d50")
	lp.cyl(Vector3.ZERO, 0.32, 0.26, 0.3, 8, c, 0.05)
	lp.cyl(Vector3(0, 0.3, 0), 0.1, 0.08, 3.2, 7, c)
	lp.cyl(Vector3(0, 3.45, 0), 0.2, 0.3, 0.5, 6, LP.glow(Color("ffd98a")))
	lp.cyl(Vector3(0, 3.95, 0), 0.42, 0.08, 0.3, 6, c)
	add_child(lp.node())
	solid(Vector3.ZERO, Vector3(0.35, 3.6, 0.35))
	if ghost: return
	light = OmniLight3D.new()
	light.position.y = 3.6
	light.light_color = Color("ffcf87")
	light.omni_range = 13
	light.light_energy = 0
	light.distance_fade_enabled = true
	light.distance_fade_begin = 60
	add_child(light)


func animate(dt: float) -> void:
	if light and factory.world and factory.world.sky:
		light.light_energy = move_toward(light.light_energy, 2.4 * factory.world.sky.night, dt * 2.0)
		light.visible = light.light_energy > 0.01
