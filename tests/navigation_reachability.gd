extends "res://tests/pickup_ui.gd"

const MAP_STOPS = ["PlayEntry","FriendsEntry","ParentsEntry","AdventuresEntry","GardenHome","GardenEntry","MarshEntry","VillageEntry","TrailsEntry"]

func map_ids(rescued: int) -> Array:
	var ids := MAP_STOPS.duplicate()
	for i in range(1,mini(rescued+1,5)+1):
		ids.append("Site%d" % i)
	return ids

func graph(first: Button) -> Dictionary:
	var paths := {}
	if first == null:
		return paths
	paths[first] = []
	var pending := [first]
	while not pending.is_empty():
		var button: Button = pending.pop_front()
		for direction in DIRECTIONS:
			var target: Button = app.navigation.neighbor(button,DIRECTIONS[direction])
			if target != null and not paths.has(target):
				paths[target] = paths[button]+[direction]
				pending.append(target)
	return paths

func visible_stops(scope: Node) -> Array:
	var ids := []
	for node in scope.find_children("*","Button",true,false):
		if node.is_visible_in_tree() and not node.disabled and node.focus_mode != Control.FOCUS_NONE:
			ids.append(String(node.name))
	ids.sort()
	return ids

func verify_stops(start_id: String, ids: Array, label_text: String):
	var expected := ids.duplicate()
	expected.sort()
	check(visible_stops(app.navigation.scope()) == expected,label_text+" intended and present focus stops match")
	var start := named(start_id)
	var paths := graph(start)
	var missing := []
	for id in ids:
		if not paths.has(named(id)):
			missing.append(id)
	check(missing.is_empty(),label_text+" can reach "+str(missing))
	print(label_text," · ",paths.size(),"/",ids.size()," · missing ",missing)
	for id in ids:
		var target := named(id)
		if not paths.has(target):
			continue
		var from := root.gui_get_focus_owner() as Button
		var routes := graph(from)
		check(routes.has(target),label_text+" can travel from the current stop to "+id)
		if routes.has(target):
			for direction in routes[target]:
				await pad(direction)
			check(root.gui_get_focus_owner() == target,label_text+" actual D-pad reaches "+id)

func rescued_profile(count: int) -> Dictionary:
	var m := A.new()
	for i in count:
		m.data.wins[i] = 1
	m.data.stars = count*7
	m.data.sound = false
	m.data.motion = false
	return m.data

func map_travel():
	for count in 6:
		var profile := rescued_profile(count)
		await launch(profile)
		check(root.gui_get_focus_owner() == named("PlayEntry") and app.model.data.run.is_empty(),"cold map focuses without accepting a rescue")
		var word := "Replay" if count == 5 else "Play"
		check(named("PlayEntry").text == word,"main action keeps "+word)
		var paths := graph(named("PlayEntry"))
		for id in MAP_STOPS:
			check(paths.has(named(id)) and paths[named(id)].size() <= 4,id+" is within four directional steps")
		for id in range(1,6):
			var portrait := named("SitePortrait%d" % id)
			check(portrait != null and portrait.get_meta("pointer_only",false) and portrait.focus_mode == Control.FOCUS_NONE,
				"each painting/portrait pair has one logical stop")
		await verify_stops("PlayEntry",map_ids(count),"Map with %d rescued" % count)
		await steer_to("PlayEntry")
		await axis(JOY_AXIS_LEFT_X,0.92)
		check(root.gui_get_focus_owner() == named("TrailsEntry"),"left stick follows Play's right connection")
		await axis(JOY_AXIS_LEFT_X,0.0)
		await key(KEY_LEFT)
		check(root.gui_get_focus_owner() == named("PlayEntry"),"physical arrow events share map focus links")
		check(app.store.writes == 0 and app.model.data == profile,"focus traversal writes no progress")
		if count == 0:
			await point("SitePortrait2")
			check(app.route == "map" and "First find Clover" in app.current.status.text,"locked portrait still explains its requirement")
		if count == 5:
			await capture("fully-unlocked-map")
		for id in range(1,mini(count+1,5)+1):
			if id != 1:
				await launch(profile)
			var name := "Site%d" % id
			await steer_to(name)
			send_pad(JOY_BUTTON_A,true)
			await process_frame
			send_pad(JOY_BUTTON_A,true)
			await process_frame
			check(app.route == "quest" and app.model.data.run.get("id") == id and app.model.data.run.get("step") == 0,
				"confirm opens painted rescue "+name+" without also answering it")
			send_pad(JOY_BUTTON_A,false)
			await pad(JOY_BUTTON_B)
			check(app.route == "map" and root.gui_get_focus_owner() == named(name),"return focuses "+name)
	await launch(rescued_profile(5))
	await point("SitePortrait2")
	check(app.route == "quest" and app.model.data.run.id == 2,"Mushroom Hill remains open by pointer")

