class_name Hud
extends CanvasLayer
## Everything on screen during play.

const HOT_DEFAULT := ["farm", "belt", "pylon", "well", "kettle", "", "", "", ""]

var root: Control
var minigame: Minigame
var screens: Screens
var goggles := false
var hot: Array = HOT_DEFAULT.duplicate()
var hide_hand := false

var _hunger: ProgressBar
var _hunger_l: Label
var _hearts: Label
var _seeds: Label
var _seeds_box: Control
var _power: Label
var _power_icon: TextureRect
var _order: VBoxContainer
var _order_rows := {}
var _order_name: Label
var _pantry: PanelContainer
var _pantry_t: Label
var _pantry_b: ProgressBar
var _pantry_s: Label
var _goal: PanelContainer
var _goal_title: Label
var _goal_text: Label
var _slots: Array[PanelContainer] = []
var _prompt: HBoxContainer
var _prompt_l: Label
var _prompt_s: Label
var _build: PanelContainer
var _build_t: Label
var _build_c: Label
var _build_n: VBoxContainer
var _build_k: HBoxContainer
var _toasts: VBoxContainer
var _bubble: PanelContainer
var _bubble_l: Label
var _crumb: TextureRect
var _bubble_t := 0.0
var _queue: Array = []
var _over: Control
var _fuel := 0.0
var _hearts_shown := 0.0
var _play: Control
var _place: Label
var _place_t := 0.0
var _place_name := ""
var _tick := 0.0
var _build_key := ""


func _ready() -> void:
	layer = 5
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UI.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_over = Control.new()
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	root.add_child(_over)
	_play = Control.new()
	_play.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_play)
	_top()
	_right()
	_bottom()
	_crumb_box()
	minigame = Minigame.new()
	root.add_child(minigame)
	screens = Screens.new()
	root.add_child(screens)
	_toasts = UI.vbox(8)
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toasts.offset_top = 146
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toasts)
	G.toast.connect(toast)
	G.said.connect(say)
	G.hearts_changed.connect(func(_t: int, d: int) -> void: _float_hearts(d))
	G.progressed.connect(refresh_order)
	G.region_done.connect(func(_i: int) -> void: refresh_order())


func play_visible(on: bool) -> void:
	_play.visible = on
	_over.visible = on


# ------------------------------------------------------------------ building the layout

func _top() -> void:
	var c := UI.card(UI.CREAM, 24, 12, 8)
	c.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.offset_top = 18
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UI.vbox(4)
	c.add_child(v)
	var h := UI.hbox(12)
	h.add_child(UI.label("WORLD HUNGER", 20, UI.INK2, true))
	h.add_child(UI.space())
	_hunger_l = UI.label("100%", 24, UI.INK, true)
	h.add_child(_hunger_l)
	v.add_child(h)
	_hunger = UI.bar(1.0, UI.RED, 18)
	_hunger.custom_minimum_size.x = 440
	v.add_child(_hunger)
	_play.add_child(c)
	var l := UI.card(UI.CREAM, 24, 12, 8)
	l.position = Vector2(24, 18)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lh := UI.hbox(8)
	l.add_child(lh)
	lh.add_child(UI.icon("heart", 38))
	_hearts = UI.label("0", 32, UI.INK, true)
	lh.add_child(_hearts)
	_seeds_box = UI.hbox(6)
	var gap := Control.new(); gap.custom_minimum_size.x = 8
	_seeds_box.add_child(gap)
	_seeds_box.add_child(UI.icon("seed", 32))
	_seeds = UI.label("0", 26, UI.INK, true)
	_seeds_box.add_child(_seeds)
	lh.add_child(_seeds_box)
	var gap2 := Control.new(); gap2.custom_minimum_size.x = 8
	lh.add_child(gap2)
	_power_icon = UI.icon("bolt", 30)
	lh.add_child(_power_icon)
	_power = UI.label("0 / 40 kW", 22, UI.INK2, true)
	lh.add_child(_power)
	_play.add_child(l)


