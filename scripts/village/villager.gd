class_name Villager
extends Node3D
## One islander: walks where the village's plan sends them, acts it out, chats, waves and answers when spoken to.

var village: Village
var index := 0
var nick := ""
var job := ""
var kid := false
var home := 0                       # house slot
var carrier := false
var plan := {}                      # {k: key, p: spot, look: point to face, pose: what to do there}
var there := false
var inside := false
var speed_now := 0.0
var hold: Node3D
var chat_t := 0.0
var chat_with: Villager
var chat_cd := randf_range(4, 14)
var talk_t := 0.0
var wave_t := 0.0
var greeted := 0.0
var _r: Dictionary
var _tool: Node3D
var _bubble: Label3D
var _bubble_t := 0.0
var _t := randf() * 50.0
var _step := 0.0
var _area: Area3D
var _best := 1e9                    # closest we have been to the goal, and for how long no closer
var _stuck := 0.0


func _ready() -> void:
	_r = VillageMeshes.person(index + village.isle * 5, job, village.cold)
	add_child(_r.root)
	if kid: (_r.root as Node3D).scale = Vector3.ONE * 0.68
	var tl := VillageMeshes.tool(job)
	if not tl.v.is_empty():
		_tool = tl.node()
		_tool.position = Vector3(0, -0.38, 0.04)
		(_r.arms[1] as Node3D).add_child(_tool)
	_area = Area3D.new()
	_area.collision_layer = DB.L_INTERACT
	_area.collision_mask = 0
	_area.monitoring = false
	_area.set_meta("pickup", self)
	var cs := CollisionShape3D.new()
	var cp := CapsuleShape3D.new()
	cp.radius = 0.42
	cp.height = 1.7 if not kid else 1.2
	cs.shape = cp
	cs.position.y = cp.height * 0.5
	_area.add_child(cs)
	add_child(_area)
	_bubble = Label3D.new()
	_bubble.font = load("res://assets/fonts/LilitaOne.ttf")
	_bubble.font_size = 44
	_bubble.outline_size = 16
	_bubble.pixel_size = 0.0042
	_bubble.width = 620
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_bubble.modulate = Color("fff6e2")
	_bubble.outline_modulate = Color("3d2a20")
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.no_depth_test = true
	_bubble.position.y = 1.32 if kid else 1.9
	_bubble.visibility_range_end = 26
	add_child(_bubble)
	set_meta("prompt", "Talk to %s" % nick)
	set_meta("sub", "%s of %s" % ["Kid" if kid else job.capitalize(), Isles.title(village.isle)])


func say(s: String, secs := 0.0) -> void:
	_bubble.text = s
	_bubble_t = secs if secs > 0.0 else 2.2 + s.length() * 0.055
	if visible: Sfx.at("crumb", global_position, 0.5, 0.75 + (index * 37 % 10) * 0.07 + (0.5 if kid else 0.0), 0.1)


## The player presses E.
func use() -> void:
	_stop_chat()
	talk_t = 4.5
	G.flags["talked"] = true
	var key := "n%d_%d" % [village.isle, index]
	if not G.flags.has(key):
		G.flags[key] = true
		G.add_hearts(3)
		Fx.burst(G.main, global_position + Vector3(0, 1.7, 0), "heart", 6, 0.7)
		say("I'm %s! %s" % [nick, village.line(self)])
	else: say(village.line(self))
	wave_t = 1.2
	talk_t = _bubble_t


## Be where the hour says, at once.
func appear() -> void:
	_stop_chat()
	if hold: hold.queue_free()
	hold = null
	plan = {}
	inside = false
	_area.process_mode = Node.PROCESS_MODE_INHERIT
	position = village.plan_for(self).p


func start_chat(o: Villager, secs: float) -> void:
	chat_with = o
	chat_t = secs
	chat_cd = randf_range(18, 40)


func _stop_chat() -> void:
	if chat_with and is_instance_valid(chat_with) and chat_with.chat_with == self:
		chat_with.chat_with = null
		chat_with.chat_t = 0.0
	chat_with = null
	chat_t = 0.0


