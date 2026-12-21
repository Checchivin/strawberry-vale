extends "res://ui/page.gd"

const WalkHistory = preload("res://core/walk_history.gd")
const SPOTS = [Vector2(402,435),Vector2(1020,342),Vector2(803,586)]
const KEYS = {KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN,
	KEY_A:Vector2.LEFT,KEY_D:Vector2.RIGHT,KEY_W:Vector2.UP,KEY_S:Vector2.DOWN}
var keys := {}
var pos := Vector2(193,553)
var destination := Vector2.ZERO
var runner: TextureRect
var shadow: Panel
var explorer: Node2D
var history: RefCounted
var follow_pos := Vector2.ZERO
var facing := 1
var animal_id := 0
var marks := {}
var sequence := []
var tally := 0
var message: Label
var score: Label
var done := false
var mode := -1
var last_miss := -1

func build():
	backdrop(true)
	mode = app.trail_mode if app.route == "practice" else -1
	if mode == -1:
		back()
		heading("Catch the stars")
		score = wallet()
		tally = d.run.caught.size()
		pet(d.run.id,1051,189,126,true)
	else:
		btn("Trails",25,24,166,58,app.go.bind("trails"),NAVY)
		heading("Number trail" if mode == 0 else "Word trail")
		sequence = model.trail(mode)
		box(343,108,594,87,NAVY,PALE)
		var words: String = "Count    "+"   ".join(sequence) if mode == 0 else "Spell    "+"".join(sequence)
		label(words,358,116,564,72,43,CREAM)
	var order := [0,1,2]
	if mode != -1:
		order.shuffle()
	for i in 3:
		if mode == -1 and i in d.run.caught:
			continue
		var p: Vector2 = SPOTS[order[i]]
		var tag: String = sequence[i] if mode != -1 else ""
		var b := btn(tag,p.x-47,p.y-47,94,94,walk.bind(p),GOLD if mode >= 0 else NAVY,45)
		b.name = "MeadowMark%d" % i
		b.accessibility_name = "Star" if mode == -1 else tag
		marks[i] = [p,b]
		if mode == -1:
			marks[i].append(icon("star",p.x-36,p.y-36,72))
	animal_id = model.leader() if mode == -1 else d.hero
	if d.play_mode == Explorer.EXPLORER:
		follow_pos = pos+Vector2(-88,0)
		history = WalkHistory.new()
		history.reset(pos,follow_pos)
		shadow = box(0,0,72,15,Color("#10233746"),Color.TRANSPARENT,9)
		runner = pet(animal_id,0,0,102)
		explorer = explorer_visual(pos,0.92)
	else:
		shadow = box(0,0,105,21,Color("#10233732"),Color.TRANSPARENT,10)
		runner = pet(animal_id,0,0,138)
		runner.pivot_offset = Vector2(69,69)
	box(183,694,914,75,NAVY,PALE)
	message = label("",193,701,894,60,25,CREAM)
	update_message()
	draw_player(false)
	get_window().focus_exited.connect(cancel_input)

func update_message():
	if mode == -1:
		var move_text: String = app.input_prompt("Stick to steer · D-pad for stars","Arrows or WASD to walk","Tap the stars")
		message.text = "%d / 3     %s" % [tally,move_text]
	elif tally < 3:
		message.text = "%d / 3     Find the %s    %s" % [tally, "number" if mode == 0 else "letter", sequence[tally]]

func walk(p: Vector2):
	destination = p.clamp(Vector2(85,330),Vector2(1195,620))

func controller_walking() -> bool:
	return not done

func cancel_input():
	keys.clear()
	destination = Vector2.ZERO
	app.navigation.reset_context()

func _input(e):
	if e is InputEventKey:
		var key: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if key in KEYS:
			if e.pressed and not e.echo:
				app.navigation.use_keyboard()
				keys[key] = KEYS[key]
			elif not e.pressed:
				keys.erase(key)
			get_viewport().set_input_as_handled()

func _unhandled_input(e):
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		walk(get_local_mouse_position())

func draw_player(walking: bool, delta := 0.0):
	if explorer != null:
		explorer.position = pos
		explorer.animate(clock,walking,facing,d.motion)
		history.record(pos)
		var before := follow_pos
		follow_pos = history.follow(delta)
		if not is_equal_approx(before.x, follow_pos.x):
			runner.flip_h = follow_pos.x < before.x
		runner.position = follow_pos-Vector2(51,92)
		shadow.position = follow_pos-Vector2(36,6)
		if d.motion and not follow_pos.is_equal_approx(before):
			runner.position.y -= absf(sin(clock*12))*6
		return
	runner.position = pos-Vector2(69,82)
	shadow.position = pos+Vector2(-53,35)
	if d.motion and walking:
		runner.position.y -= abs(sin(clock*12))*10
		runner.rotation = sin(clock*12)*0.05
	else:
		runner.rotation = 0

func tick(delta: float):
	if done or not is_instance_valid(runner):
		return
	var axis: Vector2 = app.navigation.vector()
	for direction in keys.values():
		axis += direction
	axis = axis.limit_length()
	var old := pos
	if axis != Vector2.ZERO:
		destination = Vector2.ZERO
		pos = (pos + axis * delta * 435).clamp(Vector2(85,330),Vector2(1195,620))
	elif destination != Vector2.ZERO:
		pos = pos.move_toward(destination,delta*465)
		if pos == destination:
			destination = Vector2.ZERO
	if old.x != pos.x:
		facing = 1 if pos.x > old.x else -1
		if explorer == null:
			runner.flip_h = facing < 0
	draw_player(pos != old,delta)
	if mode == -1:
		update_message()
	for i in marks.keys():
		if pos.distance_to(marks[i][0]) < 58:
			pickup(i)
			break

func pickup(i: int):
	if done or not marks.has(i):
		return
	if mode != -1 and sequence[i] != sequence[tally]:
		if last_miss != i:
			app.chime(2)
			last_miss = i
			message.text = "Look for    "+sequence[tally]+"    first."
		return
	if mode == -1:
		var first_clover: bool = d.run.id == 1 and d.wins[0] == 0
		if not model.collect(i):
			return
		if first_clover and d.wins[0] > 0:
			app.leaf_earned = true
	last_miss = -1
	for j in range(1,marks[i].size()):
		marks[i][j].queue_free()
	marks.erase(i)
	flash(pos.x,pos.y)
	app.chime(1)
	tally += 1
	if mode == -1:
		score.text = str(d.stars)
		app.save()
	update_message()
	if tally == 3:
		done = true
		if mode != -1:
			d.trails[mode] += 1
			app.save()
		message.text = "Clover is free! Leaf Badge unlocked." if mode == -1 and app.leaf_earned else "You did it!"
		get_tree().create_timer(0.7).timeout.connect(complete)

func complete():
	if is_inside_tree() and app.current == self:
		app.go("result" if mode == -1 else "trail_win")