func _right() -> void:
	var v := UI.vbox(12)
	v.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	v.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	v.offset_right = -24
	v.offset_top = 18
	v.custom_minimum_size.x = 330
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play.add_child(v)
	var c := UI.card(UI.CREAM, 22, 16, 8)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(c)
	var ov := UI.vbox(6)
	c.add_child(ov)
	ov.add_child(UI.label("NOW FEEDING", 16, UI.INK2, true))
	_order_name = UI.label("", 26, UI.INK, true)
	ov.add_child(_order_name)
	_order = UI.vbox(6)
	ov.add_child(_order)
	_pantry = UI.card(UI.CREAM, 22, 16, 8)
	_pantry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pantry.visible = false
	v.add_child(_pantry)
	var pv := UI.vbox(4)
	_pantry.add_child(pv)
	_pantry_t = UI.label("", 20, UI.INK, true)
	pv.add_child(_pantry_t)
	_pantry_b = UI.bar(0, UI.ORANGE, 14)
	pv.add_child(_pantry_b)
	_pantry_s = UI.label("", 17, UI.INK2)
	pv.add_child(_pantry_s)
	_goal = UI.card(UI.NIGHT, 22, 16, 8)
	_goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_goal)
	var gv := UI.vbox(4)
	_goal.add_child(gv)
	_goal_title = UI.label("", 22, UI.GOLD, true)
	gv.add_child(_goal_title)
	_goal_text = UI.label("", 19, UI.CREAM, false, true)
	_goal_text.custom_minimum_size.x = 296
	gv.add_child(_goal_text)


func _bottom() -> void:
	var v := UI.vbox(12)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.offset_bottom = -18
	v.alignment = BoxContainer.ALIGNMENT_END
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play.add_child(v)
	_prompt = UI.hbox(12)
	_prompt.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt.add_child(UI.key("use", 26))
	var pv := UI.vbox(0)
	_prompt_l = UI.over("", 28, Color.WHITE, true)
	_prompt_s = UI.over("", 20, Color("ffe9b8"))
	pv.add_child(_prompt_l)
	pv.add_child(_prompt_s)
	_prompt.add_child(pv)
	v.add_child(_prompt)
	_build = UI.card(UI.CREAM, 22, 14, 8)
	_build.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_build.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bv := UI.vbox(4)
	_build.add_child(bv)
	var bh := UI.hbox(10)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	_build_t = UI.label("", 26, UI.INK, true)
	bh.add_child(_build_t)
	bh.add_child(UI.icon("heart", 26))
	_build_c = UI.label("", 26, UI.INK, true)
	bh.add_child(_build_c)
	bv.add_child(bh)
	_build_n = UI.vbox(0)
	bv.add_child(_build_n)
	_build_k = UI.hbox(8)
	_build_k.alignment = BoxContainer.ALIGNMENT_CENTER
	bv.add_child(_build_k)
	v.add_child(_build)
	var hb := UI.hbox(8)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(hb)
	for i in 9:
		var s := PanelContainer.new()
		s.custom_minimum_size = Vector2(74, 74)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(s)
		_slots.append(s)
	refresh_hotbar()


func _crumb_box() -> void:
	var h := UI.hbox(4)
	h.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	h.grow_vertical = Control.GROW_DIRECTION_BEGIN
	h.offset_left = 20
	h.offset_bottom = -20
	h.alignment = BoxContainer.ALIGNMENT_BEGIN
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play.add_child(h)
	_crumb = UI.icon("crumb", 118)
	_crumb.size_flags_vertical = Control.SIZE_SHRINK_END
	h.add_child(_crumb)
	_bubble = UI.card(Color.WHITE, 22, 16, 8)
	_bubble.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_l = UI.label("", 21, UI.INK, false, true)
	_bubble_l.custom_minimum_size.x = 330
	_bubble.add_child(_bubble_l)
	h.add_child(_bubble)
	_crumb.visible = false
	_bubble.visible = false


# ------------------------------------------------------------------ updates

func refresh_hotbar() -> void:
	var b: Builder = G.main.builder if G.main else null
	for i in 9:
		var s := _slots[i]
		UI.clear(s)
		var id: String = hot[i]
		var sel := b != null and b.active() and b.id == id and id != "" and b.mode != Builder.M.DISMANTLE
		s.add_theme_stylebox_override("panel", UI.box(UI.CREAM if sel else Color(1, 0.96, 0.88, 0.82), 16, 4, 4 if sel else 0, UI.ORANGE, 5))
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(c)
		if id != "":
			var ic := UI.icon(id, 60)
			ic.position = Vector2(4, 4)
			ic.size = Vector2(58, 58)
			if not G.unlocked(id): ic.modulate = Color(0, 0, 0, 0.25)
			c.add_child(ic)
		var n := UI.label(str(i + 1), 17, UI.INK2, true)
		n.position = Vector2(4, -2)
		c.add_child(n)


func set_slot(i: int, id: String) -> void:
	for k in 9:
		if hot[k] == id: hot[k] = hot[i]
	hot[i] = id
	refresh_hotbar()


