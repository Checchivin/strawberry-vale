extends "res://ui/page.gd"

const Marsh = preload("res://core/moonbridge.gd")
const Site = preload("res://core/marsh_ground.gd")
const Ground = preload("res://core/walk_ground.gd")
const History = preload("res://core/walk_history.gd")
const SPEED = 310.0
const KEYS = {KEY_LEFT:Vector2.LEFT,KEY_A:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_D:Vector2.RIGHT,
	KEY_UP:Vector2.UP,KEY_W:Vector2.UP,KEY_DOWN:Vector2.DOWN,KEY_S:Vector2.DOWN}
const ART = {
	"bell":preload("res://assets/marsh/bell.svg"),"drum":preload("res://assets/marsh/drum.svg"),
	"shell":preload("res://assets/marsh/shell.svg"),"ferry":preload("res://assets/marsh/ferry.svg")
}
const FROGS = {
	"":preload("res://assets/marsh/frog_sleep.svg"),"bell":preload("res://assets/marsh/frog_bell.svg"),
	"drum":preload("res://assets/marsh/frog_drum.svg"),"shell":preload("res://assets/marsh/frog_shell.svg")
}
const MUSIC = {
	"bell":[[880],[880,1175,1319,1175,1568]],
	"drum":[[138,104],[147,110,147,98,110,147]],
	"shell":[[392,523],[392,494,523,659,523]]
}
const LIT = Color("#ffe498")
const WOOD = [Color("#ecc18a"),Color("#d99865"),Color("#efcf83")]
const FIXED = Color("#92bfb1")

var world: Node2D
var leader: Marker2D
var follower: Marker2D
var explorer: Node2D
var trail := History.new()
var ground: Array[Rect2]
var corners: Array[Vector2]
var approaches: Dictionary
var targets := {}
var voices := {}
var keys := {}
var path := PackedVector2Array()
var queued := ""
var e_down := false
var facing := 1
var on_island := false
var noticed_reeds := false
var opened_lily := false
var updated_span := false
var cue: Label
var walk_help: Label
var hud: Control
var panel: Control
var view := ""
var opener := ""
var guide := ""
var message := ""
var overlong := -1
var pending := {}
var pending_focus := ""
var feedback_tween: Tween
var performance_tween: Tween

