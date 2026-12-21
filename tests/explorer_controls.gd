extends SceneTree
## Use a graphical run with -- /absolute/output/folder to capture both sizes.

const Main = preload("res://main.tscn")
const Explorer = preload("res://core/explorer.gd")
const Village = preload("res://core/village.gd")

var app
var slot := "user://explorer-input-"+str(OS.get_process_id())+".json"
var checks := 0
var failures := 0
var captures := ""

func _initialize():
	call_deferred("run")

func check(condition: bool, description: String):
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ",description)

func start_game():
	app = Main.instantiate()
	app.store.slot = slot
	root.add_child(app)
	await process_frame

func restart():
	app.player.stop()
	app.player.stream = null
	root.remove_child(app)
	app.queue_free()
	await start_game()

func click(p: Vector2):
	var motion := InputEventMouseMotion.new()
	motion.position = p
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = p
		event.global_position = p
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
	await process_frame

func button(path: String):
	var control: Control = app.current.get_node_or_null(path)
	if control == null:
		control = app.current.find_child(path,true,false)
	if control == null or not control.is_visible_in_tree():
		check(false,"visible control " + path + " on " + app.route)
		return
	await click(control.get_global_rect().get_center())

func key_event(code: Key, down: bool):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	root.push_input(event,true)

func key(code: Key):
	key_event(code,true)
	key_event(code,false)
	await process_frame

func focused(path: String) -> bool:
	return root.gui_get_focus_owner() == app.current.get_node_or_null(path)

func capture(name: String):
	if captures.is_empty():
		return
	for size in [Vector2i(1280,800),Vector2i(960,600)]:
		root.size = size
		await create_timer(0.13).timeout
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		check(image.get_size() == size and image.save_png(captures.path_join("%d-%s.png" % [size.x,name])) == OK,
			"rendered " + name + " at " + str(size))

func wait_village(crossing := false):
	var safe := true
	var snapped := false
	var page = app.current
	var limit := Time.get_ticks_msec()+7000
	while not page.path.is_empty() and Time.get_ticks_msec() < limit:
		if page.follower != null:
			safe = safe and page.walkable(page.follower.position) and page.walkable(page.leader.position)
		if crossing and not snapped and page.leader.position.x > 900 and page.leader.position.x < 970:
			var destination: Vector2 = page.path[-1]
			page.cancel_walk()
			await capture("bridge")
			await click(destination)
			snapped = true
		await process_frame
	check(page.path.is_empty() and safe,"leader and follower stay on walkable ground and arrive")
	if crossing:
		check(snapped,"crossed the bridge corridor")

func village_object(id: String):
	await click(app.current.points[id].position)
	await wait_village()

func wait_transition(previous: Node):
	var end := Time.get_ticks_msec()+5000
	while app.current == previous and Time.get_ticks_msec() < end:
		await process_frame
	check(app.current != previous,"completion transition")

func catch_mark(id: int, completes := false):
	var page = app.current
	var previous: int = page.tally
	await click(page.marks[id][0])
	var end := Time.get_ticks_msec()+4800
	while app.current == page and page.tally == previous and Time.get_ticks_msec() < end:
		await process_frame
	check(page.tally == previous+1 or app.current != page,"actual movement collects the intended marker")
	if completes and app.current == page:
		await wait_transition(page)

