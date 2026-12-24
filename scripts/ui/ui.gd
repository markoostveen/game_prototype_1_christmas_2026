class_name UI
extends RefCounted
## Shared look for every screen: cream cards, chunky rounded buttons, two fonts.

const INK := Color("4a3222")
const INK2 := Color("8a6d55")
const CREAM := Color("fff6e2")
const CREAM2 := Color("f6e6c6")
const ORANGE := Color("f58a1f")
const BLUE := Color("2f9bd8")
const GREEN := Color("5fae42")
const RED := Color("e2504c")
const PINK := Color("ff5d7d")
const GOLD := Color("ffc52e")
const NIGHT := Color("2b2f45")

static var _theme: Theme
static var _icons := {}


static var _body: FontVariation


static func body() -> Font:
	if _body == null:
		_body = FontVariation.new()
		_body.base_font = load("res://assets/fonts/Fredoka.ttf")
		_body.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 520}
	return _body

static func fat() -> Font: return load("res://assets/fonts/LilitaOne.ttf")


static func box(col: Color, r := 18, pad := 16, border := 0, bcol := Color.WHITE, shadow := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(r)
	s.corner_detail = 6
	s.set_content_margin_all(pad)
	if border > 0:
		s.set_border_width_all(border)
		s.border_color = bcol
	if shadow > 0:
		s.shadow_color = Color(0.16, 0.09, 0.05, 0.28)
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, shadow * 0.5)
	return s


static func theme() -> Theme:
	if _theme: return _theme
	var t := Theme.new()
	t.default_font = body()
	t.default_font_size = 22
	t.set_color("font_color", "Label", INK)
	for q: Array in [["normal", ORANGE, 0], ["hover", Color("ffa03f"), 0], ["pressed", Color("dd7410"), 0], ["disabled", Color("d9cbb2"), 0]]:
		var s := box(q[1], 14, 12)
		s.content_margin_left = 20; s.content_margin_right = 20
		s.border_width_bottom = 5 if q[0] != "pressed" else 1
		s.border_color = (q[1] as Color).darkened(0.18)
		if q[0] == "pressed": s.content_margin_top = 16; s.content_margin_bottom = 8
		t.set_stylebox(q[0], "Button", s)
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 16, 0, 3, Color("fff6e2")))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(c, "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("a3917a"))
	t.set_font("font", "Button", fat())
	t.set_font_size("font_size", "Button", 24)
	t.set_stylebox("panel", "PanelContainer", box(CREAM, 22, 22, 0, Color.WHITE, 14))
	t.set_stylebox("panel", "TooltipPanel", box(NIGHT, 10, 10))
	t.set_color("font_color", "TooltipLabel", CREAM)
	t.set_stylebox("background", "ProgressBar", box(Color("e4d1ab"), 9, 0))
	t.set_stylebox("fill", "ProgressBar", box(GREEN, 9, 0))
	t.set_stylebox("slider", "HSlider", _line(Color("e4d1ab")))
	t.set_stylebox("grabber_area", "HSlider", _line(ORANGE))
	t.set_stylebox("grabber_area_highlight", "HSlider", _line(ORANGE))
	var sb := box(Color(0, 0, 0, 0.08), 6, 0); sb.content_margin_left = 6; sb.content_margin_right = 6
	t.set_stylebox("scroll", "VScrollBar", sb)
	for n: String in ["grabber", "grabber_highlight", "grabber_pressed"]: t.set_stylebox(n, "VScrollBar", box(Color("d3b98d"), 6, 0))
	t.set_stylebox("normal", "LineEdit", box(Color.WHITE, 12, 12, 2, Color("e4d1ab")))
	t.set_stylebox("focus", "LineEdit", box(Color.WHITE, 12, 12, 3, ORANGE))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_constant("separation", "VBoxContainer", 10)
	t.set_constant("separation", "HBoxContainer", 10)
	_theme = t
	return t


static func _line(c: Color) -> StyleBoxFlat:
	var s := box(c, 6, 0)
	s.content_margin_top = 5; s.content_margin_bottom = 5
	return s


static func icon_tex(id: String) -> Texture2D:
	if not _icons.has(id):
		var p := "res://assets/icons/%s.png" % id
		_icons[id] = load(p) if ResourceLoader.exists(p) else null
	return _icons[id]


static func icon(id: String, size := 48.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = icon_tex(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func label(s: String, size := 22, col := INK, bold := false, wrap := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if bold: l.add_theme_font_override("font", fat())
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## White text with a dark outline, for text straight over the world.
static func over(s: String, size := 24, col := Color.WHITE, bold := false) -> Label:
	var l := label(s, size, col, bold)
	l.add_theme_color_override("font_outline_color", Color(0.18, 0.11, 0.08, 0.85))
	l.add_theme_constant_override("outline_size", maxi(5, size / 4))
	return l


static func button(s: String, cb: Callable, col := ORANGE, size := 24) -> Button:
	var b := Button.new()
	b.text = s
	b.add_theme_font_size_override("font_size", size)
	if col != ORANGE: tint(b, col)
	b.pressed.connect(func() -> void: Sfx.play("ui_click", 0.6))
	b.mouse_entered.connect(func() -> void: if not b.disabled: Sfx.play("ui_hover", 0.25))
	if cb.is_valid(): b.pressed.connect(cb)
	return b


static func tint(b: Button, col: Color) -> void:
	for q: Array in [["normal", col], ["hover", col.lightened(0.12)], ["pressed", col.darkened(0.08)]]:
		var s := (theme().get_stylebox(q[0], "Button") as StyleBoxFlat).duplicate() as StyleBoxFlat
		s.bg_color = q[1]
		s.border_color = (q[1] as Color).darkened(0.18)
		b.add_theme_stylebox_override(q[0], s)


static func card(col := CREAM, r := 20, pad := 18, shadow := 12) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(col, r, pad, 0, Color.WHITE, shadow))
	return p


static func hbox(sep := 10) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b


static func vbox(sep := 10) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b


static func space() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func bar(v: float, col := GREEN, h := 16.0) -> ProgressBar:
	var p := ProgressBar.new()
	p.max_value = 1.0
	p.step = 0.001
	p.value = v
	p.show_percentage = false
	p.custom_minimum_size = Vector2(60, h)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("fill", box(col, int(h / 2), 0))
	p.add_theme_stylebox_override("background", box(Color("e4d1ab"), int(h / 2), 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Keyboard key cap.
static func key(action: String, size := 20) -> PanelContainer:
	return key_text(Settings.key_name(action), size)


static func key_text(s: String, size := 20) -> PanelContainer:
	var p := PanelContainer.new()
	var st := box(Color.WHITE, 8, 3)
	st.content_margin_left = 10; st.content_margin_right = 10
	st.border_width_bottom = 4
	st.border_color = Color("cdbb98")
	p.add_theme_stylebox_override("panel", st)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(s, size, INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


static func pop(c: Control) -> void:
	if not c.is_inside_tree(): return
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2.ONE * 0.9
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Recipe as a row of icons: 2x carrot + 1x water > soup.
static func recipe_row(r: Dictionary, size := 34.0) -> HBoxContainer:
	var h := hbox(4)
	for k: String in r["in"]:
		h.add_child(label("%d" % r["in"][k], int(size * 0.6), INK2, true))
		h.add_child(icon(k, size))
	if not r["in"].is_empty(): h.add_child(label(">", int(size * 0.7), INK2, true))
	h.add_child(icon(r.out, size))
	return h
