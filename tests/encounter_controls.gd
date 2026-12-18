extends SceneTree
## Godot graphical runs accept an existing screenshot directory after --.

const Main = preload("res://main.tscn")
const Rain = preload("res://core/rain_bell.gd")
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
	var target: Node = app.current.weather_panel if is_instance_valid(app.current.weather_panel) else app.current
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
	await process_frame

func move_until(code: Key, stop: Callable):
	var limit := Time.get_ticks_msec()+5000
	send_key(code,true)
	while not stop.call() and Time.get_ticks_msec() < limit:
		await process_frame
	send_key(code,false)
	check(stop.call(),"keyboard reached rain bell approach")

func e() -> Dictionary:
	return app.model.data.rain.encounter

func complete_bell(keyboard: bool, fail_first: bool):
	var answer: String = Rain.clue(e().clue.id).answer
	var wrong: String = Rain.OBJECTS[(Rain.OBJECTS.find(answer)+1)%3]
	await act("Object_"+wrong,keyboard)
	await act("Hint",keyboard)
	check(e().misses == [wrong] and e().read_hint,"reading miss and Hint through real input")
	await act("Listen",keyboard)
	check("No English voice" in app.current.weather_panel.note,"visual clue works without narration")
	await capture("spell-"+str(keyboard))
	await act("Object_"+answer,keyboard)
	var needed: int = e().math.target-e().math.fixed
	for i in mini(needed+1,e().math.cap):
		await act("AddDrop",keyboard)
	if e().drops > needed:
		await act("Ring",keyboard)
		check(e().stage == "drops" and e().checked == needed+1,"overfill is retained for correction")
		await act("ReturnDrop",keyboard)
	await capture("drops-"+str(keyboard))
	if fail_first:
		app.store.slot = slot+"/missing/rain.json"
	await act("Ring",keyboard)
	if fail_first:
		check(app.model.data.rain.grants == 0 and e().stage == "drops" and not app.current.weather_panel.pending.is_empty(),"failed ring leaves old state and offers Retry")
		app.store.slot = slot
		await act("RetryWeather",keyboard)
	check(e().stage == "calm" and app.model.data.rain.grants > 0,"successful ring grants once")
	await capture("rain-"+str(keyboard))

func build_keepsake(id: String, keyboard: bool, fail_first: bool):
	if not panel_is("bench"):
		return
	await capture("bench-"+id)
	await act("Recipe_"+id,keyboard)
	if not panel_is("preview"):
		return
	await act("PlaceReed",keyboard)
	await act("CancelRecipe",keyboard)
	check(app.model.data.rain.built.is_empty() and Rain.pairs(app.model.data.rain) == 1,"cancel leaves ingredients banked")
	await act("Recipe_"+id,keyboard)
	check(app.current.weather_panel.placed.is_empty(),"cancel clears draft placements")
	await act("PlaceReed",keyboard)
	await act("PlaceBead",keyboard)
	await capture("preview-"+id)
	if fail_first:
		app.store.slot = slot+"/missing/craft.json"
	await act("Build",keyboard)
	if fail_first:
		check(app.model.data.rain.built.is_empty() and Rain.pairs(app.model.data.rain) == 1,"failed build neither spends nor places")
		app.store.slot = slot
		await act("RetryWeather",keyboard)
	check(app.model.data.rain.built == [id] and Rain.pairs(app.model.data.rain) == 0,"one permanent keepsake and a spent pair")
	check(app.store.read(slot).rain == app.model.data.rain,"committed craft restored from disk")

func keyboard_route():
	await launch()
	await act("PlayEntry",true)
	var question: Dictionary = app.model.question()
	var wrong: int = (question.options.find(question.answer)+1)%3
	await key(KEY_1+wrong)
	await act("QuestHint",true)
	var paused: Dictionary = app.model.data.run.duplicate(true)
	await key(KEY_ESCAPE)
	await act("VillageEntry",true)
	if app.route != "village":
		check(false,"village reached by keyboard")
		return
	var page = app.current
	await act("Target_bench",true)
	await wait_walk()
	if not panel_is("bench"):
		return
	await act("Recipe_chime",true)
	var build: Button = app.current.find_child("Build",true,false)
	check(build.disabled,"craft is unavailable before earning a pair")
	await key(KEY_ESCAPE)
	check(app.route == "village" and not is_instance_valid(page.weather_panel) and root.gui_get_focus_owner() == page.targets.bench[0],"Escape closes panel and restores the opener")
	await move_until(KEY_RIGHT,func(): return page.leader.position.x >= 733)
	await move_until(KEY_UP,func(): return page.leader.position.y <= 399)
	send_key(KEY_LEFT,true)
	await key(KEY_E)
	if not panel_is("bell"):
		send_key(KEY_LEFT,false)
		return
	var standing: Vector2 = page.leader.position
	await key(KEY_D)
	await click(Vector2(1160,750))
	await click(Vector2(1258,470))
	check(page.leader.position == standing and page.keys.is_empty() and page.path.is_empty() and page.queued == "","modal cancels held keys and blocks background input")
	await key(KEY_ESCAPE)
	check(page.leader.position == standing and root.gui_get_focus_owner() == page.targets.rain_bell[0],"no held move resumes on Escape")
	send_key(KEY_LEFT,false)
	await key(KEY_E)
	await act("Begin",true)
	check(e().helper == 0,"Pip starts on a fresh rescue profile")
	await act("Helpers",true)
	check(app.current.find_child("Choose1",true,false) == null,"locked helper offers a location clue")
	await capture("fresh-helpers")
	await act("HelperBack",true)
	await act("Action%d" % Rain.next_spot(e()),true)
	await key(KEY_ESCAPE)
	await key(KEY_E)
	await act("Begin",true)
	check(e().action.step == 1,"partial prints preserved when the bell closes")
	await act("Action%d" % Rain.next_spot(e()),true)
	await complete_bell(true,true)
	await act("VisitBench",true)
	await wait_walk()
	await build_keepsake("chime",true,true)
	await key(KEY_ESCAPE)
	await act("Target_rain_chime",true)
	await wait_walk()
	check(app.current.weather_cue.text == "The Rain Chime rings!" and app.player.stream == app.melodies[5],"original chime responds")
	await capture("restored-chime")
	await act("VillageMap",true)
	await act("PlayEntry",true)
	check(app.route == "quest" and app.model.question() == question and app.model.data.run == paused,"keyboard Map and Resume restore the exact rescue")
	await unload()