func paused_map(profile: Dictionary):
	await launch(profile)
	check(named("PlayEntry").text == "Resume","paused map keeps Resume")
	await controller("Site2")
	check(app.route == "switch" and root.gui_get_focus_owner() == named("KeepRescue"),"different rescue shows the safe choice first")
	await verify_stops("KeepRescue",["KeepRescue","SwitchRescue"],"Rescue confirmation")
	await pad(JOY_BUTTON_B)
	check(app.route == "map" and app.model.data == profile and root.gui_get_focus_owner() == named("Site2") and app.store.writes == 0,
		"Cancel preserves the exact rescue and returns to the selected sign")
	await controller("Site2")
	await controller("SwitchRescue")
	check(app.route == "quest" and app.model.data.run.id == 2 and app.store.writes == 1
		and app.model.data.picnic == profile.picnic and app.model.data.marsh == profile.marsh,
		"explicit switch opens Mushroom Hill and leaves the other paused work untouched")
	var m := A.new()
	m.data = profile.duplicate(true)
	while m.data.run.step < 4:
		var q := m.question()
		m.submit(false,m.data.run.task,q.options.find(q.answer))
	m.collect(1)
	await launch(m.data)
	await key(KEY_ENTER)
	check(app.route == "meadow" and not app.current.marks.has(1),"main Resume opens the partially collected meadow")

func journal_ids(rows: Array, previous := false, next := false) -> Array:
	var ids := ["BackToMap","ContinueTab","VillageTab","MarshTab","JournalListen"]
	ids.append_array(rows)
	if previous:
		ids.append("JournalPrevious")
	if next:
		ids.append("JournalNext")
	return ids

func journal_pages(profile: Dictionary):
	await launch(profile)
	await controller("AdventuresEntry")
	await verify_stops("Guide_rescue",journal_ids(["Guide_rescue","Guide_practice","Guide_lantern"],false,true),"Continue first page")
	await steer_to("JournalListen")
	await capture("continue-listen-focused")
	await pad(JOY_BUTTON_A)
	await controller("JournalNext")
	await verify_stops("Guide_rain",journal_ids(["Guide_rain","Guide_mail","Guide_marsh"],true,true),"Continue second page")
	await controller("JournalListen")
	await controller("JournalNext")
	await verify_stops("Guide_picnic",journal_ids(["Guide_picnic"],true),"Continue last page")
	await controller("JournalListen")
	check(app.store.writes == 0 and app.model.data == profile,"pages, arrows and Listen leave seven bookmarks and the slot unchanged")
	await launch(rescued_profile(0))
	await point("AdventuresEntry")
	await controller("ContinueTab")
	await verify_stops("Guide_rescue",journal_ids(["Guide_rescue","Guide_picnic","Guide_lantern"]),"Empty Continue shows existing destinations")
	check(app.store.writes == 0,"empty journal browsing writes no progress")
	var almost := profile.duplicate(true)
	var a: Dictionary = almost.picnic.active
	for plate in 2:
		var needed: int = int(PICNIC.spec(a).target[plate])-PICNIC.plates(a)[plate]
		for i in needed:
			PICNIC.move(a,-1,plate)
	check(PICNIC.check(a),"prepare a solved picnic awaiting a scene")
	await launch(almost)
	await controller("AdventuresEntry")
	await controller("JournalNext")
	await controller("JournalNext")
	await controller("Guide_picnic")
	await controller("Target_blanket")
	await wait_walk()
	await controller("Starlight")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_B)
	await controller("AdventuresEntry")
	check(app.journal_page == 1 and not app.model.data.picnic.done.is_empty()
		and (named("JournalNext") == null or named("JournalNext").disabled),"journal clamps to page two after the last bookmark completes")
	await verify_stops("Guide_rain",journal_ids(["Guide_rain","Guide_mail","Guide_marsh"],true),"Shrunk Continue page")

func run():
	prepare()
	slot = "user://reachability-%d.json" % OS.get_process_id()
	await map_travel()
	var profile := STORE.new().read("res://tests/fixtures/godot-v9-pickup.json")
	await paused_map(profile)
	await journal_pages(profile)
	finish("Directional reachability")
