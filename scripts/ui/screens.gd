class_name Screens
extends Control
## Modal screens: build menu, station panel, tablet, pause, settings, title and the ending.

var open := ""
var _dim: ColorRect
var _box: Control
var _b: Building
var _live: Array[Callable] = []
var _tab := "world"
var _cat := "food"
var _sel := ""
var _t := 0.0
var _map_tex: ImageTexture
var _back := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.color = Color(0.14, 0.09, 0.07, 0.42)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.visible = false
	_dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and open in ["build", "station", "tablet", "travel"]: close())
	add_child(_dim)


func is_open() -> bool: return open != ""


func close() -> void:
	if open == "": return
	var was := open
	open = ""
	_live.clear()
	if _box: _box.queue_free()
	_box = null
	_dim.visible = false
	_b = null
	get_tree().paused = false
	if was != "title": Sfx.play("ui_close", 0.4)
	G.main.capture(true)


func _show(id: String, c: Control, dim := true, pause := false) -> void:
	if _box: _box.queue_free()
	_live.clear()
	open = id
	_box = CenterContainer.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_box.add_child(c)
	_dim.visible = dim
	get_tree().paused = pause
	G.main.capture(false)
	UI.pop.call_deferred(c)


func _process(dt: float) -> void:
	if open == "": return
	_t -= dt
	if _t > 0.0: return
	_t = 0.1
	if open == "station" and not is_instance_valid(_b):
		close()
		return
	for f in _live: f.call()


func _head(title: String, icon := "") -> HBoxContainer:
	var h := UI.hbox(12)
	if icon != "": h.add_child(UI.icon(icon, 52))
	h.add_child(UI.label(title, 38, UI.INK, true))
	h.add_child(UI.space())
	var x := UI.button("X", close, UI.RED, 22)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(x)
	return h


# ------------------------------------------------------------------ build menu

func open_build() -> void:
	if _sel == "" or not DB.BUILDINGS.has(_sel): _sel = "farm"
	var c := UI.card(UI.CREAM, 28, 26, 24)
	c.custom_minimum_size = Vector2(1240, 760)
	_show("build", c)
	Sfx.play("ui_open", 0.5)
	_fill_build(c)


