extends "res://ui/page.gd"

const WalkGround = preload("res://core/walk_ground.gd")
const Delivery = preload("res://core/delivery.gd")
const PostPanel = preload("res://ui/post_panel.gd")
const MailFlag = preload("res://assets/post/flag.svg")
const WalkHistory = preload("res://core/walk_history.gd")
const Village = preload("res://core/village.gd")
const Rain = preload("res://core/rain_bell.gd")
const RainPanel = preload("res://ui/rain_panel.gd")
const World = preload("res://ui/pebblebrook.tscn")
const SPEED = 388.0
const REACH = 66.0
const MOVE_KEYS = {KEY_LEFT:Vector2.LEFT, KEY_A:Vector2.LEFT,
	KEY_RIGHT:Vector2.RIGHT, KEY_D:Vector2.RIGHT, KEY_UP:Vector2.UP,
	KEY_W:Vector2.UP, KEY_DOWN:Vector2.DOWN, KEY_S:Vector2.DOWN}
const NAMES = {"sign":"Read sign", "moon":"Moon", "sun":"Sun", "jar":"Check jar", "near_seeds":"Seeds",
	"far_seeds":"Seeds", "cottage":"Cottage", "bridge":"Bridge", "rain_bell":"Rain Bell",
	"bench":"Workbench", "rain_chime":"Rain Chime", "lily_raft":"Lily Raft", "marsh_ferry":"Marsh ferry"}

var v: Dictionary
var world: Node2D
var leader: Marker2D
var leader_pet: Sprite2D
var speaker: String
var explorer: Node2D
var follower: Marker2D
var follow_pet: Sprite2D
var history: RefCounted
var facing := 1
var points := {}
var approaches := {}
var targets := {}
var ground: Array[Rect2]
var corners: Array[Vector2]
var path := PackedVector2Array()
var queued := ""
var keys := {}
var moving_lamp := false
var message := ""
var next_step: Label
var detail: Label
var feedback: Label
var keyboard: Label
var walk_help: Label
var weather_cue: Label
var listen_button: Button
var hint_button: Button
var minus_button: Button
var move_button: Button
var replay_button: Button
var retry_button: Button
var marks: Control
var weather_panel: Control
var weather_opener := ""
var focus_modes := {}
var pennant: Sprite2D
var clapper: Sprite2D
var raft_right := false
var weather_tween: Tween
var chime_tween: Tween
var guide_marker := ""
var post_mode := false
var mail_caption: Label
var mail_note: Label
var mail_nav: Button
var mail_buttons: Array[Control] = []
var mail_locations := {}
var mail_flags := {}
var mail_message := ""
var lantern_labels: Array[Control] = []