func refresh_order() -> void:
	UI.clear(_order)
	_order_rows.clear()
	if G.tier >= DB.REGIONS.size():
		_order_name.text = "Everyone!"
		_order.add_child(UI.label("Nobody on Earth is hungry. Keep the rockets coming if you like.", 18, UI.INK2, false, true))
		return
	var r := G.region()
	_order_name.text = r.name
	for k: String in r.need:
		var h := UI.hbox(8)
		h.add_child(UI.icon(k, 36))
		var v := UI.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var top := UI.hbox(4)
		top.add_child(UI.label(DB.item_name(k), 18))
		top.add_child(UI.space())
		var n := UI.label("", 18, UI.INK, true)
		top.add_child(n)
		v.add_child(top)
		var b := UI.bar(0, UI.GREEN, 10)
		v.add_child(b)
		h.add_child(v)
		_order.add_child(h)
		var have: int = mini(G.given.get(k, 0), r.need[k])
		n.text = "%d / %d" % [have, r.need[k]]
		b.value = float(have) / r.need[k]


func set_goal(title: String, text: String) -> void:
	if _goal_title.text == title and _goal_text.text == text: return
	_goal.visible = title != ""
	_goal_title.text = title
	_goal_text.text = text
	UI.pop(_goal)


func _float_hearts(d: int) -> void:
	if not _play.visible: return
	var l := UI.over(("+%d" if d > 0 else "%d") % d, 30, Color("ff9ab0") if d > 0 else Color("ffd9c9"), true)
	l.position = Vector2(70, 84)
	_play.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", 120.0, 0.9).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)


func toast(text: String, kind := "info") -> void:
	if _toasts.get_child_count() > 3: _toasts.get_child(0).queue_free()
	for c in _toasts.get_children():
		if c.get_meta("t", "") == text: return
	var col: Color = {"bad": UI.RED, "good": UI.GREEN, "gold": Color("d99a12")}.get(kind, UI.NIGHT)
	var p := UI.card(col, 18, 12, 6)
	p.set_meta("t", text)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(UI.label(text, 22, Color.WHITE, true))
	_toasts.add_child(p)
	p.modulate.a = 0
	var t := p.create_tween()
	t.tween_property(p, "modulate:a", 1.0, 0.15)
	t.tween_interval(1.6 if kind == "bad" else 3.4)
	t.tween_property(p, "modulate:a", 0.0, 0.4)
	t.tween_callback(p.queue_free)


func say(text: String, _mood := "happy") -> void:
	if _queue.size() < 5: _queue.append(text)


func _speak(dt: float) -> void:
	if _bubble_t > 0.0:
		_bubble_t -= dt
		_bubble_l.visible_ratio = minf(1.0, _bubble_l.visible_ratio + dt * 42.0 / maxf(_bubble_l.text.length(), 1))
		if _bubble_l.visible_ratio < 1.0: Sfx.play("crumb", 0.22, 1.2, 0.25)
		if _bubble_t <= 0.0 and _queue.is_empty():
			_crumb.visible = false
			_bubble.visible = false
	elif not _queue.is_empty():
		_bubble_l.text = _queue.pop_front()
		_bubble_l.visible_ratio = 0.0
		_bubble_t = 3.2 + _bubble_l.text.length() * 0.055
		_crumb.visible = true
		_bubble.visible = true
		UI.pop(_bubble)


