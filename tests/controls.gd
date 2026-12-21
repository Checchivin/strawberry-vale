extends SceneTree
# Exercise Godot input dispatch, controls, automatic transitions and coordinate transforms.
const Main = preload("res://main.tscn")
var app

func _init():
	call_deferred("run")

func click(p: Vector2):
	var motion := InputEventMouseMotion.new()
	motion.position = p
	root.push_input(motion,true)
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = p
		e.global_position = p
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		root.push_input(e,true)
	await process_frame

func expect_route(want: String) -> bool:
	if app.route == want:
		return true
	printerr("Expected ",want," but got ",app.route)
	quit(1)
	return false

func run():
	app = Main.instantiate()
	app.store.slot = "user://controls-"+str(OS.get_process_id())+".json"
	root.add_child(app)
	await process_frame
	await click(Vector2(941,724))
	if not expect_route("quest"): return
	for turn in 4:
		var q: Dictionary = app.model.question()
		var slot: int = q.options.find(q.answer)
		await click(Vector2(320+312*slot,605))
		await create_timer(1.05).timeout
		if not expect_route("quest" if turn<3 else "meadow"): return
	for spot in [Vector2(402,435),Vector2(1020,342),Vector2(803,586)]:
		await click(spot)
		await create_timer(2.05).timeout
	if not expect_route("result"): return
	await click(Vector2(751,657))
	if not expect_route("gift"): return
	await click(app.current.panel.get_node("GiftChoice0").get_global_rect().get_center())
	await click(app.current.panel.get_node("ConfirmGift").get_global_rect().get_center())
	if not expect_route("garden"): return
	await click(Vector2(102,49))
	if not expect_route("map"): return
	await click(Vector2(1042,52))
	if not expect_route("parents"): return
	var ok: bool = app.model.data.stars == 7 and app.model.data.garden[0] == 0
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(app.store.slot+suffix)
	app.player.stop()
	app.player.stream = null
	await create_timer(0.3).timeout
	print("Real UI input test passed." if ok else "Incorrect saved rewards.")
	quit(0 if ok else 1)