func step(dt: float) -> void:
	_t += dt
	_bubble_t -= dt
	if _bubble_t <= 0.0: _bubble.text = ""
	else: _bubble.pixel_size = 0.0042 * clampf(global_position.distance_to(G.player.global_position) / 7.0, 0.42, 1.6)
	chat_cd -= dt
	wave_t -= dt
	greeted -= dt
	talk_t -= dt
	speed_now = 0.0
	var pose := "stand"
	var np := village.plan_for(self)
	if np.k != plan.get("k", ""):
		there = false
		_best = 1e9
		_stuck = 0.0
	plan = np
	if talk_t > 0.0: _turn(village.to_local(G.player.global_position), dt)
	elif chat_t > 0.0 and chat_with and is_instance_valid(chat_with):
		chat_t -= dt
		_turn(chat_with.position, dt)
		if _bubble_t <= 0.0 and chat_with._bubble_t <= 0.0 and randf() < dt * 1.4: say((Isles.CHAT if village.fed() else Isles.CHAT_HUNGRY).pick_random(), 1.5)
		pose = "chat"
		if chat_t <= 0.0: _stop_chat()
	else:
		if not there or plan.get("live", false): there = _walk(plan.p, plan.get("v", 1.0) * (2.7 if kid else 1.75) * (1.0 if village.fed() else 0.72), dt)
		if there:
			if plan.has("look"): _turn(plan.look, dt)
			pose = plan.pose
			village.arrived(self)
	var gone: bool = there and plan.pose == "inside" and talk_t <= 0.0
	if gone != inside:
		inside = gone
		visible = not gone
		_area.process_mode = Node.PROCESS_MODE_DISABLED if gone else Node.PROCESS_MODE_INHERIT
	if not inside: _pose(pose, dt)


func _turn(p: Vector3, dt: float) -> void:
	var to := p - position
	if Vector2(to.x, to.z).length() > 0.1: rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-dt * 8.0))


func _walk(p: Vector3, v: float, dt: float) -> bool:
	var me := Vector2(position.x, position.z)
	var goal := Vector2(p.x, p.z)
	var left := me.distance_to(goal)
	if left < 0.16:
		position.y = lerpf(position.y, p.y, 1.0 - exp(-dt * 10.0))
		return true
	if left < _best - 0.2:
		_best = left
		_stuck = 0.0
	else: _stuck += dt
	var dir := (goal - me) / left
	for o in village.blocks:
		if _stuck > 8.0 and not plan.get("live", false): break     # no way round found: squeeze through
		var c := Vector2(o.x, o.y)
		if c.distance_to(goal) < o.z + 0.15: continue         # that is where we are going
		var rel := c - me
		var d := maxf(rel.length(), 0.01)
		if d > o.z + 1.0 or d - o.z > left or dir.dot(rel) <= 0.0: continue
		var side := rel.orthogonal() / d
		if side.dot(dir) < 0.0: side = -side
		dir = (side - rel / d * clampf(o.z + 0.45 - d, 0.0, 1.0) * 1.6).normalized()
	me += dir * minf(v * dt, left)
	speed_now = v
	position = Vector3(me.x, village.w.data.height_at(me.x, me.y) + 0.02, me.y)
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), 1.0 - exp(-dt * 9.0))
	return false


