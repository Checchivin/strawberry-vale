extends SceneTree
## Godot graphical runs accept an existing screenshot directory after --.

const Main = preload("res://main.tscn")
const Rain = preload("res://core/rain_bell.gd")
const POST = preload("res://core/delivery.gd")
const Store = preload("res://core/save_store.gd")
var app
var slot := ""
var checks := 0
var failures := 0
var output := ""

func _initialize():
	call_deferred("run")

func check(passed: bool, description: String):
	checks += 1
	if not passed:
		failures += 1
		printerr("FAIL: ",description)

func launch():
	app = Main.instantiate()
	app.store.slot = slot
	app.model.rng.seed = 9319
	root.add_child(app)
	app.speech_available = false
	await process_frame

func unload():
	app.player.stop()
	app.player.stream = null
	root.remove_child(app)
	app.queue_free()
	await process_frame

func send_key(code: Key, down: bool):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	root.push_input(event,true)

func key(code: Key):
	send_key(code,true)
	send_key(code,false)
	await process_frame

func click(at: Vector2):
	var motion := InputEventMouseMotion.new()
	motion.position = at
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
	await process_frame

func act(path: String, keyboard: bool) -> bool:
	var b: Button = app.current.find_child(path,true,false)
	if b == null or not b.is_visible_in_tree() or b.disabled:
		check(false,"visible enabled "+path+" on "+app.route)
		return false
	if not keyboard:
		await click(b.get_global_rect().get_center())
		return true
	for i in 40:
		if root.gui_get_focus_owner() == b:
			await key(KEY_ENTER)
			return true
		await key(KEY_TAB)
	check(false,"Tab reaches "+path)
	return false

func panel_is(want: String) -> bool:
	var ok: bool = app.route == "village" and is_instance_valid(app.current.weather_panel) and app.current.weather_panel.screen == want
	check(ok,"foreground "+want)
	return ok

func wait_walk():
	var page = app.current
	var safe := true
	var limit := Time.get_ticks_msec()+8000
	while not page.path.is_empty() and Time.get_ticks_msec() < limit:
		safe = safe and page.walkable(page.leader.position)
		if page.follower != null:
			safe = safe and page.walkable(page.follower.position)
		await process_frame
	check(page.path.is_empty() and safe,"safe walk and follower along the route")

func inspect(node: Node):
	for child in node.get_children():
		if child is Control and child.is_visible_in_tree() and child.has_meta("planned"):
			var measured: Vector2 = child.get_combined_minimum_size()
			var intended: Vector2 = child.get_meta("planned")+Vector2.ONE
			check(measured.x <= intended.x and measured.y <= intended.y,"fits "+str(child.get("text"))+" "+str(measured)+" within "+str(intended))
		inspect(child)

func capture(name: String):
	var target: Node = app.current
	if app.route == "village" and is_instance_valid(app.current.weather_panel):
		target = app.current.weather_panel
	inspect(target)
	if output.is_empty():
		return
	var before := root.size
	for size in [Vector2i(1280,800),Vector2i(960,600)]:
		root.size = size
		await create_timer(0.13).timeout
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		check(image.get_size() == size and image.save_png(output.path_join("%d-%s.png" % [size.x,name])) == OK,"rendered "+name+" at "+str(size))
	root.size = before
	await create_timer(0.16).timeout

func letter() -> Dictionary:
	return app.model.data.post.letter

func journal_to_post(keyboard: bool):
	var map: Node = app.current
	for first in ["AdventuresEntry","VillageEntry","TrailsEntry","PlayEntry"]:
		for second in ["AdventuresEntry","VillageEntry","TrailsEntry","PlayEntry"]:
			if first < second:
				check(not map.get_node(first).get_rect().intersects(map.get_node(second).get_rect()),"distinct map controls "+first+" and "+second)
	await capture("map-"+str(keyboard))
	await act("AdventuresEntry",keyboard)
	if app.route != "adventures":
		check(false,"My Adventures from the map")
		return
	if app.journal_region != "pebblebrook":
		await act("VillageTab",keyboard)
	await capture("journal-"+str(keyboard))
	await act("Guide_mail",keyboard)
	if app.route != "village":
		check(false,"journal selects the village")
		return
	var page = app.current
	check(page.path.is_empty() and page.guide_marker == "mail_post" and app.model.data.post.letter.is_empty(),"journal highlights the post without walking or accepting")
	await act("Target_mail_post",keyboard)
	await wait_walk()