func _fill_build(c: PanelContainer) -> void:
	UI.clear(c)
	var v := UI.vbox(16)
	c.add_child(v)
	v.add_child(_head("Build"))
	var tabs := UI.hbox(8)
	v.add_child(tabs)
	for q: Dictionary in DB.CATEGORIES:
		tabs.add_child(UI.button(q.name, func() -> void:
			_cat = q.id
			for id: String in DB.BUILDINGS:
				if DB.BUILDINGS[id].cat == _cat and not DB.BUILDINGS[id].get("hidden", false): _sel = id; break
			_fill_build(c), UI.ORANGE if q.id == _cat else Color("cbb48a"), 22))
	var h := UI.hbox(22)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(760, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	sc.add_child(grid)
	var side := UI.card(UI.CREAM2, 20, 20, 0)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(side)
	for id: String in DB.BUILDINGS:
		var d: Dictionary = DB.BUILDINGS[id]
		if d.cat != _cat or d.get("hidden", false): continue
		grid.add_child(_tile(id, side))
	_fill_side(side, _sel)


func _tile(id: String, side: PanelContainer) -> Button:
	var d: Dictionary = DB.BUILDINGS[id]
	var on := G.unlocked(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(178, 178)
	for q: Array in [["normal", Color.WHITE], ["hover", Color("ffeec9")], ["pressed", Color("ffe0a8")]]:
		b.add_theme_stylebox_override(q[0], UI.box(q[1] if on else Color("e9dcc0"), 18, 8, 3, UI.ORANGE if q[0] != "normal" else Color("ecdab4")))
	var v := UI.vbox(2)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 8; v.offset_bottom = -8
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var ic := UI.icon(id, 96)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not on: ic.modulate = Color(0.2, 0.15, 0.1, 0.35)
	v.add_child(ic)
	var n := UI.label(d.name if on else "???", 18, UI.INK, true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	var h := UI.hbox(4)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	if on:
		h.add_child(UI.icon("heart", 20))
		h.add_child(UI.label("%d%s" % [d.cost, " / 2 m" if DB.belt_mk(id) > 0 else ""], 18, UI.INK if G.can_afford(d.cost) else UI.RED, true))
	else: h.add_child(UI.label("Feed %s" % DB.REGIONS[d.tier - 1].name, 15, UI.INK2))
	v.add_child(h)
	b.mouse_entered.connect(func() -> void:
		_sel = id
		Sfx.play("ui_hover", 0.25)
		_fill_side(side, id))
	b.pressed.connect(func() -> void:
		if on: _pick(id)
		else: Sfx.play("error", 0.4))
	return b


func _pick(id: String) -> void:
	close()
	if not id in G.hud.hot:
		var free: int = (G.hud.hot as Array).find("")
		if free >= 0: G.hud.set_slot(free, id)
	G.main.builder.choose(id)


func _fill_side(side: PanelContainer, id: String) -> void:
	UI.clear(side)
	var d: Dictionary = DB.BUILDINGS[id]
	var on := G.unlocked(id)
	var v := UI.vbox(10)
	side.add_child(v)
	var ic := UI.icon(id, 170)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not on: ic.modulate = Color(0.2, 0.15, 0.1, 0.35)
	v.add_child(ic)
	v.add_child(UI.label(d.name if on else "Still a secret", 30, UI.INK, true))
	v.add_child(UI.label(d.desc if on else "Unlocks once %s has been fed." % DB.REGIONS[maxi(d.tier - 1, 0)].name, 19, UI.INK2, false, true))
	if on:
		for r: Dictionary in d.get("recipes", []):
			if not G.recipe_unlocked(r): continue
			var h := UI.recipe_row(r, 34)
			h.add_child(UI.space())
			h.add_child(UI.label("%.0f / min" % (60.0 / r.time * r.n), 18, UI.INK2, true))
			v.add_child(h)
		if d.power > 0.0: v.add_child(_stat("bolt", "Needs %d kW" % d.power))
		if d.has("gen"): v.add_child(_stat("bolt", "Makes up to %d kW" % d.gen))
		v.add_child(UI.space())
		var hk := UI.hbox(6)
		hk.add_child(UI.key_text("1-9", 16))
		hk.add_child(UI.label("puts it in that hotbar slot", 16, UI.INK2))
		v.add_child(hk)


func _stat(icon: String, s: String) -> HBoxContainer:
	var h := UI.hbox(6)
	h.add_child(UI.icon(icon, 26))
	h.add_child(UI.label(s, 19, UI.INK))
	return h


# ------------------------------------------------------------------ station panel

func open_station(b: Building) -> void:
	_b = b
	var c := UI.card(UI.CREAM, 28, 26, 24)
	c.custom_minimum_size = Vector2(980 if b is Station else 620, 0)
	_show("station", c)
	_b = b
	Sfx.play("ui_open", 0.5)
	_fill_station(c)


func _fill_station(c: PanelContainer) -> void:
	UI.clear(c)
	_live.clear()
	var b := _b
	var v := UI.vbox(16)
	c.add_child(v)
	v.add_child(_head(b.title(), b.id))
	if b is Station:
		var s := b as Station
		var h := UI.hbox(24)
		v.add_child(h)
		var left := UI.vbox(12)
		left.custom_minimum_size.x = 440
		h.add_child(left)
		_recipes(left, s, c)
		_buffers(left, s)
		var right := UI.vbox(10)
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(right)
		_upgrades(right, s, c)
	elif b is Sorter:
		_sorter(v, b as Sorter)
	else:
		if b.def.desc != "": v.add_child(UI.label(b.def.desc, 20, UI.INK2, false, true))
		if b is Launchpad:
			v.add_child(UI.label("Next rocket flies to %s" % Isles.title(G.target()), 24, UI.INK, true))
			v.add_child(UI.button("Choose an island", func() -> void: open_tablet("isles"), UI.BLUE, 22))
	if not b is Station:
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 40)
		v.add_child(g)
		_live.append(func() -> void:
			UI.clear(g)
			for r: Array in b.info():
				g.add_child(UI.label(r[0], 21, UI.INK2))
				g.add_child(UI.label(r[1], 21, UI.INK, true)))
	for f in _live: f.call()


func _recipes(v: VBoxContainer, s: Station, c: PanelContainer) -> void:
	var rs: Array = s.def.recipes
	if rs.size() > 1:
		v.add_child(UI.label("Crop", 20, UI.INK2, true))
		var h := UI.hbox(8)
		v.add_child(h)
		for r: Dictionary in rs:
			if not G.recipe_unlocked(r): continue
			var b := UI.button("", func() -> void:
				if s.recipe.id != r.id:
					s.set_recipe(r.id)
					Sfx.play("ui_pick", 0.6)
				_fill_station(c), UI.ORANGE if s.recipe.id == r.id else Color("dcc69c"))
			b.icon = UI.icon_tex(r.out)
			b.expand_icon = true
			b.text = DB.item_name(r.out)
			b.custom_minimum_size = Vector2(140, 58)
			h.add_child(b)
	else: v.add_child(UI.recipe_row(s.recipe, 46))


func _buffers(v: VBoxContainer, s: Station) -> void:
	var st := UI.hbox(8)
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(18, 18)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	st.add_child(dot)
	var sl := UI.label("", 22, UI.INK, true)
	st.add_child(sl)
	v.add_child(st)
	var pb := UI.bar(0, UI.ORANGE, 18)
	v.add_child(pb)
	var rows := UI.vbox(6)
	v.add_child(rows)
	var labels := {}
	for k: int in s.need:
		var h := UI.hbox(8)
		h.add_child(UI.icon(DB.item_ids[k], 34))
		h.add_child(UI.label(DB.item_name(DB.item_ids[k]), 20))
		h.add_child(UI.space())
		labels[k] = UI.label("", 20, UI.INK, true)
		h.add_child(labels[k])
		rows.add_child(h)
	var ho := UI.hbox(8)
	ho.add_child(UI.icon(DB.item_ids[s.out_item], 34))
	ho.add_child(UI.label("Ready to go", 20))
	ho.add_child(UI.space())
	var ol := UI.label("", 20, UI.INK, true)
	ho.add_child(ol)
	rows.add_child(ho)
	var zh := UI.hbox(8)
	zh.add_child(UI.label("Zest", 22, UI.INK, true))
	var zb := UI.bar(0, UI.GOLD, 18)
	zb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zh.add_child(zb)
	var zl := UI.label("", 20, UI.INK, true)
	zh.add_child(zl)
	v.add_child(zh)
	v.add_child(UI.label("Fill it by working the %s." % s.def.gadget.to_lower() if s.def.gadget != "Clover the cow" else "Fill it by petting Clover.", 17, UI.INK2))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 36)
	v.add_child(g)
	_live.append(func() -> void:
		dot.add_theme_stylebox_override("panel", UI.box(Station.STATE_COL[s.state], 9, 0))
		sl.text = Interactor._status(s)
		pb.value = s.progress if s.busy else 0.0
		for k: int in labels:
			if s.in_buf.has(k): labels[k].text = "%d / %d" % [s.in_buf[k], s.cap(k)]
		ol.text = "%d / %d" % [s.out_buf, s.out_cap()]
		zb.value = s.zest
		zl.text = "+%d%% speed" % (s.zest * 100)
		UI.clear(g)
		var rs := [["Makes now", "%.1f / min" % s.per_minute()], ["Busy lately", "%d%%" % (s.uptime * 100)], ["Power", "%.0f kW (%d%% supplied)" % [s.power_draw(), maxf(s.powered, 0) * 100]], ["Made so far", DB.fmt(s.made)]]
		for r: Array in rs + s.info():
			g.add_child(UI.label(r[0], 19, UI.INK2))
			g.add_child(UI.label(r[1], 19, UI.INK, true)))


func _upgrades(v: VBoxContainer, s: Station, c: PanelContainer) -> void:
	v.add_child(UI.label("Upgrades", 26, UI.INK, true))
	for k: String in DB.UPGRADES:
		var u: Dictionary = DB.UPGRADES[k]
		var p := UI.card(UI.CREAM2, 16, 14, 0)
		v.add_child(p)
		var h := UI.hbox(12)
		p.add_child(h)
		var tv := UI.vbox(2)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(tv)
		var th := UI.hbox(8)
		th.add_child(UI.label(u.name, 22, UI.INK, true))
		for i in 3:
			var d := Panel.new()
			d.custom_minimum_size = Vector2(16, 16)
			d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			d.add_theme_stylebox_override("panel", UI.box(UI.GREEN if i < s.lv[k] else Color("d9c59c"), 8, 0))
			th.add_child(d)
		tv.add_child(th)
		tv.add_child(UI.label(u.desc, 17, UI.INK2, false, true))
		var cost := s.upgrade_cost(k)
		if cost < 0:
			h.add_child(UI.label("MAX", 24, UI.GREEN, true))
			continue
		var seed_ := s.upgrade_needs_seed(k)
		var b := UI.button("%d" % cost, func() -> void:
			if seed_ and G.seeds < 1 and not G.sandbox:
				Sfx.play("error", 0.5)
				G.toast.emit("The last level needs a golden seed", "bad")
				return
			if not G.spend(cost):
				Sfx.play("error", 0.5)
				G.toast.emit("Not enough hearts", "bad")
				return
			if seed_ and not G.sandbox: G.add_seed(-1)
			s.lv[k] += 1
			s.invested += cost
			s.upgraded(k)
			s.popped = 1.0
			G.factory.grid.dirty = true
			Sfx.play("upgrade", 0.8)
			Fx.burst(G.main, s.global_position + Vector3(0, 2.5, 0), "spark", 40, 1.6)
			_fill_station(c), UI.GREEN)
		b.icon = UI.icon_tex("seed" if seed_ else "heart")
		b.expand_icon = true
		b.custom_minimum_size = Vector2(130, 54)
		b.disabled = not G.can_afford(cost)
		h.add_child(b)


func _sorter(v: VBoxContainer, s: Sorter) -> void:
	v.add_child(UI.label("Choose what leaves by each lane.", 20, UI.INK2))
	var names := ["Straight on", "Right side", "Left side"]
	for i in 3:
		var h := UI.hbox(10)
		var l := UI.label(names[i], 22, UI.INK, true)
		l.custom_minimum_size.x = 140
		h.add_child(l)
		var o := OptionButton.new()
		o.custom_minimum_size = Vector2(300, 56)
		o.add_theme_constant_override("icon_max_width", 34)
		var opts := ["any", "off"] + Array(DB.item_ids)
		for k: String in opts:
			o.add_item({"any": "Anything else", "off": "Closed"}.get(k, DB.ITEMS[k].name if DB.ITEMS.has(k) else k))
			if DB.ITEMS.has(k): o.set_item_icon(o.item_count - 1, UI.icon_tex(k))
		o.selected = opts.find(s.filters[i])
		o.item_selected.connect(func(ix: int) -> void:
			s.set_filter(i, opts[ix])
			Sfx.play("ui_pick", 0.5))
		h.add_child(o)
		v.add_child(h)


# ------------------------------------------------------------------ tablet

func open_tablet(tab := "") -> void:
	if tab != "": _tab = tab
	var c := UI.card(UI.CREAM, 28, 26, 24)
	c.custom_minimum_size = Vector2(1280, 800)
	_show("tablet", c)
	Sfx.play("ui_open", 0.5)
	_fill_tablet(c)


func _fill_tablet(c: PanelContainer) -> void:
	UI.clear(c)
	_live.clear()
	var v := UI.vbox(16)
	c.add_child(v)
	var h := UI.hbox(8)
	for q: Array in [["world", "World"], ["stats", "Production"], ["isles", "Islands"], ["map", "Map"], ["pals", "Friends"], ["help", "How to play"]]:
		h.add_child(UI.button(q[1], func() -> void:
			_tab = q[0]
			_fill_tablet(c), UI.ORANGE if _tab == q[0] else Color("cbb48a"), 24))
	h.add_child(UI.space())
	h.add_child(UI.button("X", close, UI.RED, 22))
	v.add_child(h)
	match _tab:
		"world": _tab_world(v)
		"stats": _tab_stats(v)
		"map": _tab_map(v)
		"isles":
			G.flags["isles"] = true
			_isle_cards(v, func() -> void: _fill_tablet(c), false)
		"pals": _tab_pals(v)
		"help": _tab_help(v)
	for f in _live: f.call()


func _tab_world(v: VBoxContainer) -> void:
	var top := UI.hbox(12)
	top.add_child(UI.label("%s people fed" % DB.fmt(G.people_fed()), 32, UI.INK, true))
	top.add_child(UI.space())
	top.add_child(UI.label("%d rockets launched" % G.launches, 22, UI.INK2, true))
	v.add_child(top)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := UI.vbox(10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for i in DB.REGIONS.size():
		var r: Dictionary = DB.REGIONS[i]
		var done := i < G.tier
		var now := i == G.tier
		var p := UI.card(Color("dff0c8") if done else (Color.WHITE if now else UI.CREAM2), 18, 14, 0)
		list.add_child(p)
		var h := UI.hbox(16)
		p.add_child(h)
		var t := UI.vbox(2)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(t)
		t.add_child(UI.label("%s  ·  %s people" % [r.name, DB.fmt(r.pop)] if i <= G.tier else r.name, 24, UI.INK if i <= G.tier else UI.INK2, true))
		t.add_child(UI.label(r.thanks if done else (r.text if now else "Comes after %s." % DB.REGIONS[i - 1].name), 18, UI.INK2, false, true))
		if now:
			var un := UI.hbox(6)
			un.add_child(UI.label("Reward:", 17, UI.INK2, true))
			for u: Dictionary in DB.unlocks_at(i + 1): un.add_child(UI.icon(u.id, 34))
			t.add_child(un)
		var n := UI.hbox(14)
		h.add_child(n)
		for k: String in r.need:
			n.add_child(UI.icon(k, 42))
			n.add_child(UI.label("Done" if done else ("%d / %d" % [mini(G.given.get(k, 0), r.need[k]), r.need[k]] if now else str(r.need[k])), 20, UI.GREEN if done else UI.INK, true))


func _tab_stats(v: VBoxContainer) -> void:
	v.add_child(UI.label("Per minute, over the last minute", 20, UI.INK2))
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 34)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	_live.append(func() -> void:
		if g.get_child_count() > 0 and Engine.get_process_frames() % 30 != 0: return
		UI.clear(g)
		for t: String in ["", "Food", "Made", "Used", "Balance", "Made in total"]: g.add_child(UI.label(t, 19, UI.INK2, true))
		var any := false
		for i in DB.item_ids.size():
			if G.factory.total_made[i] == 0: continue
			any = true
			var m := G.factory.made_per_min(i)
			var u := G.factory.used_per_min(i)
			g.add_child(UI.icon(DB.item_ids[i], 38))
			g.add_child(UI.label(DB.item_name(DB.item_ids[i]), 21))
			g.add_child(UI.label("%.0f" % m, 21, UI.INK, true))
			g.add_child(UI.label("%.0f" % u, 21, UI.INK, true))
			g.add_child(UI.label("%+.0f" % (m - u), 21, UI.GREEN if m >= u else UI.RED, true))
			g.add_child(UI.label(DB.fmt(G.factory.total_made[i]), 21, UI.INK2, true))
		if not any: g.add_child(UI.label("", 20)); g.add_child(UI.label("Nothing yet. Build a farm!", 21)))


func _tab_map(v: VBoxContainer) -> void:
	if _map_tex == null or _map_tex.get_meta("seed", -1) != G.world.data.seed_value:
		_map_tex = bake_map(G.world.data)
		_map_tex.set_meta("seed", G.world.data.seed_value)
	var h := UI.hbox(24)
	v.add_child(h)
	var m := Control.new()
	m.custom_minimum_size = Vector2(660, 660)
	h.add_child(m)
	m.draw.connect(func() -> void:
		m.draw_texture_rect(_map_tex, Rect2(0, 0, 660, 660), false)
		var k := 660.0 / WorldData.SIZE
		var at := func(p: Vector3) -> Vector2: return Vector2(p.x - G.world.position.x + WorldData.HALF, p.z - G.world.position.z + WorldData.HALF) * k
		var vl: Village = G.main.travel.village
		if vl:
			for r in vl.spots: m.draw_rect(Rect2((r.position + Vector2.ONE * WorldData.HALF) * k, r.size * k), Color("c8453a"))
			m.draw_texture_rect(UI.icon_tex("launchpad"), Rect2((Village.PAD + Vector2.ONE * WorldData.HALF) * k - Vector2(16, 16), Vector2(32, 32)), false)
		for b in G.factory.buildings:
			if vl: break
			var c: Vector2 = at.call(b.global_position)
			var col := UI.BLUE if b is Pylon else (UI.ORANGE if b is Station else Color("8a6d55"))
			m.draw_set_transform(c, -b.global_rotation.y)
			m.draw_rect(Rect2(-b.half.x * k - 1, -b.half.y * k - 1, b.half.x * 2 * k + 2, b.half.y * 2 * k + 2), col)
		m.draw_set_transform(Vector2.ZERO)
		for i in G.world.data.crates.size():
			if i in G.opened_crates or vl: continue
			var c: Vector2 = at.call(G.world.data.crates[i])
			m.draw_circle(c, 8, Color.WHITE)
			m.draw_circle(c, 6, UI.RED)
		for q in G.main.pals.all:
			if q.met() and not vl: m.draw_texture_rect(UI.icon_tex(q.kind), Rect2(at.call(q.home) - Vector2(15, 15), Vector2(30, 30)), false)
		for q: Building in [G.factory.pad, G.factory.cannery]:
			if q and not vl: m.draw_texture_rect(UI.icon_tex(q.id), Rect2(at.call(q.global_position) - Vector2(20, 20), Vector2(40, 40)), false)
		var p: Vector2 = at.call(G.player.global_position)
		var d := Vector2(-sin(G.player.yaw), -cos(G.player.yaw))
		var s := Vector2(-d.y, d.x)
		m.draw_colored_polygon(PackedVector2Array([p + d * 17, p - d * 9 + s * 11, p - d * 9 - s * 11]), Color.WHITE)
		m.draw_colored_polygon(PackedVector2Array([p + d * 12, p - d * 6 + s * 7, p - d * 6 - s * 7]), UI.PINK))
	_live.append(m.queue_redraw)
	var t := UI.vbox(10)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	if G.isle >= 0:
		t.add_child(UI.label(Isles.title(G.isle), 30, UI.INK, true))
		t.add_child(UI.label(DB.REGIONS[G.isle].text, 20, UI.INK2, false, true))
		return
	t.add_child(UI.label("Your island", 30, UI.INK, true))
	t.add_child(UI.label("Island number %d" % G.world.data.seed_value, 20, UI.INK2))
	t.add_child(UI.label("Red dots are crashed supply pods. Crack them open for hearts.", 20, UI.INK2, false, true))
	t.add_child(UI.label("Golden seeds glow and hum. They are not on this map, that would be cheating.", 20, UI.INK2, false, true))
	t.add_child(UI.label("Seeds found: %d / %d" % [G.taken_seeds.size(), G.world.data.seeds.size()], 22, UI.INK, true))
	t.add_child(UI.label("Pods opened: %d / %d" % [G.opened_crates.size(), G.world.data.crates.size()], 22, UI.INK, true))


static func bake_map(d: WorldData) -> ImageTexture:
	var n := 512
	var img := Image.create(n, n, true, Image.FORMAT_RGB8)
	var step := WorldData.SIZE / n
	for y in n:
		for x in n:
			var wx := (x + 0.5) * step - WorldData.HALF
			var wz := (y + 0.5) * step - WorldData.HALF
			var h := d.height_at(wx, wz)
			var c: Color
			if h < 0.0: c = Color("7fd3e6").lerp(Color("3f9fd0"), clampf(-h / 5.0, 0, 1))
			else:
				c = d.cimg.get_pixel(clampi(int((wx + WorldData.HALF) / WorldData.TEXEL), 0, WorldData.TEX - 1), clampi(int((wz + WorldData.HALF) / WorldData.TEXEL), 0, WorldData.TEX - 1))
				var sl := d.height_at(wx + 1.5, wz + 1.5) - h
				c = c.lightened(clampf(sl * 0.22, 0, 0.3)) if sl > 0 else c.darkened(clampf(-sl * 0.22, 0, 0.4))
			img.set_pixel(x, y, Color(c.r, c.g, c.b))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func open_travel() -> void:
	var c := UI.card(UI.CREAM, 28, 26, 24)
	c.custom_minimum_size = Vector2(1180, 0)
	_show("travel", c)
	Sfx.play("ui_open", 0.5)
	_fill_travel(c)


func _fill_travel(c: PanelContainer) -> void:
	UI.clear(c)
	_live.clear()
	var v := UI.vbox(14)
	c.add_child(v)
	v.add_child(_head("Where to?", "bird"))
	_isle_cards(v, func() -> void: _fill_travel(c), true)


## One row per island: how they are doing, fly there, send rockets there.
func _isle_cards(v: VBoxContainer, refill: Callable, can_fly: bool) -> void:
	v.add_child(UI.label("Rockets follow your current goal unless you pick an island here. Fed islands grow and send thank-you hearts." + ("" if can_fly else "  Press %s to call the bird." % Settings.key_name("bird")), 19, UI.INK2, false, true))
	var auto := UI.hbox(10)
	auto.add_child(UI.label("Rockets fly to:  %s%s" % [Isles.title(G.target()), " (automatic)" if G.dest < 0 else ""], 22, UI.INK, true))
	if G.dest >= 0:
		auto.add_child(UI.button("Back to automatic", func() -> void:
			G.dest = -1
			Sfx.play("ui_pick", 0.5)
			refill.call(), UI.BLUE, 18))
	v.add_child(auto)
	for i in range(-1, DB.REGIONS.size()):
		if i < 0 and not can_fly: continue
		var open_ := G.isle_open(i)
		var here := i == G.isle
		var p := UI.card(Color("dff0c8") if here else (Color.WHITE if open_ else UI.CREAM2), 18, 9, 0)
		v.add_child(p)
		var h := UI.hbox(14)
		p.add_child(h)
		var ic := UI.icon("cannery" if i < 0 else Isles.LIST[i].icon, 58)
		if not open_: ic.modulate = Color(0.25, 0.18, 0.13, 0.5)
		h.add_child(ic)
		var t := UI.vbox(0)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t)
		t.add_child(UI.label(Isles.title(i), 23, UI.INK, true))
		var s := "Your factory. It keeps working while you travel."
		if not open_: s = "Gusty will take you there once %s is fed." % DB.REGIONS[i - 1].name
		elif i >= 0:
			var left := G.minutes_left(i)
			s = "%d houses  ·  %s" % [G.houses(i), "pantry empty, everyone is hungry" if left <= 0.0 else "food for %d min" % int(ceilf(left))]
		t.add_child(UI.label(s, 17, UI.RED if open_ and i >= 0 and G.minutes_left(i) <= 0.0 else UI.INK2))
		if open_ and i >= 0:
			var b := UI.button("Rockets go here" if G.dest == i else "Send rockets", func() -> void:
				G.dest = -1 if G.dest == i else i
				Sfx.play("ui_pick", 0.5)
				refill.call(), UI.GREEN if G.dest == i else Color("cbb48a"), 19)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(b)
		if can_fly and open_:
			if here: h.add_child(UI.label("You are here", 20, UI.GREEN.darkened(0.2), true))
			else:
				var b := UI.button("Fly", func() -> void:
					close()
					G.main.travel.go(i), UI.ORANGE, 24)
				b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				h.add_child(b)


