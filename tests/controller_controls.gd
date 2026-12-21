extends "res://tests/pickup_ui.gd"

const MARSH = preload("res://core/moonbridge.gd")
const POST = preload("res://core/delivery.gd")

func walk(id: String):
	await controller("Target_"+id)
	await wait_walk()

func start_and_rescue():
	await launch()
	check(app.route == "map" and root.gui_get_focus_owner() == named("PlayEntry"),"cold map focuses Play without starting")
	check(app.model.data.run.is_empty(),"cold focus has no side effect")
	for destination in ["FriendsEntry","GardenEntry","VillageEntry","MarshEntry","TrailsEntry","ParentsEntry","AdventuresEntry"]:
		var path := pad_path(named(destination))
		check(not path.is_empty() and path.size() <= 4,"four directional presses reach "+destination)
	await capture("map-fresh")
	await pad(JOY_BUTTON_DPAD_LEFT)
	check(root.gui_get_focus_owner() == named("GardenEntry"),"Play left reaches Garden")
	await pad(JOY_BUTTON_A)
	check(app.route == "garden","bottom button opens Garden")
	await pad(JOY_BUTTON_B)
	check(app.route == "map" and root.gui_get_focus_owner() == named("GardenEntry"),"Back restores map opener")
	await key(KEY_RIGHT)
	check(root.gui_get_focus_owner() == named("PlayEntry"),"keyboard resumes from controller focus")
	send_pad(JOY_BUTTON_A,true)
	await process_frame
	send_pad(JOY_BUTTON_A,true)
	await process_frame
	check(app.route == "quest" and app.model.data.run.step == 0 and app.model.data.run.misses.is_empty(),
		"held Confirm starts Clover without submitting an answer")
	send_pad(JOY_BUTTON_A,false)
	var q: Dictionary = app.model.question()
	var correct: int = q.options.find(q.answer)
	var wrong: int = (correct+1)%3
	await controller("RescueChoice%d" % wrong)
	check(named("RescueChoice%d" % wrong).disabled and root.gui_get_focus_owner() != named("RescueChoice%d" % wrong),
		"wrong answer yields visible enabled focus")
	await capture("disabled-choice")
	await controller("QuestHint")
	for i in 4:
		q = app.model.question()
		correct = q.options.find(q.answer)
		await controller("RescueChoice%d" % correct)
		await create_timer(0.95).timeout
	check(app.route == "meadow","controller completes four rescue questions")
	if app.route != "meadow":
		return
	var page = app.current
	var pos: Vector2 = page.pos
	await axis(JOY_AXIS_LEFT_X,0.14)
	for i in 5:
		await process_frame
	check(page.pos == pos,"small stick drift does not move the party")
	await axis(JOY_AXIS_LEFT_X,0.92)
	for i in 8:
		await process_frame
	check(page.pos.x > pos.x,"left stick steers smoothly")
	await axis(JOY_AXIS_LEFT_X,0.0)
	pos = page.pos
	for i in 5:
		await process_frame
	check(page.pos == pos,"release stops movement")
	await axis(JOY_AXIS_LEFT_Y,-0.88)
	Input.joy_connection_changed.emit(0,false)
	pos = page.pos
	for i in 5:
		await process_frame
	check(page.pos == pos,"disconnect clears held movement")
	for i in 3:
		var name := "MeadowMark%d" % i
		if named(name) != null:
			await controller(name)
			await wait_until_path(page)
	await create_timer(0.8).timeout
	check(app.route == "result" and app.model.data.stars == 7,"D-pad landmark approach collects the original stars")
	if app.route != "result":
		return
	await controller("PickGardenGift")
	await controller("GiftChoice1")
	app.store.slot = slot+"/missing/gift.json"
	await controller("ConfirmGift")
	check(app.route == "gift" and app.model.data.garden[0] == -1,"controller failed gift keeps previous choice")
	await capture("controller-gift-retry")
	app.store.slot = slot
	await controller("GardenRetry")
	check(app.route == "garden" and app.model.data.garden[0] == 1,"controller retries the gift exactly once")
	await pad(JOY_BUTTON_B)

func wait_until_path(page):
	var limit := Time.get_ticks_msec()+3500
	while app.current == page and page.destination != Vector2.ZERO and Time.get_ticks_msec() < limit:
		await process_frame