func pointer_route():
	var store := Store.new()
	store.slot = slot
	var fixture = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/godot-v5-rain.json"))
	var loaded := store.decode(fixture.profile)
	loaded.motion = false
	loaded.sound = false
	loaded.reading.mode = 2
	loaded.math.mode = 2
	check(store.store(loaded),"store migrated fixture for graphical pointer route")
	await launch()
	var older: Dictionary = app.model.data.duplicate(true)
	await act("VillageEntry",false)
	if app.route != "village":
		check(false,"village reached by pointer")
		return
	var page = app.current
	await act("Target_bridge",false)
	await wait_walk()
	check(page.leader.position.x > 980 and page.follower != null,"explorer and follower cross the bridge")
	await act("Target_rain_bell",false)
	await wait_walk()
	if not panel_is("bell"):
		return
	await act("Begin",false)
	await act("Helpers",false)
	await act("Choose2",false)
	var same: Array = [e().clue.duplicate(true),e().math.duplicate(true)]
	await act("Action%d" % Rain.mark(e()),false)
	await capture("ripple-channel")
	await act("VillageBack",false)
	await act("Target_rain_bell",false)
	await wait_walk()
	await act("Begin",false)
	check(e().helper == 2 and e().action.pos == Rain.mark(e()),"Ripple’s gate choice resumes")
	await act("Helpers",false)
	await act("Choose4",false)
	await act("Action%d" % Rain.mark(e()),false)
	await capture("luna-light")
	check([e().clue,e().math] == same and e().helper == 4,"Luna changes the action on the same frozen puzzle")
	await act("Symbol%d" % Rain.mark(e()),false)
	await complete_bell(false,false)
	check(not app.player.playing and not app.model.data.motion,"muted and reduced motion settings apply during the rain")
	await act("VisitBench",false)
	await wait_walk()
	await build_keepsake("raft",false,false)
	await key(KEY_ESCAPE)
	var first: Vector2 = page.points.lily_raft.get_node("Prop").position
	await act("Target_lily_raft",false)
	await wait_walk()
	check(page.raft_right and page.points.lily_raft.get_node("Prop").position != first,"raft changes shores with motion off")
	check(page.world.get_node("InteractionPoints/bridge/Light").visible,"original lantern remains visible")
	await capture("restored-raft")
	await act("VillageMap",false)
	await act("PlayEntry",false)
	check(app.route == "quest" and app.model.data.run == older.run and app.model.data.learning == older.learning and app.model.data.village == older.village,"pointer Map and Resume preserve all older activities")
	await unload()

func run():
	create_timer(85).timeout.connect(func():
		printerr("FAIL: encounter input test exceeded 85 seconds")
		quit(1)
	)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		output = args[0]
	for keyboard in [true,false]:
		root.size = Vector2i(1280,800) if keyboard else Vector2i(960,600)
		slot = "user://rain-input-%d-%s.json" % [OS.get_process_id(),str(keyboard)]
		if keyboard:
			await keyboard_route()
		else:
			await pointer_route()
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(slot+suffix):
				DirAccess.remove_absolute(slot+suffix)
	if not output.is_empty():
		await launch()
		app.speech_available = DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)
		if app.speak("Pip found a plant part on a twig. When he set it on the pool, it floated."):
			await create_timer(0.4).timeout
			var speaking := DisplayServer.tts_is_speaking()
			check(speaking,"native English narration starts")
			print("Native English narration started: ",speaking)
			app.stop_speech()
		else:
			print("Native English narration unavailable.")
		await unload()
	await create_timer(0.3).timeout
	print("Rain Bell real input: %d checks, %d failures." % [checks,failures])
	quit(1 if failures else 0)