func address(keyboard: bool):
	if not panel_is("offer"):
		return
	await act("TakeLetter",keyboard)
	if not panel_is("read"):
		return
	await act("Address_feather",keyboard)
	await act("HintPost",keyboard)
	await act("ListenPost",keyboard)
	check(letter().misses == ["feather"] and letter().read_hint and "No English voice" in app.current.weather_panel.note,"wrong address, hint and no-voice fallback")
	await capture("address-"+str(keyboard))

func walk_to(id: String, keyboard: bool):
	await act("Target_mail_"+id,keyboard)
	await wait_walk()

func fill_lights(keyboard: bool):
	if not panel_is("lights"):
		return
	await act("HintPost",keyboard)
	var needed: int = letter().math.target-letter().math.fixed
	for i in needed+1:
		await act("AddLight",keyboard)
	await act("CheckLights",keyboard)
	check(letter().step == "lights" and letter().checked == needed+1 and letter().math_hint,"overfill can be corrected after helpful counting advice")
	await capture("extra-light-"+str(keyboard))
	await act("ReturnLight",keyboard)
	await act("CheckLights",keyboard)
	check(letter().step == "deliver" and not is_instance_valid(app.current.weather_panel),"correcting one firefly lights the path")

func geometry():
	var page = app.current
	for id in page.mail_locations:
		var mail: Rect2 = page.targets[id][0].get_rect()
		for older in page.targets:
			if older not in page.mail_locations:
				check(not mail.intersects(page.targets[older][0].get_rect()),"mail hit area stays separate from "+older)

func keyboard_route():
	await launch()
	await act("PlayEntry",true)
	var question: Dictionary = app.model.question()
	await act("QuestHint",true)
	var rescue: Dictionary = app.model.data.run.duplicate(true)
	await key(KEY_ESCAPE)
	await journal_to_post(true)
	geometry()
	await address(true)
	var paused: Dictionary = letter().duplicate(true)
	var page = app.current
	var standing: Vector2 = page.leader.position
	send_key(KEY_D,true)
	await process_frame
	await key(KEY_E)
	check(page.leader.position == standing and page.path.is_empty() and page.keys.is_empty(),"foreground cancels movement and blocks E")
	await key(KEY_ESCAPE)
	send_key(KEY_D,false)
	check(root.gui_get_focus_owner() == page.targets.mail_post[0],"Escape restores village focus")
	await act("VillageMap",true)
	await unload()
	await launch()
	await act("AdventuresEntry",true)
	await act("VillageTab",true)
	await act("Guide_mail",true)
	check(letter() == paused and app.current.leader.position == app.current.approaches.mail_post,"reopened address has the same choices and safe spawn")
	await walk_to("post",true)
	await act("Address_acorn",true)
	await act("Route_spark",true)
	check(letter().route == "spark" and letter().route_progress == 0,"stepping route selected from the journal path")
	await capture("stepping-route")
	await walk_to("spark_one",true)
	check(letter().route_progress == 1 and letter().anchor == "spark_one","leader walking lights first stone")
	page = app.current
	var first_position: Vector2 = page.leader.position
	var limit := Time.get_ticks_msec()+2200
	send_key(KEY_S,true)
	while page.leader.position.y < first_position.y+25 and Time.get_ticks_msec() < limit:
		await process_frame
	send_key(KEY_S,false)
	check(page.leader.position.y > first_position.y and page.walkable(page.leader.position),
		"WASD moves south between stepping lights from %s to %s" % [first_position,page.leader.position])
	await walk_to("spark_two",true)
	check(letter().step == "lights","keyboard approach reaches the second stone")
	if not is_instance_valid(page.weather_panel):
		await key(KEY_E)
	await fill_lights(true)
	await walk_to("acorn",true)
	if not panel_is("deliver"):
		await unload()
		return
	app.store.slot = slot+"/missing/delivery.json"
	await act("PostLetter",true)
	check(letter().step == "deliver" and app.model.data.post.stamps.is_empty() and app.current.weather_panel.pending.size() > 0,"failed write leaves a retryable delivery without a stamp")
	app.store.slot = slot
	await act("RetryPost",true)
	if not panel_is("reply"):
		await unload()
		return
	check(app.model.data.post.stamps == ["acorn_stamp"],"retry posts exactly one letter and stamp")
	await capture("reply")
	await act("ReturnToPost",true)
	check(letter().step == "home" and app.current.leader.position == app.current.approaches.mail_post,"return safely to the Village Post")
	await act("StampBook",true)
	await capture("stamp-book")
	await act("PostMap",true)
	await act("PlayEntry",true)
	check(app.model.question() == question and app.model.data.run == rescue,"Resume restores the original hinted rescue")
	await unload()
	await launch()
	await act("VillageEntry",true)
	check(app.current.mail_flags.mail_acorn.visible and app.model.data.post.stamps == ["acorn_stamp"],"mailbox flag and stamp survive restart")
	await capture("delivered-village")
	await unload()