func build():
	world = Site.SCENE.instantiate()
	add_child(world)
	leader = world.get_node("Actors/Leader")
	if d.play_mode == Explorer.EXPLORER:
		leader.get_node("Pet").hide()
		leader.get_node("Shadow").hide()
		explorer = EXPLORER_SCENE.instantiate()
		leader.add_child(explorer)
		explorer.scale = Vector2.ONE*0.74
		explorer.set_outfit(d.appearance)
		follower = world.get_node("Actors/Follower")
		follower.show()
	var pet_sprite: Sprite2D = (follower if follower != null else leader).get_node("Pet")
	pet_sprite.region_rect.position = Vector2((d.hero%3)*512,floori(d.hero/3.0)*512)
	approaches = Site.approaches(world)
	corners = Site.waypoints(world)
	ground = Site.areas(world,Marsh.repaired(d.marsh))
	leader.position = approaches[d.marsh.anchor]
	on_island = d.marsh.anchor in Site.ISLAND
	var suspended: Dictionary = app.marsh_retry
	app.marsh_retry = {}
	if not suspended.is_empty() and is_same(suspended.profile,d) and is_same(suspended.base,d.marsh):
		pending = suspended.pending
		pending_focus = suspended.focus
		view = suspended.view
		opener = suspended.opener
		on_island = suspended.on_island
		leader.position = suspended.position
		message = "Could not save. Retry to keep this move."
	if follower != null:
		var behind := leader.position+Vector2(-59,0)
		if not Ground.segment(ground,leader.position,behind):
			behind = leader.position+Vector2(59,0)
		if not Ground.segment(ground,leader.position,behind):
			behind = leader.position
		trail.reset(leader.position,behind)
		follower.position = behind
	var surface: Control = world.get_node("GroundInput")
	surface.gui_input.connect(walk_on_ground.bind(surface))
	guide = app.marsh_highlight if app.marsh_highlight in approaches else Marsh.destination(d.marsh)
	app.marsh_highlight = ""
	for place in Marsh.CONTENT.data.locations:
		make_target(place)
	for id in MUSIC:
		voices[id] = [app.make_bell(MUSIC[id][0]),app.make_bell(MUSIC[id][1])]
	box(0,-6,1280,94,NAVY,NAVY,0)
	btn("Map",22,19,116,51,leave_map,NAVY,23).name = "MarshMap"
	label("Glowreed Marsh",159,9,470,62,39,CREAM,false,HORIZONTAL_ALIGNMENT_LEFT)
	walk_help = label("",750,11,501,28,20,CREAM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	cue = label("",745,43,506,30,20,PALE,false,HORIZONTAL_ALIGNMENT_RIGHT)
	app.player.stop()
	refresh_world()
	refresh()
	get_window().focus_exited.connect(cancel_input)
	if not pending.is_empty():
		return
	if guide in targets and targets[guide][0].visible:
		targets[guide][0].grab_focus()
	else:
		get_node("MarshMap").grab_focus()

func make_target(place: Dictionary):
	var id: String = place.id
	var pos: Vector2 = world.get_node("InteractionPoints/"+id).position
	var width := 167 if id in ["ferry","workshop"] else 116
	var button := btn("",pos.x-width/2,pos.y-60,width,91,walk_to.bind(id))
	button.name = "Target_"+id
	button.tooltip_text = place.label
	button.accessibility_name = place.label
	button.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover",skin(Color(1,0.92,0.68,0.16),PALE,14,0))
	button.add_theme_stylebox_override("pressed",skin(Color(1,0.92,0.68,0.24),GOLD,14,0))
	var plate := box(pos.x-width/2,pos.y+2,width,30,NAVY,PALE,11)
	var caption := label(place.label,pos.x-width/2,pos.y+2,width,30,18,CREAM)
	targets[id] = [button,plate,caption]

func refresh_world():
	var open := Marsh.repaired(d.marsh)
	if open and not updated_span:
		updated_span = true
		ground = Site.areas(world,true)
		cancel_input()
		draw_bridge()
	var lifted: bool = Marsh.stage(d.marsh) == "build"
	update_loose_stock(lifted)
	var stage_root := world.get_node("Stage")
	var choice: String = d.marsh.concert
	var nori: Sprite2D = stage_root.get_node("Nori")
	nori.modulate = LIT.lightened(0.45) if lifted else Color.WHITE
	if choice == "":
		nori.rotation = -0.08 if lifted else 0.0
	stage_root.get_node("Canopy").modulate = Color("#c3a5a4") if choice == "" else Color("#fff0ba")
	for i in 3:
		var frog: Sprite2D = stage_root.get_node("Frog"+str(i))
		frog.texture = FROGS[choice]
		frog.position.y = 348-(i%2)*12
		frog.flip_h = (i == 0 and choice == "drum") or (i == 2 and choice == "shell")
	if choice != "" and not stage_root.has_node("Lanterns"):
		var lights := Node2D.new()
		lights.name = "Lanterns"
		stage_root.add_child(lights)
		for i in 7:
			var x := 951+i*38
			var y := 326+sin(i*PI/6)*19
			var glow := GradientTexture2D.new()
			glow.fill = GradientTexture2D.FILL_RADIAL
			glow.fill_from = Vector2(0.5,0.5)
			glow.fill_to = Vector2(1,0.5)
			glow.gradient = Gradient.new()
			glow.gradient.colors = PackedColorArray([Color("#ffe49f"),Color(1,0.76,0.32,0)])
			var lamp := Sprite2D.new()
			lamp.texture = glow
			lamp.scale = Vector2.ONE*0.56
			lamp.position = Vector2(x,y)
			lights.add_child(lamp)
	for id in targets:
		var enabled: bool = id not in Site.ISLAND or open
		for control in targets[id]:
			control.visible = enabled
		var highlighted: bool = id == guide
		targets[id][1].add_theme_stylebox_override("panel",skin(GOLD if highlighted else NAVY,PALE,11,2))
		targets[id][2].add_theme_color_override("font_color",INK if highlighted else CREAM)
	targets.workshop[2].text = {"arrival":"Read score","score":"Score stand","build":"Fit the bridge"}.get(Marsh.stage(d.marsh),"Workshop")

func update_loose_stock(lifted: bool):
	var layer: Node2D = world.get_node("Span")
	var loose := layer.get_node_or_null("LooseStock")
	if loose != null:
		loose.visible = lifted
		return
	if not lifted:
		return
	var rack := Node2D.new()
	rack.name = "LooseStock"
	layer.add_child(rack)
	var stock: Array = Marsh.layout(d.marsh.round).stock
	for i in stock.size():
		var width := 17+8*int(stock[i])
		var piece := box(542+(i%3)*38,310+floori(i/3.0)*22,width,12,WOOD[i%3],EDGE,4)
		piece.rotation = -0.28
		piece.reparent(rack,false)
		if d.motion:
			var at := piece.position
			piece.position.y += 23
			piece.modulate.a = 0.15
			var tween := piece.create_tween().set_parallel()
			tween.tween_property(piece,"position",at,0.42+i*0.035)
			tween.tween_property(piece,"modulate:a",1.0,0.32)

func draw_bridge():
	var layer: Node2D = world.get_node("Span")
	var start: Vector2 = layer.get_node("Start").position
	var stop: Vector2 = layer.get_node("End").position
	var r: Dictionary = d.marsh.round
	var spec := Marsh.layout(r)
	var unit: float = (stop.x-start.x)/spec.total
	var x := start.x
	if spec.fixed > 0:
		span_piece(x,start.y,unit,int(spec.fixed),stop.y-start.y,FIXED,layer)
		x += unit*spec.fixed
	var order := Marsh.lengths(r)
	for i in order.size():
		span_piece(x,start.y,unit,order[i],stop.y-start.y,WOOD[i%3],layer)
		x += unit*order[i]

func span_piece(x: float,y: float,unit: float,length: int,height: float,color: Color,parent: Node):
	var plank := box(x,y,length*unit,height,color,Color("#745846"),5)
	plank.reparent(parent,false)
	for i in length:
		var line := ColorRect.new()
		line.color = Color("#654d44")
		rect(line,(i+0.5)*unit-1,height-7,2,5)
		line.reparent(plank,false)
	if height > 25:
		var number := label(str(length),0,0,unit*length,height,16,INK)
		number.reparent(plank,false)

func suspend_retry() -> Dictionary:
	if pending.is_empty():
		return {}
	return {"profile":d,"base":d.marsh,"pending":pending,"focus":pending_focus,
		"position":leader.position,"on_island":on_island,"view":view,"opener":opener}

func leave_map():
	cancel_input()
	app.go("map","MarshEntry")

func dismiss() -> bool:
	if view != "" and pending.is_empty():
		close_panel()
		return true
	if not pending.is_empty():
		get_node("RetryMarsh").grab_focus()
		return true
	leave_map()
	return true

func controller_scope() -> Node:
	return panel if view != "" and pending.is_empty() else self

func controller_walking() -> bool:
	return not (view != "" and pending.is_empty()) and pending.is_empty()

func controller_interact():
	if controller_walking():
		stop_controller_path()
		var id := nearby()
		if id != "":
			interact(id)

func stop_controller_path():
	stop_walk()

func cancel_input():
	app.navigation.reset_context()
	keys.clear()
	stop_walk()

func stop_walk():
	path.clear()
	queued = ""

func walkable(p: Vector2) -> bool:
	return Ground.walkable(ground,p)

func walk_to(id: String):
	if targets[id][0].visible and view.is_empty() and pending.is_empty():
		guide = id
		walk(approaches[id],id)

func walk(destination: Vector2, action := ""):
	stop_walk()
	path = Ground.path(ground,corners,leader.position,destination)
	if not path.is_empty():
		path.remove_at(0)
		queued = action
	elif not Marsh.repaired(d.marsh) and destination.x > 650:
		message = "The bridge has a gap. Nori is waiting on the island."
		refresh()

func walk_on_ground(event: InputEvent, surface: Control):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		surface.accept_event()
		if view != "" or not pending.is_empty():
			return
		var goal: Vector2 = event.position+surface.position
		var best := INF
		var nearest := leader.position
		for area in ground:
			var point: Vector2 = goal.clamp(area.position+Vector2.ONE,area.end-Vector2.ONE)
			var distance: float = goal.distance_squared_to(point)
			if distance < best:
				best = distance
				nearest = point
		walk(nearest)

func nearby() -> String:
	var nearest := ""
	var best := 55.0
	for id in approaches:
		var p: Vector2 = approaches[id]
		var distance := leader.position.distance_to(p)
		if targets[id][0].visible and distance < best and Ground.segment(ground,leader.position,p):
			best = distance
			nearest = id
	return nearest

func _input(event):
	if not event is InputEventKey:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and event.is_echo():
		get_viewport().set_input_as_handled()
	elif key == KEY_E:
		if event.pressed and not event.echo:
			app.navigation.use_keyboard()
		get_viewport().set_input_as_handled()
		if not event.pressed:
			e_down = false
		elif not event.echo and not e_down:
			e_down = true
			if view.is_empty() and pending.is_empty():
				stop_walk()
				var id := nearby()
				if id != "":
					interact(id)
	elif key in KEYS:
		if view != "" and event.pressed:
			return
		get_viewport().set_input_as_handled()
		if not event.pressed:
			keys.erase(key)
		elif not event.echo and pending.is_empty():
			app.navigation.use_keyboard()
			keys[key] = KEYS[key]
			stop_walk()

func tick(delta: float):
	if leader == null:
		return
	var before := leader.position
	var action := ""
	if view.is_empty() and pending.is_empty():
		var axis: Vector2 = app.navigation.vector()
		for vector in keys.values():
			axis += vector
		var speed := SPEED*minf(delta,0.045)
		if axis != Vector2.ZERO:
			var step := axis.normalized()*speed
			for offset in [step,Vector2(step.x,0),Vector2(0,step.y)]:
				if offset != Vector2.ZERO and Ground.segment(ground,before,before+offset):
					leader.position += offset
					break
		elif not path.is_empty():
			var goal := path[0]
			leader.position = before.move_toward(goal,speed)
			if leader.position.is_equal_approx(goal):
				path.remove_at(0)
				if path.is_empty():
					action = queued
					queued = ""
	if leader.position.x != before.x:
		facing = 1 if leader.position.x > before.x else -1
	if follower != null:
		explorer.animate(clock,leader.position != before,facing,d.motion)
		update_follower(delta)
	else:
		animate_pet(leader,before)
	if action != "":
		interact(action)
		if not is_inside_tree():
			return
	if before != leader.position and view.is_empty() and pending.is_empty():
		update_landmark()
	var id := nearby()
	walk_help.text = app.walking_prompt()
	cue.text = "" if id == "" else app.landmark_prompt(targets[id][2].text)

func update_follower(delta: float):
	var before := follower.position
	trail.record(leader.position)
	var old_cursor := trail.cursor
	var p := trail.follow(delta)
	if not Ground.segment(ground,before,p):
		# Step through the sampled turn when a straight chord would cut across water.
		var proposed: float = trail.cursor
		trail.cursor = old_cursor
		for at in trail.lengths:
			if at > minf(old_cursor,proposed) and at < maxf(old_cursor,proposed):
				var corner := trail.point_at(at)
				if Ground.segment(ground,before,corner) and absf(at-old_cursor) > absf(trail.cursor-old_cursor):
					trail.cursor = at
		p = trail.point_at(trail.cursor)
	if Ground.segment(ground,before,p):
		follower.position = p
	animate_pet(follower,before)

func animate_pet(actor: Marker2D,before: Vector2):
	var sprite: Sprite2D = actor.get_node("Pet")
	if not is_equal_approx(before.x,actor.position.x):
		sprite.flip_h = actor.position.x < before.x
	sprite.position.y = -32.0
	if d.motion and before != actor.position:
		sprite.position.y -= absf(sin(clock*16))*5

func update_landmark():
	var at := leader.position
	if not noticed_reeds and at.x > 245 and at.y > 487 and at.x < 454:
		noticed_reeds = true
		message = model.FRIENDS[d.hero]+" spots tiny lights in the reeds."
		refresh()
	if not Marsh.repaired(d.marsh):
		return
	var far := at.x > 899
	var near := at.x < 601
	if not (far and not on_island) and not (near and on_island):
		return
	on_island = far
	var next: Dictionary = d.marsh.duplicate(true)
	next.anchor = "concert" if far else "workshop"
	guide = next.anchor
	message = "Nori bows. “Which instrument should lead?”" if far else "The ferry is ready whenever you are."
	write(next)

var mount: Control
var retry: Button

func rect(node: Control,x,y,w,h):
	super.rect(node,x,y,w,h)
	if mount != null:
		node.reparent(mount,false)
	return node

func discard(node):
	if is_instance_valid(node):
		remove_child(node)
		node.queue_free()

func refresh(want := ""):
	var focused := get_viewport().gui_get_focus_owner()
	if want == "" and focused != null:
		want = String(focused.name)
	discard(hud)
	discard(panel)
	panel = null
	if retry != null:
		discard(retry)
		retry = null
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	mount = hud
	box(22,644,1236,138,Color("#fff3d9"),Color("#6f584d"),23)
	var m: Dictionary = d.marsh
	var r := Marsh.active_round(m)
	var step: String = r.get("step","arrival")
	if view == "build":
		hud.hide()
	elif step == "score":
		draw_score(r)
	else:
		var title := "Nori and the sleepy frogs"
		var line := "“Can you wake the reeds? They know how to grow a bridge.”"
		match step:
			"build":
				for i in r.notes.size():
					pic(ART[r.notes[i]],1058+i*53,649,46,46)
				title = "The reeds lifted the planks!"
				line = "Visit the workshop to fit the bridge."
			"island","celebrate":
				title = "Moonbridge is open"
				line = "Walk across to meet Nori and the frogs." if m.concert == "" else Marsh.NAMES[m.concert]+" leads the frogs. Visit the stage to choose again."
		label(title,49,652,782,41,28,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
		label(line,49,696,1179,34,23,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
		label(message,49,735,1170,33,20,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	mount = null
	for id in targets:
		targets[id][0].focus_mode = Control.FOCUS_ALL if view == "" and pending.is_empty() else Control.FOCUS_NONE
	if view != "":
		panel = Control.new()
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		var y := 496 if view == "build" else 634
		# The cover intercepts clicks while the rest of the landscape stays visible.
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(panel)
		mount = panel
		var cover := box(18,y,1244,788-y,Color("#fff3d9"),Color("#7e6354"),23)
		cover.mouse_filter = Control.MOUSE_FILTER_STOP
		match view:
			"build": draw_build(r)
			"concert": draw_concert()
			"workshop": draw_workshop()
		mount = null
	if not pending.is_empty():
		var blocked := panel if panel != null else hud
		for child in blocked.get_children():
			if child is Button:
				child.focus_mode = Control.FOCUS_NONE
		if panel != null:
			mount = panel
			box(46,694,1188,37,CREAM,Color("#852f3b"),9)
			label(message,55,697,1169,31,22,Color("#852f3b"))
			mount = null
		retry = btn("Retry save",1049,101,199,55,retry_save,GOLD,22)
		retry.name = "RetryMarsh"
		retry.grab_focus()
		return
	var control := find_child(want,true,false) as Button if want != "" else null
	if is_instance_valid(control) and control.is_visible_in_tree() and not control.disabled and control.focus_mode != Control.FOCUS_NONE:
		control.grab_focus()
	elif view != "":
		panel.get_node("CloseMarsh").grab_focus()

func draw_score(r: Dictionary):
	var row := Marsh.recipe("scores",r.score.id)
	label("Reed score" if d.marsh.practice.is_empty() else "Practice score",46,649,420,41,27,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	label(row.text,46,688,775,57,24,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	var msg := message
	if msg == "" and r.score.aid:
		msg = "Read one part at a time. Hint can show the next cue."
	label(msg,46,746,780,27,18,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	for i in row.notes.size():
		var x: int = 837+i*56
		var filled: bool = i < r.notes.size()
		box(x,658,47,50,Color("#d4e4c9") if filled else Color("#eee1c9"),Color("#8a9280"),10)
		if filled:
			pic(ART[r.notes[i]],x+2,658,43,48)
		else:
			label(str(i+1),x,659,47,48,18,INK)
	btn("Listen",834,721,118,44,listen,PINE,20).name = "ScoreListen"
	btn("Hint",963,721,104,44,give_hint,GOLD,20).name = "ScoreHint"
	var clear := btn("Clear score",1078,721,151,44,clear_score,NAVY,20)
	clear.name = "ClearScore"
	clear.disabled = r.notes.is_empty()

func draw_build(r: Dictionary):
	var spec := Marsh.layout(r)
	var practice: bool = not d.marsh.practice.is_empty()
	var title := "Workshop  ·  Miniature bridge" if practice else "Workshop  ·  Fit the Moonbridge"
	label(title,43,505,630,41,28,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	var prompt := "%d spaces. Fill the gap." % spec.total
	if spec.fixed > 0:
		prompt = "%d in all · %d fixed" % [spec.total,spec.fixed]
	label(prompt,670,506,348,35,21,INK,false,HORIZONTAL_ALIGNMENT_RIGHT)
	btn("Back",1081,504,151,41,close_panel,NAVY,20).name = "CloseMarsh"
	var unit := minf(67,1008.0/spec.total)
	var start := 52.0
	var end: float = start+spec.total*unit
	for i in int(spec.total):
		box(start+i*unit,557,unit,39,Color("#dce4e0"),Color("#87968d"),4)
	box(end+2,549,8,54,EDGE,EDGE,3)
	var x := start
	if spec.fixed > 0:
		span_piece(x,557,unit,int(spec.fixed),39,FIXED,panel)
		x += spec.fixed*unit
	for i in r.pieces.size():
		var length: int = int(spec.stock[r.pieces[i]])
		span_piece(x,557,unit,length,39,WOOD[i%3],panel)
		x += length*unit
	if overlong >= 0:
		var length := int(spec.stock[overlong])
		var available := Marsh.remaining(r)
		var ghost_unit := minf(unit,110.0/maxi(1,length-available))
		if available > 0:
			box(x,564,end-x,25,Color("#f5ceab"),Color("#a2564d"),4)
		box(end+11,564,(length-available)*ghost_unit,25,Color("#eab394"),Color("#aa5a48"),5)
		label("+%d" % (length-available),end+11,559,(length-available)*ghost_unit,36,17,INK)
	var piece_base := 46.0
	var stock_width := 16.0
	for i in spec.stock.size():
		var width: float = maxf(84,int(spec.stock[i])*stock_width+12)
		var b := btn("",piece_base,620,width,68,add_piece.bind(i),NAVY,20)
		b.name = "Plank%d" % i
		b.tooltip_text = "Plank of %d spaces" % spec.stock[i]
		b.accessibility_name = b.tooltip_text
		var used: bool = i in r.pieces
		b.disabled = used
		span_piece(piece_base+(width-spec.stock[i]*stock_width)/2,632,stock_width,int(spec.stock[i]),40,
			Color("#c2c7bb") if used else WOOD[i%3],panel)
		piece_base += width+10
	var text := message if message != "" else "Choose a plank. It slides into the next open space."
	if message == "" and r.layout.aid:
		text = "Count the empty spaces before you pick a plank."
	label(text,46,699,1170,29,20,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
	var undo := btn("Undo",46,735,143,40,undo_piece,NAVY,20)
	undo.name = "UndoPlank"
	undo.disabled = r.pieces.is_empty() and overlong == -1
	var clear := btn("Clear loose pieces",201,735,234,40,clear_pieces,NAVY,20)
	clear.name = "ClearPlanks"
	clear.disabled = r.pieces.is_empty() and overlong == -1
	btn("Check",1036,733,193,43,check_bridge,GOLD,22).name = "CheckBridge"

func draw_workshop():
	var done: bool = d.marsh.practice.get("step") == "island"
	label("Miniature bridge",48,646,730,43,29,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	var text := "Try a fresh score and plank layout."
	if done:
		text = "Your practice bridge fits. Want to build another?"
	label(text,49,696,742,53,22,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	btn("New practice",827,683,219,58,start_round.bind(true),GOLD,22).name = "StartPractice"
	btn("Back",1071,683,157,58,close_panel,NAVY,22).name = "CloseMarsh"

func draw_concert():
	var choice: String = d.marsh.concert
	var title: String = "Choose a leader for the frogs" if choice == "" else Marsh.NAMES[choice]+" leads the frogs!"
	label(title,48,646,750,43,29,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	btn("Back",1080,648,148,42,close_panel,NAVY,20).name = "CloseMarsh"
	var x := 48
	for id in Marsh.NAMES:
		btn("        "+Marsh.NAMES[id],x,704,180,62,perform.bind(id),GOLD if id == choice else TEAL,23).name = "Lead_"+id
		pic(ART[id],x+9,709,53,50)
		x += 194
	if choice != "":
		pic(preload("res://assets/marsh/memento.svg"),655,704,66,64)
		label("Moonbridge memento\nIn My Adventures",729,702,477,65,22,INK,false,HORIZONTAL_ALIGNMENT_LEFT)

func interact(id: String):
	if view != "" or not pending.is_empty():
		return
	if id == "ferry":
		cancel_input()
		app.open_village("marsh_ferry")
	elif id == "lily":
		opened_lily = not opened_lily
		world.get_node("InteractionPoints/lily/Prop").texture = preload("res://assets/marsh/bloom.svg") if opened_lily else preload("res://assets/marsh/lily.svg")
		message = "A moon lily opened for "+model.FRIENDS[d.hero]+"." if opened_lily else "The moon lily folded its petals."
		var next: Dictionary = d.marsh.duplicate(true)
		next.anchor = "lily"
		write(next)
	elif id == "concert":
		open_panel("concert",id)
	elif id == "workshop":
		match Marsh.active_round(d.marsh).get("step","arrival"):
			"arrival": start_round(false)
			"score":
				message = "Read the score, then visit each instrument in order."
				refresh()
			"build": open_panel("build",id)
			_: open_panel("workshop",id)
	elif id in Marsh.NAMES:
		play_note(id)

func open_panel(which: String,id: String):
	cancel_input()
	app.stop_speech()
	view = which
	opener = id
	overlong = -1
	message = ""
	refresh("CloseMarsh")

func close_panel():
	if not pending.is_empty():
		return
	cancel_input()
	app.stop_speech()
	view = ""
	overlong = -1
	refresh("Target_"+opener)

func start_round(practice: bool):
	if not pending.is_empty():
		return
	var next: Dictionary = d.marsh.duplicate(true)
	if Marsh.start(next,d,practice):
		guide = "workshop"
		message = "Play the notes in order."
		write(next,"ScoreHint")

func listen():
	if not pending.is_empty():
		return
	var r := Marsh.active_round(d.marsh)
	if r.get("step") == "score" and not app.speak(Marsh.recipe("scores",r.score.id).text):
		message = "No English voice is available. The score is right here."
		refresh("ScoreListen")

func give_hint():
	if not pending.is_empty():
		return
	var next: Dictionary = d.marsh.duplicate(true)
	var r := Marsh.active_round(next)
	if r.get("step") != "score":
		return
	message = Marsh.hint(r)
	r.hinted = true
	write(next,"ScoreHint")

func clear_score():
	if not pending.is_empty():
		return
	var next: Dictionary = d.marsh.duplicate(true)
	var r := Marsh.active_round(next)
	if r.get("step") != "score":
		return
	r.notes.clear()
	message = "Ready to start the score again."
	write(next,"ScoreHint")

func play_note(id: String):
	var prop: Sprite2D = world.get_node("InteractionPoints/"+id+"/Prop")
	for name in Marsh.NAMES:
		world.get_node("InteractionPoints/"+name+"/Prop").modulate = Color.WHITE
	prop.modulate = LIT
	if is_instance_valid(feedback_tween):
		feedback_tween.kill()
	for name in Marsh.NAMES:
		world.get_node("InteractionPoints/"+name+"/Prop").rotation = 0
	if d.motion:
		feedback_tween = create_tween()
		var angles: Array = {"bell":[-0.19,0.15,0.0],"drum":[0.09,-0.09,0.0],"shell":[0.22,0.12,0.0]}[id]
		for angle in angles:
			feedback_tween.tween_property(prop,"rotation",angle,0.1)
	play_sound(id,false)
	var next: Dictionary = d.marsh.duplicate(true)
	var r := Marsh.active_round(next)
	if r.get("step") != "score":
		message = Marsh.NAMES[id]+" sounds across the reeds."
		refresh()
		return
	if not Marsh.play(next,id):
		message = "Keep the notes you have. "+Marsh.hint(r)
		refresh()
		return
	message = Marsh.NAMES[id]+" is in the score."
	if r.step == "build":
		guide = "workshop"
		message = "Nori spreads her wings. The bridge pieces are ready."
		write(next,"Target_workshop")
	else:
		write(next)

func add_piece(piece: int):
	if not pending.is_empty():
		return
	var next: Dictionary = d.marsh.duplicate(true)
	var r := Marsh.active_round(next)
	if Marsh.place(r,piece):
		next.anchor = "workshop"
		overlong = -1
		message = ""
		write(next,"CheckBridge")
	else:
		var extra := int(Marsh.layout(r).stock[piece])-Marsh.remaining(r)
		if extra > 0:
			overlong = piece
			message = "This plank sticks out by %d. Pick a shorter piece or use Undo." % extra
			refresh("Plank%d" % piece)

func undo_piece():
	change_pieces(false)

func clear_pieces():
	change_pieces(true)

func change_pieces(clear: bool):
	if not pending.is_empty():
		return
	var next: Dictionary = d.marsh.duplicate(true)
	var r := Marsh.active_round(next)
	if clear:
		r.pieces.clear()
	elif overlong == -1:
		r.pieces.pop_back()
	overlong = -1
	message = ""
	write(next,"Plank%d" % first_unused(r))

func first_unused(r: Dictionary) -> int:
	for i in Marsh.layout(r).stock.size():
		if i not in r.pieces:
			return i
	return 0

func check_bridge():
	if not pending.is_empty():
		return
	var next: Dictionary = d.marsh.duplicate(true)
	var r := Marsh.active_round(next)
	var missing := Marsh.remaining(r)
	if missing != 0:
		overlong = -1
		message = "%d open %s. Add planks to fill the gap." % [missing,"space" if missing == 1 else "spaces"]
		refresh("Plank%d" % first_unused(r))
		return
	if Marsh.repair(next):
		message = "The planks fit. Take your first step onto the Moonbridge."
		guide = "concert"
		write(next,"Target_concert")

func perform(id: String):
	if not pending.is_empty():
		return
	var next: Dictionary = d.marsh.duplicate(true)
	if Marsh.perform(next,id):
		write(next,"Lead_"+id,"perform")

func play_sound(id: String, concert: bool):
	if d.sound:
		app.player.stream = voices[id][int(concert)]
		app.player.play()

func write(candidate: Dictionary,want := "",effect := ""):
	if not pending.is_empty():
		return
	if not app.save_fields({"marsh":candidate}):
		pending = {"data":candidate,"message":message,"effect":effect}
		pending_focus = want
		cancel_input()
		message = "Could not save. Retry to keep this move."
		refresh()
		return
	after_write(want,effect)

func retry_save():
	if pending.is_empty() or not app.save_fields({"marsh":pending.data}):
		return
	var effect: String = pending.effect
	message = pending.message
	pending.clear()
	after_write(pending_focus,effect)

func after_write(want: String,effect: String):
	var step: String = Marsh.active_round(d.marsh).get("step","arrival")
	if view == "build" and step == "island":
		view = "" if d.marsh.practice.is_empty() else "workshop"
		if view == "workshop":
			want = "StartPractice"
	elif view == "workshop" and step == "score":
		view = ""
	refresh_world()
	refresh(want)
	if effect == "perform":
		play_sound(d.marsh.concert,true)
		if d.motion:
			var nori: Sprite2D = world.get_node("Stage/Nori")
			if is_instance_valid(performance_tween):
				performance_tween.kill()
			performance_tween = nori.create_tween()
			performance_tween.tween_property(nori,"rotation",-0.13,0.18)
			performance_tween.tween_property(nori,"rotation",0.0,0.24)
			for i in 3:
				var frog: Sprite2D = world.get_node("Stage/Frog"+str(i))
				var y := frog.position.y
				var hop := frog.create_tween()
				hop.tween_interval(i*0.095)
				hop.tween_property(frog,"position:y",y-[16,10,7][i],0.13)
				hop.tween_property(frog,"position:y",y,0.21)