func _process(dt: float) -> void:
	if G.factory == null or G.player == null or not _play.visible: return
	_speak(dt)
	var hu := G.hunger()
	_hunger.value = lerpf(_hunger.value, hu / 100.0, 1.0 - exp(-dt * 3.0))
	_hunger_l.text = "%.1f%%" % hu if hu > 0.0 else "ZERO!"
	_hearts_shown = lerpf(_hearts_shown, G.hearts, 1.0 - exp(-dt * 10.0))
	if absf(_hearts_shown - G.hearts) < 1.0: _hearts_shown = G.hearts
	_hearts.text = DB.fmt(_hearts_shown)
	_seeds_box.visible = G.seeds > 0
	_seeds.text = str(G.seeds)
	var sup := 0.0
	var dem := 0.0
	for n in G.factory.grid.nets:
		sup += n.supply
		dem += n.demand
	_power.text = "%d / %d kW" % [dem, sup]
	_power.add_theme_color_override("font_color", UI.RED if dem > sup else UI.INK2)
	var it: Interactor = G.main.interactor
	var b: Builder = G.main.builder
	_prompt.visible = it.text != "" and not b.active() and not minigame.active()
	if _prompt.visible:
		_prompt_l.text = it.text
		_prompt_s.text = it.sub
		_prompt_s.visible = it.sub != ""
		_prompt.modulate.a = 1.0 if it.usable else 0.65
	_build.visible = b.active()
	if b.active(): _refresh_build(b)
	_tick -= dt
	if _tick <= 0.0:
		_tick = 0.5
		var pn: String = G.world.place_name(G.player.global_position.x, G.player.global_position.z)
		var vl: Village = G.main.travel.village
		_pantry.visible = vl != null
		_slots[0].get_parent().modulate.a = 1.0 if vl == null else 0.0
		if vl:
			var left := G.minutes_left(vl.isle)
			_pantry_t.text = "%s pantry" % Isles.title(vl.isle)
			_pantry_b.value = clampf(left / 10.0, 0.0, 1.0)
			_pantry_s.text = "%s  ·  %d neighbours, %d houses" % ["Empty!" if left <= 0.0 else ("Food for %d min" % int(ceilf(left))), vl.people.size(), vl.built]
		if pn != _place_name:
			_place_name = pn
			_show_place(pn)
	_slots[0].get_parent().visible = not minigame.active()
	_over.queue_redraw()


func _show_place(n: String) -> void:
	if _place: _place.queue_free()
	_place = UI.over(n, 40, Color("fff4d6"), true)
	_place.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_place.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_place.offset_top = 210
	_play.add_child(_place)
	_place.modulate.a = 0
	var t := _place.create_tween()
	t.tween_property(_place, "modulate:a", 1.0, 0.5)
	t.tween_interval(1.8)
	t.tween_property(_place, "modulate:a", 0.0, 0.9)