func pointer_route():
	var store := Store.new()
	store.slot = slot
	var fixture = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/godot-v6-post.json"))
	var data := store.decode(fixture.profile)
	data.motion = false
	data.sound = false
	data.hero = 0
	data.math.mode = 2
	data.reading.mode = 2
	Rain.craft(data.rain,"chime",0)
	check(store.store(data),"prepare explorer and both keepsakes")
	await launch()
	await journal_to_post(false)
	await address(false)
	var page = app.current
	var at: Vector2 = page.leader.position
	await click(Vector2(1184,400))
	check(page.leader.position == at and page.path.is_empty(),"pointer on the world cannot pass through the address sheet")
	await act("Address_acorn",false)
	await capture("route-choice")
	await act("Route_bloom",false)
	check(letter().route == "bloom","flower route selected")
	await act("Target_rain_bell",false)
	await wait_walk()
	check(is_instance_valid(page.weather_panel) and page.weather_panel.screen == "bell","mail highlight leaves bell input available")
	await key(KEY_ESCAPE)
	await act("Target_bench",false)
	await wait_walk()
	check(is_instance_valid(page.weather_panel) and page.weather_panel.screen == "bench","mail highlight leaves bench input available")
	await key(KEY_ESCAPE)
	await walk_to("flower",false)
	if not panel_is("wake"):
		await unload()
		return
	await capture("flower-route")
	await act("WakeFireflies",false)
	await fill_lights(false)
	await walk_to("feather",false)
	page = app.current
	if not panel_is("wrong"):
		await unload()
		return
	check(letter().step == "deliver" and letter().wrong_box == "feather" and page.follower != null and page.explorer != null and page.leader.position.x > 982,"wrong mailbox blocks delivery after a safe explorer bridge crossing")
	await capture("wrong-mailbox")
	await act("KeepCarrying",false)
	await walk_to("acorn",false)
	await act("PostLetter",false)
	if not panel_is("reply"):
		await unload()
		return
	await act("ReturnToPost",false)
	await key(KEY_ESCAPE)
	check(page.mail_flags.mail_acorn.visible and page.points.rain_chime.visible and page.points.lily_raft.visible,"new flag and both weather keepsakes remain visible")
	check(not app.player.playing and not app.model.data.motion and app.model.data.village == data.village,"sound, motion and original jar are preserved")
	await capture("upgraded-village")
	await act("VillageMap",false)
	await act("PlayEntry",false)
	check(app.model.data.run == data.run and app.model.data.rain == data.rain and app.model.data.learning == data.learning,"earlier rescue, Rain Bell and practice remain exact")
	await unload()

func run():
	create_timer(115).timeout.connect(func():
		printerr("FAIL: delivery input test timed out")
		quit(1))
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		output = args[0]
	for keyboard in [true,false]:
		root.size = Vector2i(1280,800) if keyboard else Vector2i(960,600)
		slot = "user://post-input-%d-%s.json" % [OS.get_process_id(),str(keyboard)]
		if keyboard:
			await keyboard_route()
		else:
			await pointer_route()
		if is_instance_valid(app) and app.is_inside_tree():
			await unload()
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(slot+suffix):
				DirAccess.remove_absolute(slot+suffix)
	await create_timer(0.25).timeout
	print("Firefly Post real input: %d checks, %d failures." % [checks,failures])
	quit(1 if failures else 0)
