extends "res://ui/page.gd"

const Home = preload("res://core/garden_home.gd")
const Picnic = preload("res://core/picnic.gd")
const Ground = preload("res://core/walk_ground.gd")
const History = preload("res://core/walk_history.gd")
const PanelPage = preload("res://ui/garden_panel.gd")
const POST = preload("res://core/delivery.gd")
const MARSH_PAGE = preload("res://ui/glowreed_marsh.gd")
const STAR = preload("res://assets/garden/star_glow.svg")
const PLAIN = preload("res://assets/garden/plain.svg")
const SPEED = 335.0
const MOVE = {KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN,
	KEY_A:Vector2.LEFT,KEY_D:Vector2.RIGHT,KEY_W:Vector2.UP,KEY_S:Vector2.DOWN}
const TABLE = Color("#fff5dd")

var world: Node2D
var leader: Marker2D
var follower: Marker2D
var explorer: Node2D
var trail := History.new()
var keys := {}
var e_down := false
var path := PackedVector2Array()
var queued := ""
var ground: Array[Rect2]
var corners: Array[Vector2]
var approaches: Dictionary
var targets := {}
var source := {}
var site_names := {}
var panel: Control
var opener := ""
var caption: Label
var message: Label
var keyboard: Label
var arrival: String
var picnic_action: Button
var gift_layer: Node2D
var serving: Node2D
var reaction_layer: Node2D
var reaction: Tween
var music_light: Sprite2D
var facing := 1