func _tab_pals(v: VBoxContainer) -> void:
	v.add_child(UI.label("Friends met: %d / %d" % [G.friends.size(), Pals.LIST.size()], 26, UI.INK, true))
	v.add_child(UI.label("Creatures talk by hopping on word buttons. Press a word to answer. Give them what they ask for, or a good pet, and they grow fond of you.", 19, UI.INK2, false, true))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for k: String in Pals.KINDS:
		var d: Dictionary = Pals.KINDS[k]
		var mine: Array[Pal] = []
		for p: Pal in G.main.pals.all: if p.kind == k and p.met(): mine.append(p)
		var c := UI.card(Color.WHITE if not mine.is_empty() else UI.CREAM2, 18, 10, 0)
		c.custom_minimum_size = Vector2(605, 142)
		g.add_child(c)
		var h := UI.hbox(14)
		c.add_child(h)
		var ic := UI.icon(k, 104)
		if mine.is_empty(): ic.modulate = Color(0.25, 0.18, 0.13, 0.55)
		h.add_child(ic)
		var t := UI.vbox(2)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(t)
		t.add_child(UI.label(d.name if not mine.is_empty() else "???", 24, UI.INK, true))
		t.add_child(UI.label(d.text if not mine.is_empty() else "Lives around %s." % d.where, 16, UI.INK2, false, true))
		for p in mine:
			var r := UI.hbox(3)
			var nm := UI.label(p.nick, 18, UI.INK, true)
			nm.custom_minimum_size.x = 92
			r.add_child(nm)
			for i in 5:
				var e := UI.icon("heart", 20)
				if i >= Pals.hearts(p.points()): e.modulate = Color(0.3, 0.2, 0.15, 0.2)
				r.add_child(e)
			t.add_child(r)