func party_and_trails():
	await controller("FriendsEntry")
	await controller("MyExplorer")
	await controller("hair_curls")
	await controller("Done")
	check(app.route == "friends" and app.model.data.appearance.hair == "curls","controller edits and saves wardrobe")
	await controller("FieldGuide")
	await controller("Story_0")
	check(app.route == "story" and app.story_id == 0,"controller opens Pip’s Field Guide story")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_B)
	check(app.route == "map" and root.gui_get_focus_owner() == named("FriendsEntry"),"Back unwinds Story, Guide and Friends")
	await controller("TrailsEntry")
	await controller("PipPractice")
	check(app.route == "focused_practice","controller starts practice")
	if app.route == "focused_practice":
		await controller("MoveOne")
		await controller("Hint")
		check(app.model.data.learning.practice.moved == 1 and app.model.data.learning.practice.hinted,"controller moves and hints one Pip item")
	await pad(JOY_BUTTON_B)
	for pair in [["NumberTrail",0],["WordTrail",1]]:
		await controller("TrailsEntry")
		await controller(pair[0])
		if app.route != "practice":
			return
		var page = app.current
		for i in 3:
			await controller("MeadowMark%d" % i)
			await wait_until_path(page)
		await create_timer(0.8).timeout
		check(app.route == "trail_win" and app.model.data.trails[pair[1]] == 1,"controller completes "+pair[0])
		await pad(JOY_BUTTON_B)

func village_and_marsh():
	await controller("VillageEntry")
	if app.route != "village":
		return
	await walk("mail_post")
	await steer_to("TakeLetter")
	send_pad(JOY_BUTTON_A,true)
	await process_frame
	send_pad(JOY_BUTTON_A,true)
	await process_frame
	check(app.model.data.post.letter.get("step") == "read","held Confirm stops at the address panel")
	send_pad(JOY_BUTTON_A,false)
	await controller("Address_acorn")
	await controller("Route_bloom")
	await walk("mail_flower")
	await controller("WakeFireflies")
	var letter: Dictionary = app.model.data.post.letter
	if letter.get("step") == "lights":
		for i in int(letter.math.target-letter.math.fixed):
			await controller("AddLight")
		await controller("CheckLights")
	await walk("mail_acorn")
	await controller("PostLetter")
	check(app.model.data.post.stamps == ["acorn_stamp"],"controller delivers and earns one stamp")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_B)
	await controller("MarshEntry")
	if app.route != "marsh":
		return
	await walk("workshop")
	var expected := MARSH.expected(app.model.data.marsh.round).duplicate()
	for note in expected:
		await walk(note)
	await walk("workshop")
	var active: Dictionary = app.model.data.marsh.round
	if active.step != "build":
		check(false,"controller reaches bridge construction")
		return
	var need := MARSH.remaining(active)
	var stock: Array = MARSH.layout(active).stock
	var fit: Array = MARSH.FLOW.combinations(stock,need).keys()[0]
	for length in fit:
		var pick := 0
		while stock[pick] != length or pick in app.model.data.marsh.round.pieces:
			pick += 1
		await controller("Plank%d" % pick)
	await controller("CheckBridge")
	await walk("concert")
	await controller("Lead_bell")
	check(app.model.data.marsh.concert == "bell" and app.model.data.marsh.awards == [MARSH.MEMENTO],"controller crosses the repaired bridge and chooses a show")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_B)
	check(app.route == "map" and root.gui_get_focus_owner() == named("MarshEntry"),"controller returns from marsh to its map opener")

func safe_reset():
	var before: Dictionary = app.model.data.duplicate(true)
	await controller("ParentsEntry")
	await controller("ResetProfile")
	if not is_instance_valid(app.current.dialog):
		check(false,"controller opens the reset confirmation")
		return
	await process_frame
	var dialog: ConfirmationDialog = app.current.dialog
	check(dialog.visible and dialog.gui_get_focus_owner() == dialog.get_cancel_button(),"reset confirmation focuses Cancel")
	for pressed in [true,false]:
		var input := InputEventJoypadButton.new()
		input.device = 0
		input.button_index = JOY_BUTTON_B
		input.pressed = pressed
		dialog.push_input(input,true)
	await process_frame
	check(not dialog.visible and app.model.data == before,"controller cancels reset without changing progress")

func run():
	prepare()
	slot = "user://pickup-controller-%d.json" % OS.get_process_id()
	await start_and_rescue()
	await party_and_trails()
	await village_and_marsh()
	await safe_reset()
	finish("Controller input")