func build():
	world = Home.SCENE.instantiate()
	add_child(world)
	ground = Home.areas(world)
	corners = Home.corners(world)
	approaches = Home.approaches(world)
	source = Home.souvenirs(d)
	leader = world.get_node("Actors/Leader")
	follower = world.get_node("Actors/Follower")
	if d.play_mode == Explorer.EXPLORER:
		leader.get_node("Pet").hide()
		leader.get_node("Shadow").hide()
		explorer = EXPLORER_SCENE.instantiate()
		explorer.scale = Vector2.ONE*0.69
		leader.add_child(explorer)
		explorer.set_outfit(d.appearance)
	reset_follower()
	update_party()
	var surface: Control = world.get_node("GroundInput")
	surface.gui_input.connect(click_ground.bind(surface))
	gift_layer = add_layer(world.get_node("Beds"),"Gifts")
	serving = add_layer(world.get_node("Blanket"),"Settings")
	reaction_layer = add_layer(world.get_node("Beds"),"Reaction")
	draw_garland()
	draw_souvenirs()
	make_targets()
	box(0,-4,1280,85,NAVY,NAVY,0)
	btn("Map",22,16,113,49,leave_map,NAVY,22).name = "GardenMap"
	label("My garden",155,7,480,64,38,CREAM,false,HORIZONTAL_ALIGNMENT_LEFT)
	keyboard = label("",486,10,426,56,19,PALE,false,HORIZONTAL_ALIGNMENT_RIGHT)
	btn("Party",928,16,139,49,open_panel.bind("party","GardenParty"),TEAL,22).name = "GardenParty"
	btn("Friends",1081,16,171,49,app.open_friends_from_garden,NAVY,22).name = "GardenFriends"
	box(22,668,1236,111,TABLE,EDGE,22)
	caption = label("",48,674,1184,44,27,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	message = label("",48,720,807,49,21,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	btn("Listen",879,707,123,49,listen_arrival,NAVY,20).name = "GardenListen"
	picnic_action = btn("",1015,707,216,49,visit_arrival,GOLD,20)
	picnic_action.name = "GardenPicnic"
	refresh_display()
	get_window().focus_exited.connect(cancel_input)
	if app.route == "gift" and app.garden_gift:
		app.garden_gift = false
		var bed := "bed%d" % app.gift_id
		leader.position = approaches[bed]
		reset_follower()
		open_panel("gift","Target_"+bed,app.gift_id)
	else:
		targets[arrival][0].grab_focus()

func add_layer(parent: Node, title: String) -> Node2D:
	var layer := Node2D.new()
	layer.name = title
	parent.add_child(layer)
	return layer

func sprite(parent: Node, art: Texture2D, at: Vector2, size: float) -> Sprite2D:
	var prop := Sprite2D.new()
	prop.texture = art
	prop.position = at
	prop.scale = Vector2.ONE*size/maxf(art.get_width(),art.get_height())
	parent.add_child(prop)
	return prop

func erase_children(parent: Node):
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func draw_garland():
	var layer := world.get_node("Lights")
	var counts := Home.garland(d.stars)
	for x in [410,1217]:
		var post := Line2D.new()
		post.width = 7
		post.default_color = Color("#795b43")
		post.points = PackedVector2Array([Vector2(x,237),Vector2(x,315)])
		layer.add_child(post)
	for section in 5:
		var ribbon := Line2D.new()
		ribbon.width = 2
		ribbon.default_color = Color("#466448")
		layer.add_child(ribbon)
		for i in 9:
			var t := i/8.0
			var at := Vector2(411+section*162+157*t,239+38*sin(t*PI)+10*sin(section*0.78))
			ribbon.add_point(at)
			if i > 0 and i < 8:
				var earned: bool = i <= counts[section]
				var lamp := sprite(layer,STAR,at,38 if earned else 26)
				lamp.modulate = Color.WHITE if earned else Color("#59727da7")
				if d.stars >= 35:
					lamp.scale *= 1.19

func draw_souvenirs():
	var layer := world.get_node("Souvenirs")
	if source.lantern != "":
		var window_at := Vector2(187,321) if source.lantern == "cottage" else Vector2(73,311)
		sprite(layer,preload("res://assets/gifts/gift4.svg"),window_at,37)
		sprite(layer,STAR,window_at,62).modulate.a = 0.55
	if source.chime:
		sprite(layer,preload("res://assets/rain/chime.svg"),Vector2(328,333),53)
	if source.raft:
		sprite(layer,preload("res://assets/rain/raft.svg"),Vector2(791,278),63)
	var line := Line2D.new()
	line.width = 3
	line.default_color = Color("#efcb8a")
	line.points = PackedVector2Array([Vector2(337,309),Vector2(395,321),Vector2(453,309)])
	layer.add_child(line)
	for i in POST.CONTENT.data.destinations.size():
		var home: Dictionary = POST.CONTENT.data.destinations[i]
		var owned: bool = home.id in source.postcards
		if owned:
			var card := box(340+i*38,317,32,34,TABLE,EDGE,5)
			card.reparent(layer,false)
			sprite(layer,load(POST.location(home.location).art),Vector2(356+i*38,333),28)
		else:
			sprite(layer,preload("res://assets/post/envelope.svg"),Vector2(356+i*38,330),20).modulate.a = 0.52
	if source.concert != "":
		sprite(layer,preload("res://assets/garden/music.svg"),Vector2(934,335),73)
		music_light = sprite(layer,STAR,Vector2(964,311),36)
		music_light.hide()

func make_targets():
	var names := {"basket":"Picnic basket","blanket":"Picnic blanket","memory":"Garden stories","postcards":"Postcards","music":"Music box"}
	for i in 5:
		names["bed%d" % i] = model.FRIENDS[i+1]+"’s bed"
	for id in approaches:
		var mark: Marker2D = world.get_node("Landmarks/"+id)
		var at := mark.position
		var width := 126 if id in ["basket","blanket","memory"] else 114
		var b := btn("",at.x-width/2,at.y-43,width,71,walk_to.bind(id))
		b.name = "Target_"+id
		b.tooltip_text = names[id]
		b.accessibility_name = names[id]
		b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		b.add_theme_stylebox_override("hover",skin(Color(1,0.96,0.75,0.16),PALE,12,0))
		b.add_theme_stylebox_override("pressed",skin(Color(1,0.9,0.66,0.23),GOLD,12,0))
		var plate := box(at.x-width/2,at.y+2,width,29,NAVY,PALE,9)
		var text := label(names[id],at.x-width/2,at.y+1,width,29,16,CREAM)
		targets[id] = [b,plate,text]
		site_names[id] = names[id]
	targets.music[0].visible = source.concert != ""
	targets.music[1].visible = source.concert != ""
	targets.music[2].visible = source.concert != ""

func reset_follower():
	var staging := leader.position+Vector2(-68,0)
	if not Ground.segment(ground,leader.position,staging):
		staging = leader.position+Vector2(68,0)
	if not Ground.segment(ground,leader.position,staging):
		staging = leader.position
	follower.position = staging
	trail.reset(leader.position,staging)

func update_party():
	var hero: int = d.hero
	follower.visible = explorer != null
	set_pet(follower if explorer != null else leader,hero)
	var residents := Home.residents(d.wins,hero)
	for i in 6:
		var resident: Marker2D = world.get_node("Actors/Resident%d" % i)
		resident.visible = i in residents
		set_pet(resident,i)

func set_pet(actor: Marker2D, id: int):
	var animal: Sprite2D = actor.get_node("Pet")
	animal.region_rect.position = Vector2((id%3)*512,floori(id/3.0)*512)

func refresh_display():
	erase_children(gift_layer)
	for i in 5:
		var item: int = d.garden[i]
		var preview: bool = is_instance_valid(panel) and panel.kind == "gift" and panel.bed == i and panel.draft >= 0 and panel.pending.is_empty()
		if preview:
			item = panel.draft
		if item < 0:
			continue
		var soil: Sprite2D = world.get_node("Beds/Soil%d" % i)
		var plant := sprite(gift_layer,load("res://assets/gifts/gift%d.svg" % item),soil.position+Vector2(0,-23),73)
		if preview:
			plant.modulate.a = 0.77
			var flag := label("Preview",soil.position.x-42,soil.position.y-83,84,27,17,CREAM)
			var base := box(soil.position.x-42,soil.position.y-83,84,27,NAVY,PALE,7)
			base.reparent(gift_layer,false)
			flag.reparent(gift_layer,false)
	var p: Dictionary = d.picnic
	var a: Dictionary = p.active
	var done: Dictionary = p.done
	var editing: bool = is_instance_valid(panel) and panel.kind == "picnic" and a.get("step") in ["share","scene"]
	var show_active: bool = editing or (done.is_empty() and a.get("cloth","") != "")
	var visible_cloth: String = a.get("cloth","") if show_active else done.get("cloth","")
	var nighttime: bool = done.get("scene") == "starlight"
	world.get_node("Night").visible = nighttime
	world.get_node("Path").modulate = Color("#a4aabd") if nighttime else Color.WHITE
	world.get_node("Blanket/Cloth").texture = PLAIN if visible_cloth == "" else fabric(visible_cloth)
	erase_children(serving)
	if show_active:
		draw_table(Picnic.plates(a),Picnic.spec(a).fixed,Picnic.tray_count(a))
	elif not done.is_empty():
		var layout := Picnic.row("layouts",done.layout.id)
		draw_table(done.plates,layout.fixed,int(layout.total-done.plates[0]-done.plates[1]))
	arrival = Picnic.landmark(p)
	picnic_action.text = "Visit the basket" if arrival == "basket" else ("Continue picnic" if not a.is_empty() else "Visit the blanket")
	picnic_action.accessibility_name = picnic_action.text
	picnic_action.disabled = is_instance_valid(panel)
	get_node("GardenListen").disabled = is_instance_valid(panel)
	for id in targets:
		var widgets: Array = targets[id]
		widgets[0].focus_mode = Control.FOCUS_NONE if is_instance_valid(panel) else Control.FOCUS_ALL
		widgets[1].add_theme_stylebox_override("panel",skin(GOLD if id == arrival else NAVY,PALE,9,2))
		widgets[2].add_theme_color_override("font_color",INK if id == arrival else CREAM)
	caption.text = "Pip’s Starlight Picnic"
	if not a.is_empty():
		message.text = "Your picnic is waiting. Visit the blanket to continue."
	elif not done.is_empty():
		message.text = "Visit the blanket to see your table. "+Picnic.REACTIONS[d.hero]
	else:
		message.text = "Pip says, “Will you help me set the table?” Visit the basket to read the invitation."

func visit_arrival():
	walk_to(arrival)

func listen_arrival():
	if not app.speak(message.text):
		caption.text = "No English voice · Read the invitation below"

func fabric(id: String) -> Texture2D:
	return load(Picnic.row("choices",id).art)

func draw_table(counts: Array, fixed: Array, spare: int):
	pic(preload("res://assets/garden/tray.svg"),771,416,100,34).reparent(serving,false)
	for i in mini(spare,20):
		icon("berry",781+i%10*8,425+floori(i/10.0)*8,8).reparent(serving,false)
	for i in 2:
		var x := 749+123*i
		var plate := box(x-55,458,108,69,Color("#fff1da"),Color("#89664b"),25)
		plate.reparent(serving,false)
		if i == 0:
			pet(0,x-15,438,28).reparent(serving,false)
		else:
			pic(preload("res://assets/post/leaf.svg"),x-12,441,24,22).reparent(serving,false)
		for index in mini(int(counts[i]),20):
			var bx: int = x-42+21*(index%5)
			var by: int = 467+floori(index/5.0)*13
			if index < fixed[i]:
				box(bx-2,by-1,19,16,Color("#9cc5af"),Color("#507b65"),2).reparent(serving,false)
			icon("berry",bx,by,14).reparent(serving,false)
			if index < fixed[i]:
				label("×",bx+5,by+2,12,12,9,NAVY).reparent(serving,false)
		box(x-18,524,36,23,NAVY,PALE,7).reparent(serving,false)
		var count := label(str(counts[i]),x-18,524,36,23,16,CREAM)
		count.name = "PlateCount%d" % i
		count.reparent(serving,false)

func leave_map():
	if app.route == "gift":
		app.go("result","PickGardenGift")
	else:
		app.go("map",app.garden_return)

func dismiss() -> bool:
	if is_instance_valid(panel):
		panel.go_back()
	else:
		leave_map()
	return true

func open_panel(kind: String, focus: String, value = -1):
	cancel_input()
	app.stop_speech()
	opener = focus
	if is_instance_valid(panel):
		remove_child(panel)
		panel.queue_free()
	panel = PanelPage.new()
	add_child(panel)
	panel.open(self,kind,value)
	refresh_display()
	get_node("GardenFriends").disabled = true
	get_node("GardenParty").disabled = true

func close_panel():
	cancel_input()
	app.stop_speech()
	if app.route == "gift":
		app.go("result","PickGardenGift")
		return
	var old := panel
	panel = null
	remove_child(old)
	old.queue_free()
	refresh_display()
	get_node("GardenFriends").disabled = false
	get_node("GardenParty").disabled = false
	var focus: Control = get_node_or_null(opener)
	if focus != null:
		focus.grab_focus()

func nearby() -> String:
	var id := ""
	var best := 66.0
	for key in approaches:
		var target: Vector2 = approaches[key]
		var distance := leader.position.distance_to(target)
		if distance < best and targets[key][0].visible and Ground.segment(ground,leader.position,target):
			id = key
			best = distance
	return id

func interact(id: String):
	match id:
		"basket","blanket": open_panel("picnic","Target_"+id)
		"memory": open_panel("memory","Target_memory")
		"postcards": open_panel("postcards","Target_postcards")
		"music":
			open_panel("music","Target_music")
			play_music()
		_:
			if id.begins_with("bed"):
				open_panel("bed","Target_"+id,int(id.trim_prefix("bed")))

func play_music():
	if source.concert == "":
		return
	music_light.show()
	var notes: Array = MARSH_PAGE.MUSIC[source.concert][1]
	if d.sound:
		app.player.stream = app.make_bell(notes)
		app.player.play()
	if d.motion:
		var tween := music_light.create_tween()
		tween.tween_property(music_light,"scale",Vector2.ONE*0.85,0.23)
		tween.tween_property(music_light,"scale",Vector2.ONE*0.56,0.45)

func visit_gift(i: int):
	var gift: int = d.garden[i]
	if gift < 0:
		return
	erase_children(reaction_layer)
	if is_instance_valid(reaction):
		reaction.kill()
	var at: Vector2 = world.get_node("Beds/Soil%d" % i).position
	var arts := ["post/flower","post/light","rain/drop","star","rain/bell","post/feather","berry","post/flower","post/flag","star"]
	for j in 3:
		var prop := sprite(reaction_layer,load("res://assets/"+arts[gift]+".svg"),at+Vector2(-32+j*31,-58-j%2*15),22)
		if d.motion:
			reaction = prop.create_tween()
			reaction.tween_property(prop,"position:y",prop.position.y-28,0.52)
			reaction.tween_property(prop,"modulate:a",0.48,0.38)
	caption.text = model.GIFTS[gift]
	message.text = Home.REACTIONS[gift]
	app.chime(0)

func controller_scope() -> Node:
	return panel if is_instance_valid(panel) else self

func controller_walking() -> bool:
	return not (is_instance_valid(panel))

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

func plan(at: Vector2, id := ""):
	stop_walk()
	path = Ground.path(ground,corners,leader.position,at)
	if not path.is_empty():
		path.remove_at(0)
		queued = id

func walk_to(id: String):
	if not is_instance_valid(panel):
		plan(approaches[id],id)

func click_ground(event: InputEvent, surface: Control):
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	surface.accept_event()
	if is_instance_valid(panel):
		return
	var goal: Vector2 = surface.position+event.position
	var best := INF
	var nearest := leader.position
	for area in ground:
		var point: Vector2 = goal.clamp(area.position+Vector2.ONE,area.end-Vector2.ONE)
		if goal.distance_squared_to(point) < best:
			best = goal.distance_squared_to(point)
			nearest = point
	plan(nearest)

func _input(event):
	if not event is InputEventKey:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and event.echo:
		get_viewport().set_input_as_handled()
	elif key == KEY_E:
		if event.pressed and not event.echo:
			app.navigation.use_keyboard()
		get_viewport().set_input_as_handled()
		if not event.pressed:
			e_down = false
		elif not event.echo and not e_down:
			e_down = true
			if not is_instance_valid(panel):
				stop_walk()
				var id := nearby()
				if id != "":
					interact(id)
	elif key in MOVE:
		if is_instance_valid(panel) and event.pressed:
			return
		get_viewport().set_input_as_handled()
		if not event.pressed:
			keys.erase(key)
		elif not event.echo:
			app.navigation.use_keyboard()
			keys[key] = MOVE[key]
			stop_walk()

func tick(delta: float):
	if leader == null:
		return
	var before := leader.position
	var action := ""
	if not is_instance_valid(panel):
		var axis: Vector2 = app.navigation.vector()
		for direction in keys.values():
			axis += direction
		var distance := SPEED*minf(0.045,delta)
		if axis != Vector2.ZERO:
			var step := axis.normalized()*distance
			for offset in [step,Vector2(step.x,0),Vector2(0,step.y)]:
				if offset != Vector2.ZERO and Ground.segment(ground,before,before+offset):
					leader.position += offset
					break
		elif not path.is_empty():
			leader.position = before.move_toward(path[0],distance)
			if leader.position.is_equal_approx(path[0]):
				path.remove_at(0)
				if path.is_empty():
					action = queued
					queued = ""
	if leader.position.x != before.x:
		facing = 1 if leader.position.x > before.x else -1
	if explorer != null:
		explorer.animate(clock,leader.position != before,facing,d.motion)
		follow_party(delta)
	else:
		animate_pet(leader,before)
	if action != "":
		interact(action)
	var id := nearby()
	keyboard.text = app.walking_prompt() if id == "" else app.landmark_prompt(site_names[id])

func follow_party(delta: float):
	var before := follower.position
	trail.record(leader.position)
	var old_cursor := trail.cursor
	var next := trail.follow(delta)
	if not Ground.segment(ground,before,next):
		var proposed := trail.cursor
		trail.cursor = old_cursor
		for at in trail.lengths:
			if at > minf(old_cursor,proposed) and at < maxf(old_cursor,proposed):
				if Ground.segment(ground,before,trail.point_at(at)):
					trail.cursor = at
		next = trail.point_at(trail.cursor)
	if Ground.segment(ground,before,next):
		follower.position = next
	animate_pet(follower,before)

func animate_pet(actor: Marker2D, before: Vector2):
	var pet_sprite: Sprite2D = actor.get_node("Pet")
	if before.x != actor.position.x:
		pet_sprite.flip_h = actor.position.x < before.x
	pet_sprite.position.y = -32
	if d.motion and before != actor.position:
		pet_sprite.position.y -= absf(sin(clock*16))*5