func browse_and_edit():
	await button("FriendsEntry")
	check(app.route == "friends" and app.model.data.play_mode == Explorer.ANIMAL,"fresh map opens Friends in animal mode")
	await capture("friends-animal")
	await button("FieldGuide")
	await button("Story_1")
	check(app.route == "story" and app.current.select_button == null and app.model.data.hero == 0,
		"locked Clover story clue cannot select Clover")
	await capture("locked-guide")
	await key(KEY_ESCAPE)
	check(app.route == "guide" and focused("Story_1"),"Escape closes story and restores the opener")
	await key(KEY_ESCAPE)
	check(app.route == "friends" and focused("FieldGuide"),"Escape closes index and restores focus")
	await button("MyExplorer")
	check(focused("skin_tan"),"keyboard starts on the equipped skin tone")
	await key(KEY_TAB)
	check(focused("skin_brown"),"Tab follows the wardrobe choices in order")
	await key(KEY_SPACE)
	check(app.current.draft.skin == "brown","keyboard activates the focused wardrobe choice")
	await key(KEY_ESCAPE)
	check(app.route == "friends" and focused("MyExplorer") and app.model.data.appearance == Explorer.defaults(),
		"Escape discards the draft and restores focus")
	await button("MyExplorer")
	await button("hair_puffs")
	await button("skin_deep")
	await button("scarf_plum")
	await button("Cancel")
	check(app.model.data.appearance == Explorer.defaults(),"Cancel discards every previewed change")
	await button("MyExplorer")
	await button("hair_curls")
	await button("skin_brown")
	await button("coat_rain")
	await button("scarf_plum")
	await button("WalkPreview")
	await capture("wardrobe")
	app.model.data.motion = false
	# process_frame is emitted before the preview's _process updates the pose.
	await process_frame
	await process_frame
	check(app.current.preview.left_boot.position.y == -16 and app.current.preview.right_boot.position.y == -16,
		"motion off keeps the equipped preview planted")
	await capture("wardrobe-still")
	app.model.data.motion = true
	var real_path: String = app.store.slot
	app.store.slot = real_path+"/missing/save.json"
	await button("Done")
	check(app.route == "wardrobe" and app.current.done_button.text == "Retry"
		and app.current.draft.hair == "curls" and app.model.data.appearance == Explorer.defaults(),
		"failed Done retains a recoverable draft and the last saved outfit")
	app.store.slot = real_path
	await button("Done")
	check(app.route == "friends" and app.store.read(slot).appearance.hair == "curls","Retry saves the draft")
	await key(KEY_UP)
	check(focused("Mode_explorer"),"keyboard reaches the mode control")
	await key(KEY_SPACE)
	check(app.model.data.play_mode == Explorer.EXPLORER,"keyboard chooses explorer mode")
	await button("Take_0")
	check(app.model.data.hero == 0,"Pip is selected as the follower")
	await capture("friends-explorer")
	await key(KEY_ESCAPE)

func village_loop():
	await click(Vector2(1165,632))
	check(app.route == "village" and app.current.explorer != null and app.current.speaker == "Pip"
		and not app.current.world.get_node("Actors/Guide").visible,"Pip follows in the village and is the sole speaker")
	var page = app.current
	await click(Vector2(1172,428))
	await wait_village(true)
	check(page.leader.position.x > 1100 and page.v.stage == "sign" and page.queued.is_empty(),
		"crossing with the follower triggers no queued action")
	var before: Vector2 = page.leader.position
	key_event(KEY_A,true)
	await create_timer(0.24).timeout
	key_event(KEY_A,false)
	check(page.leader.position.x < before.x-25 and page.walkable(page.follower.position),
		"keyboard walking moves the explorer while the follower stays on the path")
	await click(page.points.sign.position)
	check(page.queued == "sign","pointer queues a real object while the follower is present")
	await click(Vector2(1172,354))
	await wait_village()
	check(page.v.stage == "sign" and page.queued.is_empty(),"a new destination cancels the object queue for both actors")
	await click(Vector2(773,572))
	await wait_village()
	check(page.leader.position.x < 810,"follower retraces bridge bends on a return trip")
	await village_object("sign")
	await village_object(Village.CLUES[page.v.clue][2])
	for i in page.v.math.target:
		await village_object("near_seeds")
	await village_object("jar")
	await village_object("bridge")
	check(page.v.lamp == "bridge" and Explorer.unlocked("lantern",app.model.data)
		and "Lantern Pin" in page.feedback.text,"first lamp unlocks the pin and acknowledges it")
	await key(KEY_ESCAPE)
	await button("FriendsEntry")
	await button("Mode_animal")
	check(app.model.data.play_mode == Explorer.ANIMAL,"switch back to the selected animal")
	await key(KEY_ESCAPE)
	await click(Vector2(1165,632))
	check(app.current.explorer == null and app.current.follower == null and app.current.v.lamp == "bridge",
		"reentry in animal mode has no stale follower and the lamp still glows")
	await capture("village-animal")
	await key(KEY_ESCAPE)
	await button("FriendsEntry")
	await button("Mode_explorer")
	await key(KEY_ESCAPE)

