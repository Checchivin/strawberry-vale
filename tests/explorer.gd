extends SceneTree

const Main = preload("res://main.tscn")
const Adventure = preload("res://core/adventure.gd")
const Explorer = preload("res://core/explorer.gd")
const Guide = preload("res://core/field_guide.gd")
const Village = preload("res://core/village.gd")
const Store = preload("res://core/save_store.gd")
const History = preload("res://core/walk_history.gd")
const Actor = preload("res://ui/explorer_actor.tscn")

var checks := 0
var failures := 0
var store := Store.new()

func _initialize():
	call_deferred("run")

func check(condition: bool, description: String):
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ",description)

func progress(profile: Dictionary) -> Dictionary:
	var snapshot := profile.duplicate(true)
	for field in ["play_mode","appearance","hero"]:
		snapshot.erase(field)
	return snapshot

func old_profiles():
	var v1 := store.read("res://tests/fixtures/browser.json")
	var v2 := store.read("res://tests/fixtures/godot-v2.json")
	for data in [v1,v2]:
		check(data.get("version") == 9 and data.play_mode == Explorer.ANIMAL and data.appearance == Explorer.defaults(),
			"legacy profile starts in animal mode with the full base wardrobe")
	check(v1.run.caught == [0], "v1 browser meadow preserved")
	check(v2.hero == 1 and v2.run.task.seed == 1729 and v2.run.hinted and not v2.motion
		and v2.trails == [3,2] and Explorer.unlocked("leaf",v2) and not Explorer.unlocked("lantern",v2),
		"v2 original leader, pending roll, preferences, and retroactive Leaf Badge")
	var v3 := Adventure.new().fresh()
	v3.version = 3
	v3.math.streak = 0
	v3.reading.streak = 0
	v3.erase("appearance")
	v3.erase("play_mode")
	v3.wins[0] = 1
	v3.hero = 1
	light_lantern(v3)
	Village.replay(v3.village,v3.reading,v3.math)
	Village.read_sign(v3.village)
	Village.choose_basket(v3.village,Village.CLUES[v3.village.clue][2])
	Village.adjust(v3.village,1)
	var restored := store.decode(JSON.parse_string(JSON.stringify(v3)))
	check(restored.get("play_mode") == Explorer.ANIMAL and restored.hero == 1 and restored.village == v3.village
		and Explorer.unlocked("leaf",restored) and Explorer.unlocked("lantern",restored),
		"v3 village-only import grants both rewards and keeps the replay jar and lamp")
	restored.appearance.accessory = "lantern"
	restored.play_mode = Explorer.EXPLORER
	check(store.store(restored) and store.read(store.slot) == restored,"v4 outfit with no rescue survives a write and reload")

func light_lantern(data: Dictionary):
	var v: Dictionary = data.village
	Village.start(v,data.reading,data.math)
	Village.read_sign(v)
	Village.choose_basket(v,Village.CLUES[v.clue][2])
	for i in v.math.target-v.math.fixed:
		Village.adjust(v,1)
	Village.check_jar(v)
	Village.hang(v,"bridge")