func _tab_help(v: VBoxContainer) -> void:
	var h := UI.hbox(40)
	v.add_child(h)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 7)
	h.add_child(g)
	for q: Array in [["build", "Build menu"], ["use", "Use gadgets, open machines, pick food"], ["place", "Place / connect"], ["cancel", "Go back / stop building"], ["rotate", "Turn 90° (mouse wheel for 15°)"],
			["copy", "Copy the machine you look at"], ["dismantle", "Dismantle, with a full refund"], ["goggles", "Efficiency goggles"], ["tablet", "This tablet"], ["camera", "First or third person"], ["lamp", "Head lamp"], ["bird", "Whistle for Gusty, the giant bird"],
			["sprint", "Sprint"], ["jump", "Jump (hold to fly once you own the jetpack)"], ["free", "Place without snapping"], ["raise", "Taller conveyor pole"], ["lower", "Shorter conveyor pole"]]:
		g.add_child(UI.key(q[0], 18))
		g.add_child(UI.label(q[1], 19))
	var t := UI.vbox(12)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	for q: Array in [["Ports", "Orange OUT ports push food out. Blue IN ports take it in. A conveyor runs from orange to blue."],
			["Zest", "Every machine runs by itself, but each has a gadget. Play it well and the machine runs up to twice as fast until the zest wears off. A Helper Bot can do that for you."],
			["Power", "Machines need a pylon, turbine, sunflower or the Cannery within about 20 m. Too little power slows everything down evenly."],
			["Places", "You can build anywhere. Farms love green fertile soil, pumps love water, turbines love hilltops."],
			["Islands", "Rockets land on islands where people live. Call the bird to visit them. Fed islands grow and send thank-you hearts, and your factory keeps working while you are away."],
			["Feeding the world", "Send food into the Launch Pad. Launch by hand with good timing for bonus hearts, or let the rocket go on its own."]]:
		t.add_child(UI.label(q[0], 24, UI.INK, true))
		t.add_child(UI.label(q[1], 19, UI.INK2, false, true))


