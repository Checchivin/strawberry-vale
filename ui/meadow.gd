extends "res://ui/page.gd"

const SPOTS = [Vector2(402,435),Vector2(1020,342),Vector2(803,586)]
var pos := Vector2(193,553)
var destination := Vector2.ZERO
var runner: TextureRect
var shadow: Panel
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
		marks[i] = [p,b]
		if mode == -1:
			marks[i].append(icon("star",p.x-36,p.y-36,72))
	shadow = box(0,0,105,21,Color("#10233732"),Color.TRANSPARENT,10)
	runner = pet(model.leader(),0,0,138)
	runner.pivot_offset = Vector2(69,69)
	box(183,694,914,75,NAVY,PALE)
	message = label("",193,701,894,60,25,CREAM)
	update_message()
	draw_player(false)

func update_message():
	if mode == -1:
		message.text = "%d / 3     Tap the stars or use the arrow keys." % tally
	elif tally < 3:
		message.text = "%d / 3     Find the %s    %s" % [tally, "number" if mode == 0 else "letter", sequence[tally]]

func walk(p: Vector2):
	destination = p.clamp(Vector2(85,330),Vector2(1195,620))

func _unhandled_input(e):
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		walk(get_local_mouse_position())

func draw_player(walking: bool):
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
	var axis := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var old := pos
	if axis != Vector2.ZERO:
		destination = Vector2.ZERO
		pos = (pos + axis * delta * 435).clamp(Vector2(85,330),Vector2(1195,620))
	elif destination != Vector2.ZERO:
		pos = pos.move_toward(destination,delta*465)
		if pos == destination:
			destination = Vector2.ZERO
	if old.x != pos.x:
		runner.flip_h = pos.x < old.x
	draw_player(pos != old)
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
	if mode == -1 and not model.collect(i):
		return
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
		message.text = "You did it!"
		get_tree().create_timer(0.7).timeout.connect(complete)

func complete():
	if is_inside_tree() and app.current == self:
		app.go("result" if mode == -1 else "trail_win")
