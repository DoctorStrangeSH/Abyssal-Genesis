extends RefCounted
## Small building blocks for the run HUD (UI pass 29.11.2026): icon buttons with a key badge,
## compact dark panels, the top strip. Palette from docs/ART_BIBLE.md.

const UI = preload("res://scripts/ui/ui_style.gd")

const INK := Color(0.055, 0.06, 0.11, 0.94)
const INK_SOFT := Color(0.07, 0.07, 0.13, 0.86)
const EDGE := Color(0.30, 0.25, 0.46)
const MAGIC := Color("8969d1")
const CYAN := Color("51c8d6")
const GOLD := Color("e7b85f")
const PAPER := Color("ddd5c5")

static var _tex := {}


static func tex(id: String) -> Texture2D:
	if not _tex.has(id):
		var p := "res://art/ag/%s.png" % id
		_tex[id] = load(p) if ResourceLoader.exists(p) else null
	return _tex[id]


static func box(bg: Color, border: Color, radius: int = 6, margin: int = 6, width: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin - 1
	s.content_margin_bottom = margin - 1
	return s


static func panel(margin: int = 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(INK_SOFT, EDGE, 8, margin))
	return p


## A square button with a pixel icon, a key letter in the corner and an optional small caption below.
static func icon_button(icon_id: String, key: String, side: int = 46) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(side, side)
	b.focus_mode = Control.FOCUS_NONE
	var t := tex(icon_id)
	if t != null:
		b.icon = t
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		# whole-number scale keeps the pixels crisp
		var native := maxi(t.get_width(), t.get_height())
		var k := maxi(1, int(float(side - 12) / float(native)))
		b.add_theme_constant_override("icon_max_width", native * k * t.get_width() / native)
	b.add_theme_stylebox_override("normal", box(Color(0.09, 0.08, 0.16), EDGE, 6, 6))
	b.add_theme_stylebox_override("hover", box(Color(0.14, 0.11, 0.24), MAGIC, 6, 6))
	b.add_theme_stylebox_override("pressed", box(Color(0.24, 0.16, 0.36), GOLD, 6, 6, 2))
	b.add_theme_stylebox_override("hover_pressed", box(Color(0.26, 0.18, 0.40), GOLD, 6, 6, 2))
	b.add_theme_stylebox_override("disabled", box(Color(0.06, 0.06, 0.10), Color(0.18, 0.16, 0.26), 6, 6))
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.35))
	if key != "":
		var k := UI.label(key, 10, Color(0.85, 0.8, 0.95, 0.85))
		k.position = Vector2(4, 1)
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(k)
	var sub := UI.label("", 10, PAPER)
	sub.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06))
	sub.add_theme_constant_override("outline_size", 3)
	sub.size = Vector2(side - 4, 12)
	sub.position = Vector2(2, side - 14)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(sub)
	b.set_meta("sub", sub)
	return b


static func set_sub(b: Button, text: String, color: Color = PAPER) -> void:
	var l: Label = b.get_meta("sub")
	l.text = text
	l.add_theme_color_override("font_color", color)


static func small_button(text: String, w: int = 0, h: int = 26) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, h)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_stylebox_override("normal", box(Color(0.10, 0.09, 0.18), EDGE, 5, 6))
	b.add_theme_stylebox_override("hover", box(Color(0.16, 0.12, 0.26), MAGIC, 5, 6))
	b.add_theme_stylebox_override("pressed", box(Color(0.24, 0.16, 0.36), GOLD, 5, 6))
	b.add_theme_stylebox_override("disabled", box(Color(0.06, 0.06, 0.10), Color(0.18, 0.16, 0.26), 5, 6))
	b.add_theme_color_override("font_color", PAPER)
	return b


## A rune stone icon at a whole-number scale.
static func rune_icon(rune_id: String, scale: int = 2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex("icon." + rune_id)
	r.custom_minimum_size = Vector2(12 * scale, 12 * scale)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Puts a rune stone icon on a button (2x).
static func rune_on_button(b: Button, rune_id: String) -> void:
	var t := tex("icon." + rune_id)
	if t == null:
		return
	b.icon = t
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 24)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT


static func separator(h: int = 34) -> Control:
	var c := ColorRect.new()
	c.color = Color(EDGE, 0.8)
	c.custom_minimum_size = Vector2(1, h)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c
