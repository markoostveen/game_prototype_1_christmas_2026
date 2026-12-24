class_name PowerGrid
extends RefCounted
## Pylons, generators and the cannery link up by distance; machines hang off the nearest node.

class Net:
	var supply := 0.0
	var demand := 0.0
	var members := 0
	func ratio() -> float:
		if demand <= 0.0: return 1.0
		return clampf(supply / demand, 0.0, 1.0)


var nets: Array[Net] = []
var net_of := {}               # Building -> Net
var links: Array = []          # [Building, Building] node to node, tree edges only
var hooks: Array = []          # [node Building, machine Building]
var dirty := true
var version := 0
var _nodes: Array[Building] = []


func rebuild(buildings: Array[Building]) -> void:
	dirty = false
	version += 1
	nets.clear(); net_of.clear(); links.clear(); hooks.clear(); _nodes.clear()
	for b in buildings:
		if b.is_power_node(): _nodes.append(b)
	var n := _nodes.size()
	var par: Array[int] = []
	for i in n: par.append(i)
	# minimum spanning forest keeps the cables tidy
	var edges := []
	for i in n:
		for j in range(i + 1, n):
			var d := _nodes[i].global_position.distance_to(_nodes[j].global_position)
			if d <= DB.PYLON_LINK: edges.append([d, i, j])
	edges.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in edges:
		var a := _root(par, e[1])
		var b := _root(par, e[2])
		if a != b:
			par[a] = b
			links.append([_nodes[e[1]], _nodes[e[2]]])
	var by_root := {}
	for i in n:
		var r := _root(par, i)
		if not by_root.has(r):
			var net := Net.new()
			by_root[r] = net
			nets.append(net)
		net_of[_nodes[i]] = by_root[r]
	for b in buildings:
		if b.is_power_node() or not b.needs_power(): continue
		var near := nearest_node(b.global_position, b.half.length() * 0.5)
		if near:
			net_of[b] = net_of[near]
			hooks.append([near, b])
	update(buildings)


func _root(par: Array[int], i: int) -> int:
	while par[i] != i:
		par[i] = par[par[i]]
		i = par[i]
	return i


func nearest_node(p: Vector3, extra := 0.0) -> Building:
	var best: Building = null
	var bd := DB.PYLON_REACH + extra
	for q in _nodes:
		var d := Vector2(q.global_position.x - p.x, q.global_position.z - p.z).length()
		if d < bd:
			bd = d
			best = q
	return best


## Re-read supply and demand (wind and sun change, upgrades happen).
func update(buildings: Array[Building]) -> void:
	for t in nets:
		t.supply = 0.0; t.demand = 0.0; t.members = 0
	for b in buildings:
		var t: Net = net_of.get(b)
		if t == null: continue
		t.supply += b.power_gen()
		if b.needs_power():
			t.demand += b.power_draw()
			t.members += 1
	for b in buildings:
		if not b.needs_power(): continue
		var t: Net = net_of.get(b)
		b.powered = t.ratio() if t != null and t.supply > 0.0 else 0.0