func rules():
	var model := Adventure.new()
	var data := model.data
	var seen := {}
	for i in model.FRIENDS.size():
		var row := Guide.entry(i)
		check(not row.is_empty() and row.home == model.PLACES[i] and not seen.has(row.id),"guide entry matches its friend and home")
		seen[row.id] = true
		var text: String = " ".join(row.story)
		check(not seen.has(text) and text.length() < 200,"distinct, short read-aloud story")
		seen[text] = true
		check(model.friend_available(i) == (i == 0),"fresh availability follows rescues")
		if i > 0:
			data.wins[i-1] = 1
			check(model.friend_available(i) and not row.clue.is_empty(),"rescue opens page with a concrete home clue")
	check(not model.friend_available(-1) and not model.friend_available(6),"invalid friend IDs")
	var fresh := model.fresh()
	check(not Explorer.unlocked("leaf",fresh) and not Explorer.unlocked("lantern",fresh),"fresh accessories locked")
	for key in Explorer.OPTIONS:
		var invalid := model.fresh()
		invalid.appearance[key] = "res://main.tscn"
		check(store.decode(invalid).is_empty(),"invalid cosmetic ID is rejected: "+key)
	for id in ["leaf","lantern"]:
		var invalid := model.fresh()
		invalid.appearance.accessory = id
		check(store.decode(invalid).is_empty(),"locked equipment is rejected")
	var bad := model.fresh()
	bad.erase("appearance")
	check(store.decode(bad).is_empty(),"v4 appearance is required on an empty run")
	bad = model.fresh()
	bad.play_mode = 2
	check(store.decode(bad).is_empty(),"malformed play mode rejected")
	bad = model.fresh()
	bad.appearance.skin = false
	check(store.decode(bad).is_empty(),"non-string IDs are rejected")
	check(not store.store(bad) and not store.read(store.slot).is_empty(),"malformed write preserves the live slot")

func outfit_art():
	var model := Adventure.new()
	model.data.wins[0] = 1
	light_lantern(model.data)
	var actor := Actor.instantiate()
	root.add_child(actor)
	var count := 0
	for skin in Explorer.OPTIONS.skin:
		for hair in Explorer.OPTIONS.hair:
			for coat in Explorer.OPTIONS.coat:
				for scarf in Explorer.OPTIONS.scarf:
					for accessory in Explorer.OPTIONS.accessory:
						var outfit := {"skin":skin,"hair":hair,"coat":coat,"scarf":scarf,"accessory":accessory}
						actor.set_outfit(outfit)
						check(Explorer.decode(outfit,model.data) == outfit and actor.hair.texture != null
							and actor.badge.visible == (accessory != "none"),"valid selectable layers resolve")
						count += 1
	check(count == 324,"all outfit combinations")
	for facing in [-1,1]:
		actor.animate(0.11,true,facing,true)
		check(is_equal_approx(maxf(actor.left_boot.position.y,actor.right_boot.position.y),-16)
			and actor.left_arm.rotation != 0.14 and actor.pose.transform.x.x == facing,"alternating step, arm swing and mirrored grounding")
		actor.animate(4.2,true,facing,false)
		check(actor.body.position.y == 0.0 and actor.left_boot.position.y == -16
			and actor.right_boot.position.y == -16 and is_equal_approx(actor.left_arm.rotation,0.14),"reduced motion keeps the same planted pose")
	actor.queue_free()

func history_path():
	var trail := History.new()
	trail.reset(Vector2(80,100),Vector2(0,100))
	var previous := trail.head
	for p in [Vector2(217,100),Vector2(217,70),Vector2(429,70),Vector2(429,144),Vector2(311,144)]:
		trail.record(p)
		for i in 20:
			trail.follow(0.08)
		check(trail.points.has(previous),"low-frame-rate updates preserve exact bend endpoints")
		previous = p
		check(trail.points.size() <= History.SAMPLE_LIMIT,"history stays bounded")
	for i in 2000:
		trail.record(Vector2(311+i,144))
		trail.follow(0.002)
	check(trail.lengths[0] >= trail.total-History.RETAIN-History.SPACING and trail.points.size() < History.SAMPLE_LIMIT,"long routes expire old samples")
	trail.reset(Vector2(88,20),Vector2(0,20))
	trail.record(Vector2(210,20))
	trail.follow(0.5)
	trail.record(Vector2(111,20))
	var p := trail.follow(0.5)
	check(p.distance_to(trail.head) >= History.CLEARANCE,"reversal settles clear when stopped")
	trail.reset(Vector2(0,0),Vector2(0,0))
	check(trail.follow(0.2) == Vector2.ZERO,"overlap at coincident staging is safe and the history resets")