func _refresh_build(b: Builder) -> void:
	var rem := b.mode == Builder.M.DISMANTLE
	_build_t.text = "Dismantle" if rem else DB.BUILDINGS[b.id].name
	_build_c.text = str(b.cost) if b.cost > 0 else ""
	_build_c.get_parent().get_child(1).visible = b.cost > 0
	_build_c.add_theme_color_override("font_color", UI.INK if G.can_afford(b.cost) else UI.RED)
	var key := "%d%s%s%s" % [b.mode, b.why, b.notes, b.start != null]
	if key == _build_key: return
	_build_key = key
	UI.clear(_build_n)
	for n: Array in b.notes:
		var col: Color = n[1]
		var l := UI.label(n[0], 19, UI.INK2 if col == UI.CREAM else col.darkened(0.25))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_build_n.add_child(l)
	if b.why != "":
		var l := UI.label(b.why, 20, UI.RED, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_build_n.add_child(l)
	UI.clear(_build_k)
	var keys := [["LMB", "Remove" if rem else ("Connect" if b.mode == Builder.M.BELT else "Place")]]
	if b.mode == Builder.M.PLACE: keys += [["Wheel", "Turn"], [Settings.key_name("rotate"), "90°"], [Settings.key_name("free"), "No snapping"]]
	if b.mode == Builder.M.BELT and b.start: keys += [["Wheel", "Turn pole"], ["%s %s" % [Settings.key_name("raise"), Settings.key_name("lower")], "Pole height"]]
	keys.append(["RMB", "Back" if b.mode == Builder.M.BELT and b.start else "Stop"])
	for k: Array in keys:
		_build_k.add_child(UI.key_text(k[0], 16))
		_build_k.add_child(UI.label(k[1], 17, UI.INK2))


# ------------------------------------------------------------------ crosshair, goggles, compass

func _draw_over() -> void:
	if G.player == null or minigame.active() or G.player.frozen: return
	var pl: Player = G.player
	var c := _over.size / 2
	_over.draw_circle(c, 5, Color(0.1, 0.07, 0.05, 0.45))
	_over.draw_circle(c, 3, Color.WHITE)
	if pl.has_jet() and pl.fuel < 0.99:
		_over.draw_arc(c, 26, PI * 0.5, PI * 0.5 + TAU * pl.fuel, 32, UI.ORANGE, 6, true)
	_compass()
	if goggles and G.isle < 0: _goggles()


func _compass() -> void:
	var pl: Player = G.player
	var y := 120.0
	var cx := _over.size.x / 2
	var w := 220.0
	_over.draw_style_box(UI.box(Color(0.17, 0.12, 0.09, 0.45), 12, 0), Rect2(cx - w, y - 13, w * 2, 26))
	var f := UI.fat()
	var here := pl.global_position
	for q: Array in [["N", 0.0], ["E", -PI / 2], ["S", PI], ["W", PI / 2]]:
		var d := wrapf(q[1] - pl.yaw, -PI, PI)
		if absf(d) < 1.1: _over.draw_string(f, Vector2(cx - d / 1.2 * w - 10, y + 7), q[0], HORIZONTAL_ALIGNMENT_CENTER, 20, 20, Color(1, 0.96, 0.86, 0.9))
	var marks := []
	var tr: Travel = G.main.travel
	if tr.bird.state == Bird.St.WAITING: marks.append(["bird", tr.bird.global_position])
	if tr.village: marks.append(["launchpad", tr.village.spot(Village.PAD)])
	elif G.factory.pad: marks.append(["launchpad", G.factory.pad.global_position])
	if G.factory.cannery and not tr.village: marks.append(["cannery", G.factory.cannery.global_position])
	for m: Array in marks:
		var to: Vector3 = m[1] - here
		if Vector2(to.x, to.z).length() < 12.0: continue
		var d := clampf(wrapf(atan2(-to.x, -to.z) - pl.yaw, -PI, PI), -1.1, 1.1)
		var t := UI.icon_tex(m[0])
		if t: _over.draw_texture_rect(t, Rect2(cx - d / 1.2 * w - 17, y - 17, 34, 34), false)


func _goggles() -> void:
	var cam := G.player.cam as Camera3D
	var f := UI.fat()
	_over.draw_rect(Rect2(Vector2.ZERO, _over.size), Color(0.1, 0.55, 0.6, 0.08))
	var list := []
	for b in G.factory.buildings:
		if not b is Station: continue
		var p := b.global_position + Vector3(0, b.def.size.y * 0.8 + 0.6, 0)
		var d := p.distance_to(cam.global_position)
		if d < 60.0 and not cam.is_position_behind(p): list.append([d, b, p])
	list.sort_custom(func(a: Array, c: Array) -> bool: return a[0] > c[0])
	for q: Array in list:
		var s := q[1] as Station
		var p := cam.unproject_position(q[2])
		var k := clampf(14.0 / q[0], 0.55, 1.0)
		var w := 190.0 * k
		var col: Color = Station.STATE_COL[s.state]
		_over.draw_style_box(UI.box(Color(0.13, 0.14, 0.2, 0.88), 12, 0, 3, col), Rect2(p.x - w / 2, p.y - 66 * k, w, 66 * k))
		var up := s.uptime
		_over.draw_string(f, Vector2(p.x - w / 2, p.y - 40 * k), "%d%% busy" % (up * 100), HORIZONTAL_ALIGNMENT_CENTER, w, int(22 * k), Color("8fe08a") if up > 0.85 else (Color("ffd15c") if up > 0.45 else Color("ff8d6b")))
		var line := "%.0f/min" % (s.per_minute() * up)
		if s.state != Station.St.WORKING: line = ["", "needs input", "blocked", "no power"][s.state]
		_over.draw_string(f, Vector2(p.x - w / 2, p.y - 16 * k), line, HORIZONTAL_ALIGNMENT_CENTER, w, int(18 * k), Color.WHITE)
		if s.zest > 0.02: _over.draw_rect(Rect2(p.x - w / 2 + 8, p.y - 9 * k, (w - 16) * s.zest, 4 * k), UI.GOLD)
	for t in G.factory.belts:
		var p := t.path.sample(t.length / 2).origin + Vector3(0, 0.7, 0)
		var d := p.distance_to(cam.global_position)
		if d > 34.0 or cam.is_position_behind(p) or t.length < 2.0: continue
		var s := cam.unproject_position(p)
		var lf := t.load_factor()
		var col := Color("ff8d6b") if t.stalled and lf > 0.7 else Color("9fd8ff")
		_over.draw_string_outline(f, s - Vector2(60, 0), "%d%% full" % (lf * 100), HORIZONTAL_ALIGNMENT_CENTER, 120, 17, 6, Color(0.1, 0.1, 0.15, 0.8))
		_over.draw_string(f, s - Vector2(60, 0), "%d%% full" % (lf * 100), HORIZONTAL_ALIGNMENT_CENTER, 120, 17, col)


func save_data() -> Dictionary: return {"hot": hot}
func load_data(d: Dictionary) -> void:
	var h: Array = d.get("hot", HOT_DEFAULT)
	for i in 9: hot[i] = str(h[i]) if i < h.size() and (str(h[i]) == "" or DB.BUILDINGS.has(str(h[i]))) else ""
	refresh_hotbar()
