extends SceneTree

const MAIN = preload("res://main.tscn")
const A = preload("res://core/adventure.gd")
const STORE = preload("res://core/save_store.gd")
const PICNIC = preload("res://core/picnic.gd")
const NOTES = preload("res://core/adventure_notes.gd")
const LEARNING = preload("res://core/learning.gd")
const DIRECTIONS = {JOY_BUTTON_DPAD_LEFT:Vector2.LEFT,JOY_BUTTON_DPAD_RIGHT:Vector2.RIGHT,
	JOY_BUTTON_DPAD_UP:Vector2.UP,JOY_BUTTON_DPAD_DOWN:Vector2.DOWN}

class CountingStore extends "res://core/save_store.gd":
	var writes := 0

	func store(d: Dictionary,target := "") -> bool:
		writes += 1
		return super.store(d,target)

var app
var slot := ""
var output := ""
var checks := 0
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, reason: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",reason)

func prepare():
	Engine.time_scale = 2.2
	Engine.max_fps = 90
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		output = args[0]
	create_timer(110,true,false,true).timeout.connect(func(): printerr("Pick Up and Play suite timed out."); quit(1))

func launch(data: Dictionary = {}):
	if is_instance_valid(app):
		root.remove_child(app)
		app.queue_free()
		await process_frame
	app = MAIN.instantiate()
	app.store = CountingStore.new()
	app.store.slot = slot
	if not data.is_empty():
		check(app.store.store(data),"seed synthetic profile in test slot")
	root.add_child(app)
	app.store.writes = 0
	app.speech_available = false
	await process_frame

func send_key(code: Key, down: bool, repeat := false):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	event.echo = repeat
	root.push_input(event,true)

func key(code: Key):
	send_key(code,true)
	send_key(code,false)
	await process_frame

func send_pad(code: JoyButton, down: bool):
	var event := InputEventJoypadButton.new()
	event.button_index = code
	event.device = 0
	event.pressed = down
	root.push_input(event,true)

func pad(code: JoyButton):
	send_pad(code,true)
	send_pad(code,false)
	await process_frame

func axis(which: JoyAxis,value: float):
	var event := InputEventJoypadMotion.new()
	event.device = 0
	event.axis = which
	event.axis_value = value
	root.push_input(event,true)
	await process_frame

func click_at(at: Vector2):
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = at
		e.global_position = at
		e.pressed = down
		e.button_index = MOUSE_BUTTON_LEFT
		root.push_input(e,true)
	await process_frame

func named(id: String) -> Button:
	return app.current.find_child(id,true,false) as Button

func available(id: String) -> Button:
	var button := named(id)
	check(button != null and button.is_visible_in_tree() and not button.disabled,"enabled "+id+" on "+app.route)
	return button if button != null and button.is_visible_in_tree() and not button.disabled else null

func point(id: String):
	var button := available(id)
	if button != null:
		await click_at(button.get_global_rect().get_center())

func tab_to(id: String):
	var b := available(id)
	if b == null:
		return
	for i in 55:
		if root.gui_get_focus_owner() == b:
			return
		await key(KEY_TAB)
	check(false,"Tab reaches "+id)

func keyboard(id: String):
	await tab_to(id)
	if root.gui_get_focus_owner() == named(id):
		await key(KEY_ENTER)

# Query navigation geometry for a candidate route, then send each step as a real
# joypad event and verify focus before sending Confirm.
func pad_path(target: Button) -> Array:
	var source: Button = root.gui_get_focus_owner() as Button
	if target == null or source == null:
		return []
	var queue := [[source,[]]]
	var seen := {source:true}
	while not queue.is_empty():
		var item: Array = queue.pop_front()
		if item[0] == target:
			return item[1]
		for code in DIRECTIONS:
			var next: Button = app.navigation.neighbor(item[0],DIRECTIONS[code])
			if next != null and next not in seen:
				seen[next] = true
				queue.append([next,item[1]+[code]])
	return []

func steer_to(id: String):
	var b := available(id)
	if b == null:
		return
	if root.gui_get_focus_owner() == null:
		await pad(JOY_BUTTON_DPAD_RIGHT)
	for direction in pad_path(b):
		await pad(direction)
	check(root.gui_get_focus_owner() == b,"D-pad reaches "+id)

func controller(id: String):
	await steer_to(id)
	if root.gui_get_focus_owner() == named(id):
		await pad(JOY_BUTTON_A)

func wait_walk():
	var page = app.current
	var until := Time.get_ticks_msec()+6000
	while is_instance_valid(page) and page.is_inside_tree() and not page.path.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	check(not is_instance_valid(page) or not page.is_inside_tree() or page.path.is_empty(),"approach finished")

func inspect(node: Node):
	for child in node.get_children():
		if child is Control and child.is_visible_in_tree() and child.has_meta("planned"):
			var bounds: Vector2 = child.get_combined_minimum_size()
			var planned: Vector2 = child.get_meta("planned")+Vector2.ONE
			check(bounds.x <= planned.x and bounds.y <= planned.y,
				"bounds for "+str(child.get("text"))+" "+str(bounds)+" in "+str(planned))
		inspect(child)

func capture(id: String):
	inspect(app.current)
	if output.is_empty():
		return
	var size := root.size
	for frame in 4:
		await process_frame
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	check(image.get_size() == size and image.save_png(output.path_join("%d-%s.png" % [size.x,id])) == OK,"capture "+id+" "+str(size))

func finish(title: String):
	if is_instance_valid(app):
		app.player.stop()
		app.player.stream = null
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+suffix):
			DirAccess.remove_absolute(slot+suffix)
	print("%s: %d checks, %d failures." % [title,checks,failures])
	quit(1 if failures else 0)