func _pose(pose: String, dt: float) -> void:
	var root: Node3D = _r.root
	var torso: Node3D = _r.torso
	var head: Node3D = _r.head
	var sc := 0.68 if kid else 1.0
	_step += dt * speed_now * (5.6 if not kid else 7.0)
	var k := clampf(speed_now / 1.6, 0.0, 1.0)
	var sw := sin(_step) * 0.65 * k
	var leg := [sw, -sw]
	var arm := [Vector3(-sw * 0.9, 0, -0.08), Vector3(sw * 0.9, 0, 0.08)]
	var y := absf(cos(_step)) * 0.04 * k
	var lean := 0.05 * k
	var nod := sin(_t * 0.9) * 0.05
	var spin := 0.0
	var show_tool := false
	if speed_now <= 0.0: match pose:
		"sit", "eat", "mope":
			leg = [-1.45, -1.45]
			y = -0.16 if not kid else 0.02
			if pose == "eat":
				arm[1] = Vector3(-1.5 - maxf(0.0, sin(_t * 3.4)) * 0.75, 0.35, 0)
				arm[0] = Vector3(-0.95, -0.2, 0)
				nod = 0.12 + sin(_t * 9.0) * 0.05
			elif pose == "mope":
				arm = [Vector3(-1.0, 0.5, 0), Vector3(-1.0, -0.5, 0)]
				nod = 0.45
		"hoe", "sweep":
			show_tool = true
			var s := sin(_t * (3.6 if pose == "hoe" else 4.4))
			arm = [Vector3(-0.9 - s * 0.35, 0.3, 0), Vector3(-0.8 - s * 0.4, -0.3 + (s * 0.3 if pose == "sweep" else 0.0), 0)]
			lean = 0.25 + s * 0.08
		"hammer":
			show_tool = true
			var s := fmod(_t * 1.7, 1.0)
			arm[1] = Vector3(-2.3 + (1.3 * minf(1.0, s * 5.0) if s < 0.5 else 1.3 * (1.0 - (s - 0.5) * 2.0)), 0, 0)
			lean = 0.12
			if s < dt * 1.7 + 0.001 and visible: Sfx.at("knock", global_position, 0.22, 1.2, 0.1)
		"stir":
			show_tool = true
			arm[1] = Vector3(-1.05 + sin(_t * 2.6) * 0.2, 0, cos(_t * 2.6) * 0.25)
			lean = 0.1
		"water":
			show_tool = true
			arm[1] = Vector3(-0.95 + sin(_t * 1.5) * 0.12, sin(_t * 0.8) * 0.4, 0)
		"music":
			show_tool = true
			arm = [Vector3(-1.0, 0.7, -0.2), Vector3(-0.75 + sin(_t * 11.0) * 0.14, -0.5, 0)]
			lean = sin(_t * 3.0) * 0.05
			nod = sin(_t * 6.0) * 0.1
		"serve": arm = [Vector3(-0.8 + sin(_t * 1.8) * 0.2, 0.2, 0), Vector3(-0.8 - sin(_t * 1.8) * 0.2, -0.2, 0)]
		"knock": arm[1] = Vector3(-1.4 + sin(_t * 14.0) * 0.15 * float(fmod(_t, 2.4) < 0.7), 0, 0)
		"dance":
			var b := _t * 5.4
			y = absf(sin(b)) * 0.13
			leg = [sin(b) * 0.4, -sin(b) * 0.4]
			arm = [Vector3(-2.5 + sin(b) * 0.4, 0, -0.35), Vector3(-2.5 - sin(b) * 0.4, 0, 0.35)]
			spin = sin(b * 0.5) * 0.5
		"cheer":
			var b := _t * 7.0 + index
			y = absf(sin(b)) * 0.22
			arm = [Vector3(-2.8 + sin(b * 1.3) * 0.25, 0, -0.3), Vector3(-2.8 - sin(b * 1.3) * 0.25, 0, 0.3)]
		"watch":
			nod = -0.55
			arm[1] = Vector3(-2.35, 0.55, 0)
		"chat":
			arm[index % 2] = Vector3(-0.7 + sin(_t * 4.0) * 0.35, 0.2, 0)
			nod = sin(_t * 3.2) * 0.09
		"sad":
			lean = 0.16
			nod = 0.35
	if hold: arm = [Vector3(-1.35, 0.18, 0), Vector3(-1.35, -0.18, 0)]
	elif wave_t > 0.0: arm[0] = Vector3(-2.75, 0, -0.3 + sin(_t * 12.0) * 0.35)
	if talk_t > 0.0: nod = -0.05 + sin(_t * 5.0) * 0.05
	if _tool: _tool.visible = show_tool and not hold
	var f := 1.0 - exp(-dt * 13.0)
	for i in 2:
		(_r.legs[i] as Node3D).rotation.x = lerp_angle((_r.legs[i] as Node3D).rotation.x, leg[i], f)
		(_r.arms[i] as Node3D).rotation = (_r.arms[i] as Node3D).rotation.lerp(arm[i], f)
	root.position.y = lerpf(root.position.y, y * sc, 1.0 - exp(-dt * 22.0))
	root.rotation.y = lerpf(root.rotation.y, spin, f)
	torso.rotation.x = lerpf(torso.rotation.x, lean, f)
	head.rotation.x = lerpf(head.rotation.x, nod, f)