# ------------------------------------------------------------------ title, pause, settings, ending

func open_title(has_save: bool) -> void:
	var v := UI.vbox(14)
	v.custom_minimum_size.x = 420
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var logo := UI.over("PLENTY", 150, Color("fff1cf"), true)
	logo.add_theme_constant_override("outline_size", 34)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(logo)
	var s := UI.over("Feed the world, one belt at a time", 28)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var gap := Control.new(); gap.custom_minimum_size.y = 40
	v.add_child(gap)
	var bx := UI.vbox(12)
	bx.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bx.custom_minimum_size.x = 380
	v.add_child(bx)
	if has_save: bx.add_child(UI.button("Continue", func() -> void: G.main.continue_game(), UI.GREEN, 32))
	bx.add_child(UI.button("New island", func() -> void: _new_game(has_save), UI.ORANGE, 32))
	bx.add_child(UI.button("Settings", func() -> void: open_settings("title"), UI.BLUE, 28))
	bx.add_child(UI.button("Quit", func() -> void: get_tree().quit(), Color("a98f73"), 28))
	_show("title", v, false)
	# leave the right side of the screen to the island
	_box.anchor_right = 0.46


func _new_game(has_save: bool) -> void:
	var c := UI.card(UI.CREAM, 28, 30, 24)
	c.custom_minimum_size.x = 620
	var v := UI.vbox(14)
	c.add_child(v)
	v.add_child(UI.label("A new island", 38, UI.INK, true))
	if has_save: v.add_child(UI.label("This replaces your saved island. The old save is kept next to it as a backup.", 20, UI.RED, false, true))
	v.add_child(UI.label("Island number. Every number grows a different island.", 20, UI.INK2, false, true))
	var h := UI.hbox(10)
	v.add_child(h)
	var e := LineEdit.new()
	e.text = str(randi() % 99999 + 1)
	e.max_length = 9
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(e)
	h.add_child(UI.button("Shuffle", func() -> void: e.text = str(randi() % 99999 + 1), UI.BLUE, 22))
	var sb := CheckButton.new()
	sb.text = "Sandbox: everything unlocked and free"
	for k: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]: sb.add_theme_color_override(k, UI.INK)
	v.add_child(sb)
	var h2 := UI.hbox(10)
	v.add_child(h2)
	h2.add_child(UI.button("Back", func() -> void: open_title(has_save), Color("a98f73"), 26))
	h2.add_child(UI.space())
	h2.add_child(UI.button("Start growing", func() -> void:
		var s := e.text.strip_edges()
		G.main.new_game(int(s) if s.is_valid_int() else absi(s.hash()) % 99999, sb.button_pressed), UI.GREEN, 28))
	_show("new", c, false)