func rescue():
	await click(Vector2(942,728))
	var q: Dictionary = app.current.q
	var wrong: int = (q.options.find(q.answer)+1)%3
	await click(Vector2(320+312*wrong,605))
	await click(Vector2(1012,708))
	var run_snapshot: Dictionary = app.model.data.run.duplicate(true)
	check(run_snapshot.hinted and run_snapshot.wrong and run_snapshot.misses == [wrong],"pause after a real miss and Hint")
	await key(KEY_ESCAPE)
	await button("FriendsEntry")
	await button("MyExplorer")
	await button("accessory_lantern")
	await button("Done")
	await button("Story_0")
	var before: Dictionary = app.model.data.duplicate(true)
	await button("Listen")
	await button("Stop")
	check(app.model.data == before and app.model.question() == q,"guide narration and browsing are read-only")
	await capture("unlocked-guide")
	await restart()
	await click(Vector2(942,728))
	check(app.route == "quest" and app.current.q == q and app.model.data.run == run_snapshot
		and app.model.data.appearance.accessory == "lantern","restart restores the outfit and exact pending question")
	for i in 4:
		var page = app.current
		var choice: int = page.q.options.find(page.q.answer)
		await click(Vector2(320+312*choice,605))
		await wait_transition(page)
	check(app.route == "meadow" and app.current.explorer != null and app.current.animal_id == 0,"explorer and Pip enter the rescue meadow")
	var meadow = app.current
	meadow.history.reset(meadow.pos,meadow.marks[0][0])
	meadow.follow_pos = meadow.marks[0][0]
	meadow.tick(0.0)
	check(meadow.tally == 0 and meadow.follow_pos.distance_to(meadow.marks[0][0]) < 1.0,
		"follower alone cannot pick up a star")
	await catch_mark(0)
	await capture("meadow")
	await key(KEY_ESCAPE)
	await restart()
	await click(Vector2(942,728))
	check(app.route == "meadow" and app.current.tally == 1 and not app.current.marks.has(0),
		"restart preserves the partially collected meadow")
	await catch_mark(1)
	await catch_mark(2,true)
	check(app.route == "result" and app.model.data.stars == 7 and app.leaf_earned
		and Explorer.unlocked("leaf",app.model.data),"Clover rescue gives seven stars and the Leaf Badge")
	await button("RescueStory")
	check(app.route == "story" and app.story_id == 1 and app.current.select_button != null,"Clover’s story is discoverable at the rescue result")
	await capture("clover-story")
	await button("SelectFriend")
	check(app.model.data.hero == 1,"Take Clover chooses her explicitly")
	await key(KEY_ESCAPE)
	check(app.route == "result" and focused("RescueStory"),"Escape returns to the rescue result")
	await click(Vector2(836,668))
	check(app.route == "gift","gift flow remains available")
	await button("GiftChoice0")
	await button("ConfirmGift")
	check(app.route == "garden" and app.model.data.garden[0] == 0,"choose Clover’s original gift")
	await key(KEY_ESCAPE)
	await button("FriendsEntry")
	await button("MyExplorer")
	await button("accessory_leaf")
	await button("Done")
	check(app.model.data.appearance.accessory == "leaf","equip Clover’s Leaf Badge")
	await key(KEY_ESCAPE)
	await click(Vector2(622,546))
	check(app.route == "quest" and app.model.leader() == 0 and app.model.data.hero == 1,"replaying Clover’s rescue uses the Pip fallback")
	await key(KEY_ESCAPE)

func trails():
	var paused: Dictionary = app.model.data.run.duplicate(true)
	for i in 2:
		await click(Vector2(1165,725))
		await click(Vector2(429+424*i,411))
		check(app.route == "practice" and app.current.explorer != null and app.current.animal_id == 1,"selected Clover follows in free practice")
		for mark in 3:
			await catch_mark(mark,mark == 2)
		check(app.route == "trail_win" and app.model.data.trails[i] == 1 and app.model.data.run == paused,
			"trail completes without changing the paused rescue")
		await key(KEY_ESCAPE)

func run():
	create_timer(110.0).timeout.connect(func():
		printerr("Explorer input suite timed out.")
		quit(1))
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		captures = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1280,800)
	await start_game()
	await browse_and_edit()
	await village_loop()
	root.size = Vector2i(960,600)
	await process_frame
	await rescue()
	await trails()
	app.player.stop()
	app.player.stream = null
	app.queue_free()
	for suffix in ["",".tmp",".bak"]:
		var file: String = slot+suffix
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	await create_timer(0.3).timeout
	print("Explorer real input: ",checks," checks, ",failures," failures.")
	quit(1 if failures else 0)
