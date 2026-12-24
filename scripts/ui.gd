class_name Ui
## Éléments d'interface communs : couleurs, panneaux, boutons, curseurs.

const INK := Color(0.05, 0.11, 0.22)
const ICE := Color(0.62, 0.86, 1.0)
const ACCENT := Color(1.0, 0.72, 0.22)
const PANEL := Color(0.06, 0.13, 0.26, 0.8)


static func style(color: Color, radius := 14, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


static func label(text: String, size := 22, color := Color.WHITE, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", INK)
	return l


static func button(text: String, action: Callable, primary := false, size := 26) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", size)
	var base := ACCENT if primary else Color(0.13, 0.27, 0.48, 0.9)
	var ink := INK if primary else Color.WHITE
	for state: Array in [["normal", base], ["hover", base.lightened(0.18)], ["pressed", base.darkened(0.15)], ["disabled", Color(base, 0.35)]]:
		var s := style(state[1], 12, 12)
		s.content_margin_left = 22
		s.content_margin_right = 22
		s.border_width_bottom = 5
		s.border_color = base.darkened(0.35)
		b.add_theme_stylebox_override(state[0], s)
	var focus := style(Color.TRANSPARENT, 12)
	focus.draw_center = false
	focus.set_border_width_all(3)
	focus.border_color = Color.WHITE
	b.add_theme_stylebox_override("focus", focus)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, ink)
	b.pressed.connect(func() -> void:
		Sfx.play("click", 0.7)
		action.call())
	return b


## Carte à cocher : une image et son titre.
static func card(text: String, image: Texture2D, size: Vector2, base: Color) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size = size + Vector2(8, 38)
	b.clip_contents = true
	for state: Array in [["normal", base, Color.TRANSPARENT], ["hover", base.lightened(0.15), Color(1, 1, 1, 0.5)], ["pressed", base.lightened(0.1), ACCENT],
			["hover_pressed", base.lightened(0.2), ACCENT], ["focus", Color.TRANSPARENT, Color(1, 1, 1, 0.8)]]:
		var s := style(state[1], 12, 0)
		s.set_border_width_all(4 if state[0] != "focus" else 2)
		s.border_color = state[2]
		s.draw_center = state[0] != "focus"
		b.add_theme_stylebox_override(state[0], s)
	if image:
		var pic := TextureRect.new()
		pic.texture = image
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if image.get_width() > image.get_height() else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.position = Vector2(4, 4)
		pic.size = size
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
	var l := label(text, 19 if text.length() < 19 else 16, Color.WHITE, 4)
	l.position = Vector2(0, size.y + 6)
	l.size = Vector2(size.x + 8, 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	return b


## Ligne « libellé  < valeur > » pour choisir dans une liste.
static func choice(text: String, values: Array, index: int, changed: Callable) -> Control:
	var row := _row(text)
	var value := label("", 22, ACCENT)
	value.custom_minimum_size.x = 210
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var state := [clampi(index, 0, values.size() - 1)]
	var shift := func(by: int) -> void:
		state[0] = wrapi(state[0] + by, 0, values.size())
		value.text = str(values[state[0]])
		if by != 0:
			changed.call(state[0])
	for by: int in [-1, 1]:
		var b := button("<" if by < 0 else ">", shift.bind(by), false, 20)
		b.tooltip_text = "Précédent" if by < 0 else "Suivant"
		row.add_child(b)
		if by < 0:
			row.add_child(value)
	shift.call(0)
	return row


static func slider(text: String, from: float, to: float, value: float, format: String, changed: Callable) -> Control:
	var row := _row(text)
	var s := HSlider.new()
	s.min_value = from
	s.max_value = to
	s.step = (to - from) / 100.0
	s.value = value
	s.custom_minimum_size = Vector2(230, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var shown := label(format % value, 20, ACCENT)
	shown.custom_minimum_size.x = 64
	s.value_changed.connect(func(v: float) -> void:
		shown.text = format % v
		changed.call(v))
	row.add_child(s)
	row.add_child(shown)
	return row


static func field(text: String, value: String, limit: int, changed: Callable) -> Control:
	var row := _row(text)
	var e := LineEdit.new()
	e.text = value
	e.max_length = limit
	e.custom_minimum_size.x = 300
	e.add_theme_font_size_override("font_size", 22)
	e.add_theme_stylebox_override("normal", style(Color(0, 0, 0, 0.35), 10, 10))
	e.text_changed.connect(changed)
	row.add_child(e)
	return row


static func _row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := label(text, 22)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return row


## Pictogramme du pouvoir d'une classe, tracé sur `ci`.
static func power_icon(ci: CanvasItem, kind: int, c: Vector2, r: float, color: Color) -> void:
	match kind:
		Kinds.ELF:
			for i in 3:
				var x := (i - 1.0) * 0.52
				ci.draw_polyline(PackedVector2Array([c + Vector2(x - 0.25, -0.62) * r, c + Vector2(x + 0.25, 0) * r, c + Vector2(x - 0.25, 0.62) * r]), Color(color, color.a * (0.45 + 0.27 * i)), r * 0.2, true)
		Kinds.YETI:
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.34, -0.85) * r, c + Vector2(0.34, -0.85) * r, c + Vector2(0.34, -0.25) * r, c + Vector2(0.62, -0.25) * r, c + Vector2(0, 0.4) * r, c + Vector2(-0.62, -0.25) * r, c + Vector2(-0.34, -0.25) * r]), color)
			for i in 2:
				ci.draw_arc(c + Vector2(0, 0.2) * r, r * (0.5 + 0.32 * i), 0.35, PI - 0.35, 18, color, r * 0.14, true)
		Kinds.GUNNER:
			for i in 3:
				var p := c + Vector2(0.5 - i * 0.12, (i - 1) * 0.55) * r
				ci.draw_circle(p, r * 0.24, color)
				ci.draw_line(p - Vector2(0.4, 0) * r, p - Vector2(1.05, 0) * r, Color(color, color.a * 0.6), r * 0.13)
		Kinds.BUILDER:
			ci.draw_circle(c + Vector2(0, 0.42) * r, r * 0.5, color)
			ci.draw_circle(c + Vector2(0, -0.28) * r, r * 0.34, color)
			ci.draw_rect(Rect2(c + Vector2(-0.42, -0.66) * r, Vector2(0.84, 0.12) * r), color)
			ci.draw_rect(Rect2(c + Vector2(-0.24, -1.0) * r, Vector2(0.48, 0.4) * r), color)
		Kinds.FAIRY:
			for i in 6:
				var d := Vector2.from_angle(TAU * i / 6.0 + PI / 6.0)
				ci.draw_line(c, c + d * r * 0.95, color, r * 0.13, true)
				for s: float in [-0.7, 0.7]:
					ci.draw_line(c + d * r * 0.55, c + d * r * 0.55 + d.rotated(s) * r * 0.34, color, r * 0.11, true)
