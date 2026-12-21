extends Control
const Explorer = preload("res://core/explorer.gd")
const EXPLORER_SCENE = preload("res://ui/explorer_actor.tscn")
const PINE = Color("#255b57")
const FONT = preload("res://assets/Nunito_700Bold.ttf")
const PETS = preload("res://assets/friends.webp")
const MAP = preload("res://assets/vale.webp")
const LAWN = preload("res://assets/garden.webp")
const INK = Color("#263853")
const CREAM = Color("#fff8dd")
const NAVY = Color("#19374b")
const GOLD = Color("#ffc345")
const TEAL = Color("#147971")
const EDGE = Color("#643925")
const PALE = Color("#ffdf8a")

var app
var model
var d: Dictionary
var moving := []
var clock := 0.0

func setup(host):
	app = host
	model = host.model
	d = model.data
	size = Vector2(1280,800)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func build():
	pass

func dismiss() -> bool:
	return false

# Candidate directions are in Control's left, top, right, bottom order.
# Taking the first enabled visible destination keeps locked and disabled choices out.
func link_focus(origin: Button, directions: Array):
	for side in 4:
		var selected := origin
		for name in directions[side]:
			var target := get_node_or_null(name) as Button
			if target != null and target.is_visible_in_tree() and not target.disabled and target.focus_mode != Control.FOCUS_NONE:
				selected = target
				break
		origin.set_focus_neighbor(side,origin.get_path_to(selected))

func controller_scope() -> Node:
	return self

func controller_walking() -> bool:
	return false

func controller_interact():
	pass

func cancel_input():
	pass

func explorer_visual(at: Vector2, zoom: float, outfit: Dictionary = {}):
	var actor := EXPLORER_SCENE.instantiate()
	actor.position = at
	actor.scale = Vector2.ONE*zoom
	add_child(actor)
	actor.set_outfit(d.appearance if outfit.is_empty() else outfit)
	return actor

func tick(_delta: float):
	pass

func _process(delta: float):
	if not is_inside_tree():
		return
	clock += delta
	if d.motion:
		for item in moving:
			item[0].position.y = item[1] + sin(clock*2.6+item[2])*item[3]
	tick(delta)

func float_item(node: Control, amount := 5.0):
	moving.append([node,node.position.y,randf()*6,amount])
	return node

func rect(node: Control, x, y, w, h):
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	return node

func skin(fill: Color, border: Color, radius := 24, depth := 5) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(radius)
	s.shadow_size = depth
	s.shadow_color = Color(0.06,0.10,0.17,0.35)
	s.shadow_offset = Vector2(0,depth*0.7)
	return s

func box(x,y,w,h,fill := CREAM,border := EDGE,radius := 24) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel",skin(fill,border,radius))
	rect(p,x,y,w,h)
	return p

func label(text: String,x,y,w,h,px := 28,ink := INK,wrap := false,align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font",FONT)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",ink)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = text
	l.set_meta("planned",Vector2(w,h))
	rect(l,x,y,w,h)
	return l

func heading(text: String,y := 18):
	var l := label(text,248,y,784,68,46,CREAM)
	l.add_theme_constant_override("outline_size",12)
	l.add_theme_color_override("font_outline_color",Color("#513020"))
	return l

func btn(text: String,x,y,w,h,fn: Callable,fill := TEAL,px := 26) -> Button:
	var b := Button.new()
	var dark := fill.srgb_to_linear().get_luminance() < 0.21
	var border := PALE if fill == NAVY else fill.darkened(0.39)
	var ink := CREAM if dark else INK
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",px)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(key,ink)
	b.add_theme_color_override("font_disabled_color",Color("#677688"))
	b.add_theme_stylebox_override("normal",skin(fill,border,20))
	b.add_theme_stylebox_override("hover",skin(fill.lightened(0.09),border,20))
	b.add_theme_stylebox_override("pressed",skin(fill.darkened(0.06),border,20,1))
	b.add_theme_stylebox_override("disabled",skin(Color("#d3ded9"),Color("#9eadac"),20,1))
	var focus := skin(Color.TRANSPARENT,Color("#37dfff"),20,0)
	focus.set_border_width_all(5)
	b.add_theme_stylebox_override("focus",focus)
	b.text = text
	b.accessibility_name = text.strip_edges() if text != "" else "Open"
	b.set_meta("planned",Vector2(w,h))
	b.pressed.connect(fn)
	rect(b,x,y,w,h)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b

func pic(tex: Texture2D,x,y,w,h) -> TextureRect:
	var p := TextureRect.new()
	p.texture = tex
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect(p,x,y,w,h)
	return p

func icon(key: String,x,y,width) -> TextureRect:
	return pic(load("res://assets/"+key+".svg"),x,y,width,width)

func pet(id: int,x,y,width,hover := false) -> TextureRect:
	var a := AtlasTexture.new()
	a.atlas = PETS
	a.region = Rect2((id%3)*512,floori(id/3.0)*512,512,512)
	a.filter_clip = true
	var p := pic(a,x,y,width,width)
	if hover:
		float_item(p)
	return p

func backdrop(garden := false,shade := 0.0):
	var bg := pic(LAWN if garden else MAP,0,0,1280,800)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	if shade > 0:
		var overlay := ColorRect.new()
		overlay.color = Color(0.03,0.11,0.20,shade)
		rect(overlay,0,0,1280,800)

func wallet():
	box(1100,24,152,58,NAVY,PALE,28)
	icon("star",1107,29,46)
	return label(str(d.stars),1150,26,93,52,26,CREAM)

func back(text := "Map"):
	return btn(text,25,24,166,58,app.go.bind("map"),NAVY)

func flash(x: float,y: float):
	if not d.motion:
		return
	for i in 12:
		var star := icon("star",x-15,y-15,30)
		var tween := star.create_tween()
		tween.set_parallel(true)
		tween.tween_property(star,"position",star.position+Vector2.RIGHT.rotated(i*TAU/12)*randf_range(66,150),0.55)
		tween.tween_property(star,"modulate:a",0.0,0.62)
		tween.chain().tween_callback(star.queue_free)