func build():
	v = d.village
	world = World.instantiate()
	add_child(world)
	for place in Delivery.CONTENT.data.locations:
		mail_locations[place.marker] = place.id
	guide_marker = app.village_highlight
	app.village_highlight = ""
	post_mode = guide_marker in mail_locations or (guide_marker == "" and Delivery.active(d.post))
	var surface: Control = world.get_node("GroundInput")
	surface.gui_input.connect(walk_on_ground.bind(surface))
	leader = world.get_node("Actors/Leader")
	leader_pet = leader.get_node("Pet")
	var guide: Marker2D = world.get_node("Actors/Guide")
	var guide_id := 1 if d.wins[0] > 0 else 0
	speaker = model.FRIENDS[guide_id]
	set_pet(leader_pet, d.hero)
	set_pet(guide.get_node("Pet"), guide_id)
	guide.visible = d.hero != guide_id
	for region in world.get_node("Obstacles/Walkable").get_children():
		ground.append(region.get_rect())
	if d.play_mode == Explorer.EXPLORER:
		build_party()
	for marker in world.get_node("Obstacles/Waypoints").get_children():
		corners.append(marker.position)
	for point in world.get_node("InteractionPoints").get_children():
		var id := String(point.name)
		points[id] = point
		approaches[id] = point.position + point.get_node("Approach").position
		var p: Vector2 = point.position
		var width := 110
		var top := 64 if id == "bench" else 76
		var bottom := 40
		if id == "marsh_ferry":
			width = 69
			top = 54
			bottom = 35
		if id in mail_locations:
			var place: String = mail_locations[id]
			width = 112 if place == "post" else (88 if place == "feather" else 76)
			top = 56 if place == "post" else (25 if place.begins_with("spark") else 40)
			bottom = 30
		var b := btn("",p.x-width/2,p.y-top,width,top+bottom,walk_to.bind(id),TEAL)
		b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		b.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
		b.add_theme_stylebox_override("hover",skin(Color(1,0.97,0.68,0.16),PALE,19,0))
		b.add_theme_stylebox_override("pressed",skin(Color(1,0.97,0.68,0.30),GOLD,19,0))
		b.tooltip_text = target_name(id)
		b.accessibility_name = b.tooltip_text
		b.name = "Target_" + id
		var label_width := width if id in mail_locations or id == "marsh_ferry" else 108
		var label_height := 29 if id == "mail_post" else (23 if id in mail_locations else 31)
		var plate := box(p.x-label_width/2,p.y+5,label_width,label_height,NAVY,PALE,9 if id in mail_locations else 12)
		var caption := label("Marsh" if id == "marsh_ferry" else target_name(id),p.x-label_width/2,p.y+5,label_width,label_height,17 if id == "marsh_ferry" else (13 if id in mail_locations and id != "mail_post" else 18),CREAM)
		targets[id] = [b,plate,caption]
		if id in mail_locations and not Delivery.home(mail_locations[id]).is_empty():
			var flag := Sprite2D.new()
			flag.texture = MailFlag
			flag.scale = Vector2.ONE*0.63
			flag.position = Vector2(20,-49)
			point.add_child(flag)
			mail_flags[id] = flag
	pennant = Sprite2D.new()
	pennant.texture = RainPanel.WEATHER_ART.pennant
	pennant.position = points.lily_raft.get_node("Prop").position
	pennant.scale = points.lily_raft.get_node("Prop").scale
	points.lily_raft.add_child(pennant)
	clapper = Sprite2D.new()
	clapper.texture = RainPanel.WEATHER_ART.clapper
	clapper.position = Vector2(0,-32)
	clapper.scale = Vector2.ONE*0.33
	points.rain_bell.add_child(clapper)
	build_hud()
	build_mail_hud()
	if guide_marker == "marsh_ferry":
		position_party(guide_marker)
	elif post_mode and not d.post.letter.is_empty():
		position_mail_party(d.post.letter.anchor)
	if Village.start(v, d.reading, d.math):
		app.save(false)
	refresh()
	refresh_weather()
	refresh_mail()
	if guide_marker in targets and targets[guide_marker][0].visible:
		targets[guide_marker][0].grab_focus()
	get_window().focus_exited.connect(cancel_input)

func build_party():
	leader_pet.hide()
	leader.get_node("Shadow").hide()
	explorer = EXPLORER_SCENE.instantiate()
	explorer.scale = Vector2.ONE * 0.74
	leader.add_child(explorer)
	explorer.set_outfit(d.appearance)
	follower = world.get_node("Actors/Follower")
	follow_pet = follower.get_node("Pet")
	set_pet(follow_pet,d.hero)
	follower.show()
	history = WalkHistory.new()
	var staging := follower.position if clear_segment(follower.position,leader.position) else leader.position
	history.reset(leader.position,staging)
	follower.position = staging

func set_pet(sprite: Sprite2D, id: int):
	sprite.region_rect.position = Vector2((id % 3)*512, floori(id / 3.0)*512)

