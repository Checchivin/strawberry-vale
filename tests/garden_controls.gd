extends SceneTree
## Optional screenshot directory after --, as in marsh_controls.gd.

const Main = preload("res://main.tscn")
const Adventure = preload("res://core/adventure.gd")
const Store = preload("res://core/save_store.gd")
const Picnic = preload("res://core/picnic.gd")
const Ground = preload("res://core/walk_ground.gd")
const Post = preload("res://core/delivery.gd")

var app
var slot := ""
var output := ""
var failures := 0
const Setup = preload("res://tests/marsh_setup.gd")

var checks := 0
var keyboard := true

func _initialize():
	call_deferred("run")

func check(ok: bool, description: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",description)

func launch():
	app = Main.instantiate()
	app.store.slot = slot
	root.add_child(app)
	app.speech_available = false
	await process_frame

func unload():
	app.player.stop()
	app.player.stream = null
	root.remove_child(app)
	app.queue_free()
	await process_frame

func press(code: Key, down: bool, echo := false):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	event.echo = echo
	root.push_input(event,true)

func key(code: Key):
	press(code,true)
	press(code,false)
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

func act(name: String) -> bool:
	var button: Button = app.current.find_child(name,true,false)
	if button == null or not button.is_visible_in_tree() or button.disabled:
		check(false,"available "+name+" on "+app.route)
		return false
	if not keyboard:
		await click(button.get_global_rect().get_center())
		return true
	for i in 38:
		if root.gui_get_focus_owner() == button:
			await key(KEY_ENTER)
			return true
		await key(KEY_TAB)
	check(false,"Tab reaches "+name)
	return false

func inspect(node: Node):
	for child in node.get_children():
		if child is Control and child.is_visible_in_tree() and child.has_meta("planned"):
			var need: Vector2 = child.get_combined_minimum_size()
			var planned: Vector2 = child.get_meta("planned")+Vector2.ONE
			check(need.x <= planned.x and need.y <= planned.y,"fits %s %s in %s" % [child.get("text"),need,planned])
		inspect(child)

func capture(name: String):
	inspect(app.current)
	if output.is_empty():
		return
	var before := root.size
	for size in [Vector2i(1280,800),Vector2i(960,600)]:
		root.size = size
		await create_timer(0.16,true,false,true).timeout
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		check(frame.get_size() == size and frame.save_png(output.path_join("%d-%s.png" % [size.x,name])) == OK,
			"captured "+name+" at "+str(size))
	root.size = before
	await create_timer(0.16,true,false,true).timeout

func visit(id: String):
	if not await act("Target_"+id):
		return
	var page = app.current
	var until := Time.get_ticks_msec()+5000
	var safe := true
	var before: Vector2 = page.leader.position
	var follower: Vector2 = page.follower.position
	while not page.path.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
		safe = safe and Ground.segment(page.ground,before,page.leader.position)
		if page.follower.visible:
			safe = safe and Ground.segment(page.ground,follower,page.follower.position)
		before = page.leader.position
		follower = page.follower.position
	check(safe and page.path.is_empty() and is_instance_valid(page.panel),"walk to "+id+" on legal segments")

func saved() -> Dictionary:
	return app.model.data.picnic

func save_profile(p: Dictionary):
	var store := Store.new()
	store.slot = slot
	check(store.store(p),"seed isolated profile through production storage")

func restart():
	await unload()
	await launch()
	check(app.route == "map","startup is the map")

func fresh_picnic():
	var p := Adventure.new().data
	p.motion = false
	p.sound = false
	save_profile(p)
	await launch()
	keyboard = false
	await act("GardenHome")
	check(app.route == "garden" and saved() == Picnic.fresh(),"painted home opens fresh garden without taking the invitation")
	await capture("garden-fresh")
	await visit("bed0")
	check("Rescue Clover" in app.current.panel.get_child(3).text and app.current.panel.kind == "bed","a locked bed can be inspected")
	await act("GardenClose")
	await act("GardenMap")
	check(root.gui_get_focus_owner() == app.current.get_node("GardenHome"),"painted home focus returns")
	keyboard = true
	await act("ParentsEntry")
	await act("MathLevel")
	await act("MathLevel")
	await key(KEY_ESCAPE)
	await act("GardenEntry")
	await visit("basket")
	check(saved().active.is_empty(),"visiting Pip’s basket leaves the start explicit")
	await act("StartPicnic")
	check(saved().active.clue.band == 0 and saved().active.layout.band == 1,"real settings freeze separate reading and math levels")
	await act("PicnicListen")
	check("No English voice" in app.current.panel.note,"missing narration leaves the printed clue")
	await capture("invitation")
	var answer: String = Picnic.row("clues",saved().active.clue.id).answer
	var wrong: String = "moon" if answer != "moon" else "sun"
	await act("Cloth_"+wrong)
	check(saved().active.wrong_cloth and saved().active.step == "cloth","wrong cloth keeps all choices and a useful cue")
	await act("PicnicHint")
	await act("Cloth_"+answer)
	await act("PicnicHint")
	check(saved().active.math_hint,"math help works before a miss")
	await act("PickBerry")
	await act("AddPip")
	await act("UndoBerry")
	check(saved().active.moved == [0,0],"Undo restores the partial plate distribution")
	for i in 6:
		await act("AddPip")
	for i in 2:
		await act("AddLeaf")
	await act("CheckShare")
	check(saved().active.moved == [6,2] and "uneven" in app.current.panel.note,"six and two holds work and points to the uneven split")
	await capture("unequal-plates")
	var paused: Dictionary = saved().duplicate(true)
	check(not app.player.playing,"muted play uses visual feedback")
	press(KEY_D,true)
	press(KEY_E,true)
	await key(KEY_ESCAPE)
	press(KEY_E,true,true)
	press(KEY_E,false)
	press(KEY_D,false)
	check(app.current.panel == null and app.current.path.is_empty() and app.current.keys.is_empty()
		and root.gui_get_focus_owner() == app.current.targets.basket[0],"Escape restores the basket opener and consumes held movement")
	await restart()
	var entry: Button = app.current.get_node("GardenEntry")
	check("Finish picnic" in entry.accessibility_name and app.current.get_node("PlayEntry").text == "Play","Garden cue keeps rescue Play")
	await act("GardenEntry")
	check(saved() == paused,"reloaded garden retains the exact partial picnic")
	await visit("blanket")
	await act("MoveLeaf")
	await act("MoveLeaf")
	check(Picnic.plates(saved().active) == [4,4],"transfer two berries to even the plates")
	await act("CheckShare")
	var before: Dictionary = saved().duplicate(true)
	app.store.slot = slot+"/missing/picnic.json"
	await act("Starlight")
	check(saved() == before and app.current.world.get_node("Night").visible == false and not app.current.panel.pending.is_empty(),"failed picnic write preserves table and day")
	await capture("picnic-retry")
	app.store.slot = slot
	await act("GardenRetry")
	check(saved().done.scene == "starlight" and saved().done.plates == [4,4] and saved().active.is_empty()
		and app.current.world.get_node("Night").visible and app.model.data.stars == 0,"Retry durably opens Starlight from zero stars")
	await capture("night-picnic")
	await restart()
	await act("GardenEntry")
	await visit("blanket")
	check(saved().done.plates == [4,4] and saved().done.scene == "starlight","finished night picnic restored after restart")
	await act("Sunshine")
	await capture("finished-picnic")
	var last: Dictionary = saved().done.duplicate(true)
	await act("NewPicnic")
	check(saved().done == last and not saved().active.is_empty(),"replay keeps the completed table visible")
	await unload()

func all_mail(p: Dictionary):
	p.post = Post.fresh()
	for i in 3:
		Post.accept(p.post,p)
		Post.choose_home(p.post,Post.destination(i))
		Post.choose_route(p.post,"bloom")
		Post.reach(p.post,"flower","wake")
		var layout: Dictionary = p.post.letter.math
		for j in int(layout.target-layout.fixed):
			Post.move_light(p.post,1)
		Post.check_lights(p.post)
		Post.deliver(p.post,Post.destination(i))
		Post.return_home(p.post)
	Post.accept(p.post,p)

func decorated():
	keyboard = false
	var old: Dictionary = load("res://tests/fixtures/godot-v8-garden.json").data
	var p := Store.new().decode(old)
	p.stars = 36
	p.wins = [1,1,1,1,1]
	p.garden = [0,2,4,6,8]
	p.play_mode = "explorer"
	p.sound = false
	p.motion = false
	p.rain.built.append("chime")
	all_mail(p)
	var post: Dictionary = p.post.duplicate(true)
	var marsh: Dictionary = p.marsh.duplicate(true)
	save_profile(p)
	await launch()
	await act("GardenEntry")
	var page = app.current
	await capture("garden-full")
	for a in page.targets:
		for b in page.targets:
			if a < b:
				check(not page.targets[a][0].get_rect().intersects(page.targets[b][0].get_rect()),a+" and "+b+" have separate hit areas")
	for i in 5:
		await visit("bed%d" % i)
		await act("VisitGift")
		check(page.panel == null and page.caption.text == Adventure.GIFTS[i*2],"visit original gift "+str(i))
		await visit("bed%d" % i)
		await act("ChangeGift")
		await act("GiftChoice1")
		check(app.model.data.garden[i] == i*2 and page.panel.draft == i*2+1,"preview is isolated from planted gift")
		if i == 0:
			await capture("gift-preview")
			app.store.slot = slot+"/missing/gift.json"
			await act("ConfirmGift")
			check(app.model.data.garden[0] == 0 and page.panel.draft == 1 and not page.panel.pending.is_empty(),"I/O failure retains previous gift and draft")
			await capture("gift-retry")
			await act("GardenClose")
			check(page.panel == null and app.model.data.garden[0] == 0,"Cancel keeps previous gift after failure")
			await visit("bed0")
			await act("ChangeGift")
			await act("GiftChoice1")
			await act("ConfirmGift")
			app.store.slot = slot
			await act("GardenRetry")
		else:
			await act("ConfirmGift")
		check(app.model.data.garden[i] == i*2+1,"confirm the alternate gift "+str(i))
		await act("VisitGift")
		check(page.caption.text == Adventure.GIFTS[i*2+1],"alternate has its own visible reaction")
	await visit("postcards")
	for id in ["acorn","feather","moon"]:
		await act("Card_"+id)
		check(page.panel.archive == id and app.model.data.post == post,"view existing reply without changing the delivery "+id)
		await act("AllCards")
	await act("GardenClose")
	await visit("music")
	await act("PlayMusic")
	check(page.music_light.visible and app.model.data.marsh == marsh and app.model.data.post == post,"silent music box keeps both source adventures intact")
	await act("GardenClose")
	for hero in 6:
		await act("GardenParty")
		await act("GardenPet%d" % hero)
		await act("GardenClose")
		check(app.model.data.hero == hero and not page.world.get_node("Actors/Resident%d" % hero).visible and page.follower.visible,"direct party choice uses one actor "+str(hero))
	await act("GardenFriends")
	await key(KEY_ESCAPE)
	check(app.route == "garden" and root.gui_get_focus_owner() == app.current.get_node("GardenFriends"),"Friends returns to its garden opener")
	await unload()

func run():
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		output = args[0]
	Engine.time_scale = 2.25
	Engine.max_fps = 90
	create_timer(90,true,false,true).timeout.connect(func(): printerr("Garden controls timed out"); quit(1))
	var base := "user://garden-controls-%d" % OS.get_process_id()
	slot = base+"-picnic.json"
	await fresh_picnic()
	slot = base+"-full.json"
	await decorated()
	for file in [base+"-picnic.json",base+"-full.json"]:
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(file+suffix):
				DirAccess.remove_absolute(file+suffix)
	print("Garden real input: %d checks, %d failures." % [checks,failures])
	quit(1 if failures else 0)
