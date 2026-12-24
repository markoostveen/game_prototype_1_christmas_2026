class_name Cables
extends MeshInstance3D
## Sagging power lines between grid nodes and machines.

var factory: Factory
var _seen := -1


func _process(_dt: float) -> void:
	if factory == null or factory.grid.version == _seen: return
	_seen = factory.grid.version
	var lp := LP.new()
	for l: Array in factory.grid.links: _cable(lp, l[0].power_socket(), l[1].power_socket(), 0.045, Color("2f3541"))
	for l: Array in factory.grid.hooks: _cable(lp, l[0].power_socket(), l[1].power_socket(), 0.03, Color("3d4656"))
	mesh = lp.build() if lp.v.size() > 0 else null


func _cable(lp: LP, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var d := a.distance_to(b)
	if d < 0.3: return
	var n := clampi(int(d / 2.5), 4, 12)
	var pts := []
	for i in n + 1:
		var f := float(i) / n
		pts.append(a.lerp(b, f) - Vector3(0, 4.0 * f * (1.0 - f) * (0.25 + d * 0.035), 0))
	lp.tube(pts, r, 4, col)