func app_profiles():
	var app = Main.instantiate()
	app.store = store
	root.add_child(app)
	app.model.data = app.model.fresh()
	var model = app.model
	model.data.wins[0] = 1
	light_lantern(model.data)
	Village.relocate(model.data.village,"cottage")
	Village.replay(model.data.village,model.data.reading,model.data.math)
	Village.read_sign(model.data.village)
	Village.choose_basket(model.data.village,Village.CLUES[model.data.village.clue][2])
	Village.hint(model.data.village)
	Village.adjust(model.data.village,1)
	model.begin(1)
	var question: Dictionary = model.question()
	model.submit(false,model.data.run.task,(question.options.find(question.answer)+1)%3)
	app.go("quest")
	app.current.hint()
	var saved := progress(model.data)
	var outfit := {"skin":"deep","hair":"puffs","coat":"rain","scarf":"sky","accessory":"lantern"}
	check(not app.choose_friend(2) and app.choose_friend(1) and app.choose_mode(Explorer.EXPLORER) and app.apply_outfit(outfit),
		"only available friends can be selected, eligible outfit and mode persist")
	check(model.leader() == 0 and model.data.hero == 1,"Clover replay falls back to Pip without changing choice")
	app.go("village")
	check(app.current.speaker == "Clover" and app.current.follower.visible
		and not app.current.world.get_node("Actors/Guide").visible,"Clover follows during her own paused rescue and is the single speaker")
	app.open_story(0,"friends","Story_0")
	app.current.listen()
	app.current.stop()
	check(progress(model.data) == saved and model.question() == question,"clothes, mode, listening and browsing leave rescue and jar unchanged")
	app.go("garden")
	app.current.get_node("GardenParty").pressed.emit()
	app.current.panel.get_node("GardenPet0").pressed.emit()
	check(model.data.hero == 0 and model.data.play_mode == Explorer.EXPLORER and model.data.appearance == outfit,
		"Garden quick selection preserves outfit and mode")
	app.go("village")
	check(app.current.world.get_node("Actors/Guide").visible, "Clover appears independently when Pip follows")
	app.go("parents")
	var export_path := store.slot+"-copy.json"
	app.current.selected(export_path,true)
	check(store.read(export_path) == model.data,"export outfit with a pending rescue and partial jar")
	var before := model.data.duplicate(true) as Dictionary
	app.choose_mode(Explorer.ANIMAL)
	app.current.selected(export_path,false)
	check(model.data.play_mode == Explorer.ANIMAL,"import waits for confirmation")
	var popup: ConfirmationDialog = app.current.get_child(-1)
	popup.confirmed.emit()
	popup.confirmed.emit()
	await process_frame
	check(model.data == before and model.question() == question,"confirmed import, repeated callback and restored pending question")
	var live_path := store.slot
	store.slot = live_path+"/missing/save.json"
	check(not app.apply_outfit(Explorer.defaults()) and model.data.appearance == outfit,"failed outfit write preserves the saved appearance")
	store.slot = live_path
	check(app.apply_outfit(Explorer.defaults()) and store.read(live_path).appearance == Explorer.defaults(),"working path can retry outfit")
	while model.data.run.step < 4:
		question = model.question()
		model.submit(false,model.data.run.task,question.options.find(question.answer))
	model.collect(1)
	var meadow := progress(model.data)
	app.apply_outfit(outfit)
	model.data = store.restore()
	check(progress(model.data) == meadow and model.data.run.caught == [1],"partially collected meadow persists through edit and restart")
	app.player.stop()
	app.player.stream = null
	app.queue_free()
	clear_files(export_path)

func clear_files(path: String):
	for suffix in ["",".bak",".tmp"]:
		var file: String = path+suffix
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)

func run():
	create_timer(20.0).timeout.connect(func():
		printerr("Explorer model suite timed out.")
		quit(1))
	store.slot = "user://explorer-model-"+str(OS.get_process_id())+".json"
	clear_files(store.slot)
	old_profiles()
	rules()
	outfit_art()
	history_path()
	app_profiles()
	clear_files(store.slot)
	await create_timer(0.3).timeout
	print("Explorer model, layers and saves: ",checks," checks, ",failures," failures.")
	quit(1 if failures else 0)