func open_pause() -> void:
	var c := UI.card(UI.CREAM, 28, 30, 24)
	c.custom_minimum_size.x = 420
	var v := UI.vbox(12)
	c.add_child(v)
	var l := UI.label("Tea break", 42, UI.INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	v.add_child(UI.button("Back to work", close, UI.GREEN, 28))
	v.add_child(UI.button("How to play", func() -> void:
		get_tree().paused = false
		open_tablet("help"), UI.BLUE, 24))
	v.add_child(UI.button("Settings", func() -> void: open_settings("pause"), UI.BLUE, 24))
	v.add_child(UI.button("Save", func() -> void:
		G.main.save_game()
		close()
		G.toast.emit("Saved", "good"), UI.ORANGE, 24))
	v.add_child(UI.button("Save and go to title", func() -> void:
		G.main.save_game()
		G.main.to_title(), Color("a98f73"), 24))
	v.add_child(UI.button("Save and quit", func() -> void:
		G.main.save_game()
		get_tree().quit(), Color("a98f73"), 24))
	_show("pause", c, true, true)
	Sfx.play("ui_open", 0.4)


func open_settings(back: String) -> void:
	_back = back
	var c := UI.card(UI.CREAM, 28, 30, 24)
	c.custom_minimum_size.x = 760
	var v := UI.vbox(12)
	c.add_child(v)
	v.add_child(UI.label("Settings", 38, UI.INK, true))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	g.add_theme_constant_override("v_separation", 12)
	v.add_child(g)
	g.add_child(UI.label("Graphics", 22))
	var qh := UI.hbox(6)
	g.add_child(qh)
	for i in 4:
		qh.add_child(UI.button(Settings.QUALITY[i], func() -> void:
			Settings.put("quality", i)
			Settings.apply_quality(G.world)
			open_settings(back), UI.ORANGE if Settings.v.quality == i else Color("cbb48a"), 20))
	_slider(g, "Render scale", "scale", 0.5, 1.0, "%d%%", 100, func() -> void: Settings.apply_quality(G.world))
	_slider(g, "Field of view", "fov", 60, 105, "%d°", 1)
	_check(g, "Fullscreen", "fullscreen")
	_check(g, "V-Sync", "vsync")
	_slider(g, "Mouse speed", "sens", 0.2, 3.0, "%d%%", 100)
	_check(g, "Invert mouse up and down", "invert")
	_check(g, "Walking head bob", "bob")
	_check(g, "Screen shake", "shake")
	_slider(g, "Volume", "vol_master", 0, 1, "%d%%", 100)
	_slider(g, "Music", "vol_music", 0, 1, "%d%%", 100)
	_slider(g, "Sound effects", "vol_sfx", 0, 1, "%d%%", 100)
	_slider(g, "Nature sounds", "vol_amb", 0, 1, "%d%%", 100)
	v.add_child(UI.button("Done", func() -> void: _leave_settings(), UI.GREEN, 26))
	_show("settings", c, true, back == "pause")


func _leave_settings() -> void:
	Settings.save()
	if _back == "title": open_title(G.main.has_save())
	else: open_pause()


func _slider(g: GridContainer, t: String, k: String, lo: float, hi: float, fmt: String, mul: float, cb := Callable()) -> void:
	g.add_child(UI.label(t, 22))
	var h := UI.hbox(12)
	var s := HSlider.new()
	s.min_value = lo; s.max_value = hi
	s.step = (hi - lo) / 50.0
	s.value = Settings.v[k]
	s.custom_minimum_size = Vector2(300, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := UI.label(fmt % roundi(Settings.v[k] * mul), 20, UI.INK2, true)
	s.value_changed.connect(func(x: float) -> void:
		Settings.put(k, x)
		l.text = fmt % roundi(x * mul)
		if cb.is_valid(): cb.call())
	h.add_child(s)
	h.add_child(l)
	g.add_child(h)


func _check(g: GridContainer, t: String, k: String) -> void:
	g.add_child(UI.label(t, 22))
	var b := UI.button("On" if Settings.v[k] else "Off", Callable(), UI.GREEN if Settings.v[k] else Color("cbb48a"), 20)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size.x = 90
	b.pressed.connect(func() -> void:
		Settings.put(k, not Settings.v[k])
		b.text = "On" if Settings.v[k] else "Off"
		UI.tint(b, UI.GREEN if Settings.v[k] else Color("cbb48a")))
	g.add_child(b)


## Region fed: what happened and what is new.
func open_region(i: int) -> void:
	var r: Dictionary = DB.REGIONS[i]
	var c := UI.card(UI.CREAM, 30, 34, 26)
	c.custom_minimum_size.x = 760
	var v := UI.vbox(12)
	c.add_child(v)
	var a := UI.label("%s is fed!" % r.name, 46, UI.INK, true)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(a)
	var b := UI.label(r.thanks, 23, UI.INK2, false, true)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	var un := DB.unlocks_at(i + 1)
	if i + 1 == 3: un.append({"kind": "gear", "id": "jetpack", "name": "Carrot Jetpack"})
	v.add_child(UI.label("New for you", 22, UI.INK2, true))
	var g := GridContainer.new()
	g.columns = 5
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", 14)
	v.add_child(g)
	for u: Dictionary in un:
		var p := UI.card(Color.WHITE, 16, 10, 0)
		p.custom_minimum_size = Vector2(130, 130)
		var pv := UI.vbox(0)
		p.add_child(pv)
		var ic := UI.icon(u.id, 78)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pv.add_child(ic)
		var n := UI.label(u.name, 16, UI.INK, true, true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pv.add_child(n)
		g.add_child(p)
	if G.tier < DB.REGIONS.size():
		var nx := G.region()
		v.add_child(UI.label("Next stop: %s" % nx.name, 26, UI.INK, true))
		v.add_child(UI.label(nx.text, 20, UI.INK2, false, true))
	v.add_child(UI.label("Press %s to call the bird and see how %s is doing." % [Settings.key_name("bird"), r.name], 20, UI.INK2, true, true))
	v.add_child(UI.button("Let's cook", close, UI.GREEN, 28))
	_show("region", c)


func open_ending() -> void:
	var c := UI.card(UI.CREAM, 34, 44, 30)
	c.custom_minimum_size.x = 860
	var v := UI.vbox(14)
	c.add_child(v)
	for q: Array in [["Nobody is hungry.", 60, UI.INK, true], ["Not in Crumb Cove, not in Slice City, not anywhere.\nEight billion plates are full, and it started with one carrot.", 24, UI.INK2, false]]:
		var l := UI.label(q[0], q[1], q[2], q[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", 50)
	v.add_child(g)
	var n := 0
	for i in G.factory.total_made: n += i
	for q: Array in [["People fed", DB.fmt(G.people_fed())], ["Rockets launched", DB.fmt(G.launches)], ["Things cooked and grown", DB.fmt(n)], ["Machines built", str(G.factory.buildings.filter(func(b: Building) -> bool: return b is Station).size())],
			["Hearts earned", DB.fmt(G.hearts_earned)], ["Time", "%d h %02d min" % [int(G.play_time / 3600), int(G.play_time / 60) % 60]]]:
		g.add_child(UI.label(q[0], 24, UI.INK2))
		g.add_child(UI.label(q[1], 24, UI.INK, true))
	v.add_child(UI.button("Keep cooking", close, UI.GREEN, 30))
	_show("ending", c)


func key(e: InputEvent) -> bool:
	if open == "": return false
	if e.is_action_pressed("menu"):
		match open:
			"title": pass
			"new": open_title(G.main.has_save())
			"settings": _leave_settings()
			_: close()
		return true
	if (open == "build" and e.is_action_pressed("build")) or (open == "tablet" and e.is_action_pressed("tablet")) or (open == "station" and e.is_action_pressed("use")) or (open == "travel" and (e.is_action_pressed("use") or e.is_action_pressed("bird"))):
		close()
		return true
	if open == "build" and G.unlocked(_sel):
		for i in 9:
			if e.is_action_pressed("slot%d" % (i + 1)):
				G.hud.set_slot(i, _sel)
				Sfx.play("ui_pick", 0.5)
				return true
	return open in ["title", "new", "settings", "pause", "region", "ending"]
