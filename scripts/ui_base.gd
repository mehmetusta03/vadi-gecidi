extends Control
## Menu, guclendirme secimi ve bitis ekraninin ortak gorunumu ve yardimcilari.

const W := 640.0
const H := 360.0
const GOLD := Color("ffd23f")


func setup(dim_alpha: float) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(W, H)
	theme = make_theme()
	if dim_alpha > 0.0:
		var dim := ColorRect.new()
		dim.color = Color(0.02, 0.04, 0.03, dim_alpha)
		dim.size = size
		add_child(dim)


func box(bg: Color, border: Color, width := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(3)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s


func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 10
	t.set_stylebox("normal", "Button", box(Color(0.05, 0.08, 0.07, 0.8), Color(1, 1, 1, 0.18)))
	t.set_stylebox("hover", "Button", box(Color(0.16, 0.2, 0.13, 0.92), GOLD))
	t.set_stylebox("pressed", "Button", box(Color(0.3, 0.27, 0.1, 0.95), GOLD))
	var f := box(Color(0, 0, 0, 0), GOLD, 1)
	f.draw_center = false
	t.set_stylebox("focus", "Button", f)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_focus_color", "Button", GOLD)
	return t


func label(parent: Node, text: String, fs: int, pos: Vector2, col := Color.WHITE, w := 0.0, center := false) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if w > 0:
		l.size.x = w
	parent.add_child(l)
	return l


func button(parent: Node, text: String, pos: Vector2, sz: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func(): Sfx.play("tik"))
	if cb.is_valid():
		b.pressed.connect(cb)
	parent.add_child(b)
	# boyut, tema uygulandiktan sonra verilir; yoksa varsayilan yaziya gore buyur
	b.position = pos
	b.size = sz
	return b


func panel(parent: Node, pos: Vector2, sz: Vector2) -> void:
	var p := Panel.new()
	p.position = pos
	p.size = sz
	p.add_theme_stylebox_override("panel", box(Color(0.04, 0.06, 0.05, 0.88), Color(1, 1, 1, 0.15)))
	parent.add_child(p)