func build_hud():
	world.get_node("HUD/Header").add_theme_stylebox_override("panel",skin(NAVY,NAVY,0,0))
	world.get_node("HUD/Instructions").add_theme_stylebox_override("panel",skin(CREAM,EDGE,23))
	world.get_node("HUD/Actions").add_theme_stylebox_override("panel",skin(NAVY,PALE,23))
	back().name = "VillageMap"
	label("Pebblebrook",204,5,520,61,43,CREAM,false,HORIZONTAL_ALIGNMENT_LEFT)
	weather_cue = label("",209,62,490,30,20,PALE,false,HORIZONTAL_ALIGNMENT_LEFT)
	walk_help = label("",735,15,512,32,22,CREAM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	keyboard = label("",682,49,565,33,22,PALE,false,HORIZONTAL_ALIGNMENT_RIGHT)
	next_step = label("",44,658,712,35,24,TEAL,false,HORIZONTAL_ALIGNMENT_LEFT)
	detail = label("",44,692,712,53,23,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	feedback = label("",44,744,713,28,19,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
	listen_button = btn("Listen",807,660,118,48,listen,PINE,21)
	hint_button = btn("Hint",936,660,118,48,give_hint,GOLD,21)
	minus_button = btn("Return 1 seed",1065,660,175,48,return_seed,PINE,20)
	move_button = btn("Move lantern",807,719,172,48,toggle_move,PINE,21)
	replay_button = btn("Play again",991,719,140,48,replay,GOLD,21)
	retry_button = btn("Retry save",1139,719,102,48,retry_save,GOLD,17)
	marks = Control.new()
	rect(marks,44,726,713,22)
	lantern_labels.assign([next_step,detail,feedback,marks,listen_button,hint_button,minus_button,move_button,replay_button,retry_button])

func refresh():
	for control in lantern_labels:
		control.show()
	var clue: Array = Village.CLUES[v.clue]
	var site: String = v.lamp
	world.get_node("InteractionPoints/cottage/Light").visible = site == "cottage"
	world.get_node("InteractionPoints/bridge/Light").visible = site == "bridge"
	var basket: String = clue[2]
	var basket_open: bool = v.stage in ["seeds","hang","lit"]
	points[basket].get_node("Prop").region_rect.position.x = 768 if basket_open else 128 if basket == "moon" else 256
	points.jar.visible = basket_open
	for widget in targets.jar:
		widget.visible = basket_open
	for id in targets:
		var widgets: Array = targets[id]
		var active := active_target(id)
		var style: StyleBox = skin(GOLD,EDGE,12,3) if active else skin(NAVY,PALE,12,2)
		widgets[1].add_theme_stylebox_override("panel",style)
		widgets[2].add_theme_color_override("font_color",INK if active else CREAM)
	feedback.text = message
	if moving_lamp:
		next_step.text = "Move your lantern"
		detail.text = "Choose the Cottage or Bridge post."
	else:
		match v.stage:
			"sign":
				next_step.text = speaker + " needs a light"
				detail.text = "Read the sign to find the lantern jar."
				if feedback.text.is_empty():
					feedback.text = "Pip is helping Clover." if speaker == "Pip" else "Clover wants to guide everyone home."
			"basket":
				next_step.text = "Find the basket"
				detail.text = clue[0]
				if v.read_help != "":
					feedback.text = ("Try again. " if v.read_help == "wrong" else "") + clue[1]
			"seeds":
				next_step.text = "Fill the jar   ·   %d added" % v.seeds
				detail.text = math_line()
				if v.checked == v.seeds:
					var difference: int = v.math.target-v.math.fixed-v.seeds
					feedback.text = ("Add %d more. Check again." % difference if difference > 0
						else "Return %d. Check again." % -difference)
				elif v.math_hint:
					feedback.text = "Add %d seeds. Count the gold marks, then check the jar." % (v.math.target-v.math.fixed)
				elif feedback.text.is_empty():
					feedback.text = "Tap a seed patch, then visit Check jar."
			"hang":
				next_step.text = "Where should the light go?"
				detail.text = "Choose the Cottage or Bridge post."
			"lit":
				next_step.text = "Lantern at the " + site.capitalize()
				detail.text = speaker + " says, “Now everyone can find their way home!”"
				if feedback.text.is_empty():
					feedback.text = "You can move your light or play again."
	detail.position.y = 682 if v.stage == "seeds" and not moving_lamp else 691
	detail.size.y = 43 if v.stage == "seeds" and not moving_lamp else 53
	for child in marks.get_children():
		marks.remove_child(child)
		child.queue_free()
	if v.stage == "seeds" and not moving_lamp:
		draw_marks()
	hint_button.visible = not moving_lamp and v.stage in ["basket", "seeds"]
	minus_button.visible = not moving_lamp and v.stage == "seeds"
	minus_button.disabled = v.seeds == 0
	move_button.visible = site != ""
	move_button.text = "Cancel move" if moving_lamp else "Move lantern"
	replay_button.visible = v.stage == "lit" and not moving_lamp and v.turn < Village.MAX_TURNS
	retry_button.visible = app.save_pending
	if app.save_pending:
		feedback.text = "Could not save. Retry save before quitting."
	update_mail_hud()
	update_keyboard()

func math_line() -> String:
	var task: Dictionary = v.math
	match task.level:
		0: return "Put %d seeds in the jar." % task.target
		1: return "Put %d + %d seeds in the jar." % [task.part, task.target-task.part]
		_: return "%d + ? = %d. How many seeds do you add?" % [task.fixed,task.target]

func draw_marks():
	var fixed: int = v.math.fixed
	for i in fixed + v.seeds:
		var dot := Panel.new()
		var locked: bool = i < fixed
		var style := skin(Color("#b0d6ee") if locked else GOLD,INK,3 if locked else 10,0)
		style.set_border_width_all(2)
		dot.add_theme_stylebox_override("panel",style)
		dot.position = Vector2(i*19,1)
		dot.size = Vector2(17,17)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marks.add_child(dot)
	var caption := Label.new()
	caption.add_theme_font_override("font",FONT)
	caption.add_theme_font_size_override("font_size",18)
	caption.add_theme_color_override("font_color",INK)
	caption.text = "%d fixed  ·  %d added" % [fixed,v.seeds] if fixed else "%d added" % v.seeds
	caption.position = Vector2((fixed+v.seeds)*19+8,-4)
	marks.add_child(caption)

func active_target(id: String) -> bool:
	if post_mode:
		return id == mail_target()
	if not guide_marker.is_empty():
		return guide_marker == id
	if moving_lamp:
		return id in Village.SITES
	match v.stage:
		"sign": return id == "sign"
		"basket": return id in Village.BASKETS
		"seeds": return id in ["near_seeds","far_seeds","jar"]
		"hang": return id in Village.SITES
	return false

func listen():
	var words := detail.text.replace("+ ?"," plus blank").replace("+"," plus ").replace(" = "," equals ")
	if not app.speak(words):
		message = "No English voice found. You can read the words here."
		refresh()
		if not app.save_pending:
			feedback.text = message

func give_hint():
	if moving_lamp:
		return
	if Village.hint(v) or app.save_pending:
		app.save(false)
	refresh()

func return_seed():
	if not moving_lamp and Village.adjust(v, -1):
		message = "One seed returned."
		app.save(false)
		refresh()

func retry_save():
	app.save(false)
	refresh()

func toggle_move():
	cancel_walk()
	moving_lamp = not moving_lamp
	message = ""
	refresh()

func replay():
	if not moving_lamp and Village.replay(v,d.reading,d.math):
		cancel_walk()
		message = ""
		app.save(false)
		refresh()

func interact(id: String):
	if is_instance_valid(weather_panel):
		return
	if id == "marsh_ferry":
		app.open_marsh()
		return
	if id in mail_locations:
		use_mail(mail_locations[id])
		return
	if post_mode or not guide_marker.is_empty():
		post_mode = false
		guide_marker = ""
		refresh()
	if id in ["rain_bell","bench"]:
		open_weather(id)
		return
	if id == "rain_chime" and "chime" in d.rain.built:
		play_chime()
		return
	if id == "lily_raft" and "raft" in d.rain.built:
		sail_raft()
		return
	message = ""
	var changed := false
	var sound := 0
	var stage: String = v.stage
	if moving_lamp:
		if id in Village.SITES:
			changed = Village.relocate(v,id)
			moving_lamp = false
			message = "Lantern at the " + id.capitalize() + "."
	elif id == "sign":
		changed = Village.read_sign(v)
		if not changed:
			message = Village.CLUES[v.clue][0]
	elif id in Village.BASKETS:
		changed = Village.choose_basket(v,id)
		if stage == "basket":
			sound = 1 if v.stage == "seeds" else 2
			if v.stage == "seeds":
				message = "You found the jar!"
		elif stage == "sign":
			message = "Read the sign for your clue."
	elif id in ["near_seeds","far_seeds"]:
		changed = Village.adjust(v,1)
		if stage == "seeds" and not changed:
			message = "The jar is full. Return a seed or check the jar."
		elif stage in ["sign","basket"]:
			message = "Find the jar in one of the baskets first."
	elif id == "jar":
		changed = Village.check_jar(v)
		if stage == "seeds":
			sound = 1 if v.stage == "hang" else 2
			if v.stage == "hang":
				message = "The jar is ready to shine!"
	elif id in Village.SITES:
		var first_lantern: bool = v.lamp.is_empty()
		changed = Village.hang(v,id)
		if changed and first_lantern:
			message = "Lantern Pin unlocked in My Explorer!"
		sound = 3
		if stage in ["sign","basket","seeds"]:
			message = "Fill the jar before you hang the lantern."
	if changed:
		app.save(false)
		app.chime(sound)
	refresh()

func nearby() -> String:
	var closest := ""
	var limit := REACH
	for id in points:
		if not points[id].visible:
			continue
		var distance := minf(leader.position.distance_to(points[id].position),leader.position.distance_to(approaches[id]))
		if distance < limit:
			closest = id
			limit = distance
	return closest

func update_keyboard():
	var id := nearby()
	walk_help.text = app.walking_prompt()
	keyboard.text = "" if id == "" else app.landmark_prompt(target_name(id))

func walkable(p: Vector2) -> bool:
	return WalkGround.walkable(ground,p)

func nearest_ground(p: Vector2) -> Vector2:
	var distance := INF
	var nearest := leader.position
	for area in ground:
		var spot := p.clamp(area.position + Vector2.ONE, area.end - Vector2.ONE)
		if p.distance_squared_to(spot) < distance:
			nearest = spot
			distance = p.distance_squared_to(spot)
	return nearest

func clear_segment(a: Vector2, b: Vector2) -> bool:
	return WalkGround.segment(ground,a,b)

func path_to(p: Vector2, action := ""):
	cancel_walk()
	path = WalkGround.path(ground,corners,leader.position,nearest_ground(p))
	if not path.is_empty():
		path.remove_at(0)
		queued = action

func walk_to(id: String):
	path_to(approaches[id],id)

func cancel_walk():
	path.clear()
	queued = ""

func controller_scope() -> Node:
	return weather_panel if is_instance_valid(weather_panel) else self

func controller_walking() -> bool:
	return not (is_instance_valid(weather_panel))

func controller_interact():
	if controller_walking():
		stop_controller_path()
		var id := nearby()
		if id != "":
			interact(id)

func stop_controller_path():
	cancel_walk()

func cancel_input():
	app.navigation.reset_context()
	keys.clear()
	cancel_walk()

func _input(event):
	if is_instance_valid(weather_panel):
		return
	if event is InputEventKey:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if MOVE_KEYS.has(key):
			if event.pressed and not event.echo:
				app.navigation.use_keyboard()
			if event.pressed and event.is_echo():
				get_viewport().set_input_as_handled()
				return
			if event.pressed:
				keys[key] = MOVE_KEYS[key]
				cancel_walk()
			else:
				keys.erase(key)
			get_viewport().set_input_as_handled()
		elif key == KEY_E and event.pressed and not event.echo:
			app.navigation.use_keyboard()
			get_viewport().set_input_as_handled()
			cancel_walk()
			var id := nearby()
			if id != "":
				interact(id)

func walk_on_ground(event: InputEvent, surface: Control):
	if is_instance_valid(weather_panel):
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		path_to(surface.position + event.position)
		surface.accept_event()

func tick(delta: float):
	if leader == null or is_instance_valid(weather_panel):
		return
	var old := leader.position
	var axis: Vector2 = app.navigation.vector()
	for direction in keys.values():
		axis += direction
	var distance := SPEED * minf(delta,0.04)
	if axis != Vector2.ZERO:
		cancel_walk()
		var step := axis.normalized()*distance
		for offset in [step,Vector2(step.x,0),Vector2(0,step.y)]:
			if offset != Vector2.ZERO and clear_segment(old,old+offset):
				leader.position += offset
				break
	elif not path.is_empty():
		var goal := path[0]
		leader.position = old.move_toward(goal,distance)
		if leader.position.is_equal_approx(goal):
			path.remove_at(0)
			if path.is_empty() and not queued.is_empty():
				var action := queued
				queued = ""
				interact(action)
	if not is_inside_tree():
		return
	if old.x != leader.position.x:
		facing = 1 if leader.position.x > old.x else -1
	if explorer != null:
		explorer.animate(clock,old != leader.position,facing,d.motion)
		history.record(leader.position)
		var after: Vector2 = history.follow(delta)
		var previous := follower.position
		if walkable(after):
			follower.position = after
		draw_pet(follow_pet,previous,follower.position)
	else:
		draw_pet(leader_pet,old,leader.position)
	if d.motion and world.get_node("Weather/Gust").visible:
		world.get_node("Weather/Gust").position.x = 772+sin(clock*1.8)*5
	if old != leader.position and not is_instance_valid(weather_panel):
		check_stepping_light()
	update_keyboard()

func draw_pet(sprite: Sprite2D, before: Vector2, after: Vector2):
	if not is_equal_approx(before.x,after.x):
		sprite.flip_h = after.x < before.x
	sprite.position.y = -32.0
	if d.motion and not before.is_equal_approx(after):
		sprite.position.y -= absf(sin(clock*16))*5


func refresh_weather():
	var rain: Dictionary = d.rain
	var e: Dictionary = rain.encounter
	var wet := Rain.restored(rain)
	var gust: bool = not wet or e.get("stage","calm") != "calm"
	world.get_node("Weather/DryPool").visible = not wet
	world.get_node("Weather/WetPool").visible = wet
	world.get_node("Weather/Gust").visible = gust
	world.get_node("Weather/Calm").visible = not gust
	clapper.visible = e.get("stage","find") in ["drops","calm"]
	if gust:
		weather_cue.text = "Follow the little storm to the Rain Bell"
	else:
		weather_cue.text = "The little pool is full"
	points.rain_chime.visible = "chime" in rain.built
	points.lily_raft.visible = "raft" in rain.built
	for id in ["rain_chime","lily_raft"]:
		for widget in targets[id]:
			widget.visible = points[id].visible
	if rain.raft_friend >= 0:
		pennant.modulate = Color(RainPanel.FRIEND_COLORS[rain.raft_friend])

func foreground(id: String, hide_actors: bool):
	cancel_input()
	app.stop_speech()
	weather_opener = id
	for child in get_children():
		if child is Button:
			focus_modes[child] = child.focus_mode
			child.focus_mode = Control.FOCUS_NONE
	if hide_actors:
		world.get_node("Actors").hide()

func open_weather(id: String):
	foreground(id,true)
	weather_panel = RainPanel.new()
	add_child(weather_panel)
	weather_panel.open(self,"bell" if id == "rain_bell" else "bench")

func open_post(view: String, id := ""):
	var marker := str(Delivery.location(id).get("marker","mail_post"))
	foreground(marker,false)
	weather_panel = PostPanel.new()
	add_child(weather_panel)
	weather_panel.open(self,view,id)

func close_weather():
	if not is_instance_valid(weather_panel):
		return
	app.stop_speech()
	cancel_input()
	var old := weather_panel
	remove_child(old)
	old.queue_free()
	weather_panel = null
	for child in focus_modes:
		child.focus_mode = focus_modes[child]
	focus_modes.clear()
	world.get_node("Actors").show()
	refresh()
	var opener: Button = targets[weather_opener][0]
	if opener.visible:
		opener.grab_focus()
	else:
		get_node("MailReminder").grab_focus()

func dismiss() -> bool:
	if not is_instance_valid(weather_panel):
		return false
	close_weather()
	return true

func play_chime():
	var prop: Sprite2D = points.rain_chime.get_node("Prop")
	weather_cue.text = "The Rain Chime rings!"
	app.chime(5)
	if is_instance_valid(chime_tween):
		chime_tween.kill()
	prop.modulate = Color("#ffe3a8")
	if d.motion:
		chime_tween = create_tween()
		for angle in [0.22,-0.18,0.11,0.0]:
			chime_tween.tween_property(prop,"rotation",angle,0.15)
		chime_tween.parallel().tween_property(prop,"modulate",Color.WHITE,0.35)
	else:
		prop.rotation = 0
	refresh()

func sail_raft():
	var prop: Sprite2D = points.lily_raft.get_node("Prop")
	var shore := Vector2(35 if not raft_right else -33,-26)
	raft_right = not raft_right
	weather_cue.text = "The Lily Raft reached the %s shore." % ("right" if raft_right else "left")
	if is_instance_valid(weather_tween):
		weather_tween.kill()
	if d.motion:
		weather_tween = create_tween().set_parallel()
		weather_tween.tween_property(prop,"position",shore,0.78).set_trans(Tween.TRANS_SINE)
		weather_tween.tween_property(pennant,"position",shore,0.78).set_trans(Tween.TRANS_SINE)
	else:
		prop.position = shore
		pennant.position = shore
	refresh()


func target_name(id: String) -> String:
	return Delivery.location(mail_locations[id]).label if id in mail_locations else NAMES[id]

func mail_target() -> String:
	return Delivery.location(Delivery.next_place(d.post)).marker

func build_mail_hud():
	btn("Mail",565,19,135,39,toggle_post_mode,NAVY,20).name = "MailReminder"
	mail_caption = label("",126,656,626,36,24,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	mail_note = label("",126,696,636,56,21,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	var envelope := pic(PostPanel.ENVELOPE,50,666,59,57)
	var listen_mail := btn("Listen",807,660,123,48,mail_listen,PINE,21)
	listen_mail.name = "MailListen"
	var mail_hint := btn("Hint",943,660,103,48,mail_help,GOLD,21)
	mail_hint.name = "MailHint"
	mail_nav = btn("Go",1057,660,184,48,func(): walk_to(mail_target()),TEAL,21)
	mail_nav.name = "MailGo"
	var toggle := btn("Village tasks",807,719,203,48,toggle_post_mode,NAVY,20)
	toggle.name = "VillageTasks"
	var album := btn("Stamp book",1021,719,220,48,open_post.bind("stamps"),NAVY,20)
	album.name = "VillageStamps"
	mail_buttons.assign([envelope,mail_caption,mail_note,listen_mail,mail_hint,mail_nav,toggle,album])

func toggle_post_mode():
	post_mode = not post_mode
	guide_marker = ""
	cancel_input()
	app.stop_speech()
	refresh()

func update_mail_hud():
	for control in mail_buttons:
		control.visible = post_mode
	weather_cue.visible = not post_mode
	if not post_mode or mail_caption == null:
		return
	for control in lantern_labels:
		control.hide()
	var l: Dictionary = d.post.letter
	var stage: String = l.get("step","offer")
	mail_caption.text = "Firefly Post  ·  "+("Letter in hand" if Delivery.active(d.post) else "Village Post")
	mail_note.text = mail_message if not mail_message.is_empty() else Delivery.guide(d.post)
	get_node("MailHint").visible = stage in ["read","lights"]
	mail_nav.text = "Go to marker"

func mail_listen():
	var l: Dictionary = d.post.letter
	var words := Delivery.guide(d.post)
	if l.get("step") == "read":
		words = Delivery.clue(l.reading.id).text
	elif l.get("step") == "lights":
		words = Delivery.math_line(l.math).replace("+"," plus ").replace("?"," blank ").replace("="," equals ")
	if not app.speak(words):
		mail_message = "No English voice is available. Read the on-screen clue."
		update_mail_hud()

func mail_help():
	var l: Dictionary = d.post.letter
	var candidate: Dictionary = d.post.duplicate(true)
	if Delivery.hint(candidate) and not app.save_fields({"post":candidate}):
		open_post("walking",Delivery.next_place(d.post))
		weather_panel.write(candidate,"close","")
		return
	if l.get("step") == "read":
		mail_message = Delivery.clue(l.reading.id).hint
	elif l.get("step") == "lights":
		mail_message = "Count from %d fixed lights to %d lights in all." % [l.math.fixed,l.math.target]
	update_mail_hud()

func refresh_mail():
	var l: Dictionary = d.post.letter
	var route: Dictionary = Delivery.route(l.get("route",""))
	for id in mail_locations:
		var place: String = mail_locations[id]
		var home := Delivery.home(place)
		var open: bool = not home.is_empty() and home.stamp in d.post.stamps
		var on_route: bool = place in route.get("markers",[]) and l.get("step") in ["travel","lights"]
		points[id].visible = place == "post" or open or on_route or (not home.is_empty() and Delivery.active(d.post))
		for widget in targets[id]:
			widget.visible = points[id].visible
		if id in mail_flags:
			mail_flags[id].visible = open
		if place.begins_with("spark"):
			var passed: bool = on_route and route.markers.find(place) < l.route_progress
			points[id].get_node("Prop").modulate = Color.WHITE if passed else Color("#98aaac")
	mail_message = ""
	refresh()

func position_mail_party(place: String):
	position_party(Delivery.location(place).marker)

func position_party(id: String):
	if not approaches.has(id) or not walkable(approaches[id]):
		return
	cancel_input()
	leader.position = approaches[id]
	if follower != null:
		var behind := leader.position+Vector2(-43,0)
		follower.position = behind if clear_segment(behind,leader.position) else leader.position
		history.reset(leader.position,follower.position)
	update_keyboard()

func use_mail(place: String):
	post_mode = true
	guide_marker = ""
	mail_message = ""
	refresh()
	var l: Dictionary = d.post.letter
	var stage: String = l.get("step","offer")
	if place == "post":
		match stage:
			"offer","home": open_post("offer",place)
			"read","route","reply": open_post(stage,place)
			_: open_post("walking",place)
		return
	if place == Delivery.next_place(d.post):
		match stage:
			"travel":
				if Delivery.route(l.route).arrival == "walk":
					if leader.position.distance_to(approaches[mail_target()]) <= 24:
						step_on_mail_light(place)
					else:
						walk_to(mail_target())
				else:
					open_post("wake",place)
			"lights": open_post("lights",place)
			"deliver": open_post("deliver",place)
			"reply": open_post("reply",place)
		return
	if stage == "deliver" and not Delivery.home(place).is_empty():
		var candidate: Dictionary = d.post.duplicate(true)
		if Delivery.wrong_mailbox(candidate,place) and not app.save_fields({"post":candidate}):
			open_post("wrong",place)
			weather_panel.write(candidate,"wrong","KeepCarrying")
		else:
			open_post("wrong",place)
	elif "stamp" in Delivery.home(place) and Delivery.home(place).stamp in d.post.stamps and not Delivery.active(d.post):
		open_post("archive",place)
	else:
		mail_message = Delivery.guide(d.post)
		update_mail_hud()

func check_stepping_light():
	var l: Dictionary = d.post.letter
	if l.get("step") == "travel" and l.route == "spark":
		var place := Delivery.next_place(d.post)
		if leader.position.distance_to(approaches[mail_target()]) <= 20:
			step_on_mail_light(place)

func step_on_mail_light(place: String):
	var candidate: Dictionary = d.post.duplicate(true)
	if not Delivery.reach(candidate,place,"walk"):
		return
	if not app.save_fields({"post":candidate}):
		open_post("walking",place)
		weather_panel.write(candidate,"close","")
		return
	post_mode = true
	refresh_mail()
	app.chime(0)
