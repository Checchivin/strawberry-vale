extends SceneTree

const Adventure = preload("res://core/adventure.gd")
const Flow = preload("res://core/quest_flow.gd")
const Marsh = preload("res://core/moonbridge.gd")
const Site = preload("res://core/marsh_ground.gd")
const Ground = preload("res://core/walk_ground.gd")
const Post = preload("res://core/delivery.gd")
const Store = preload("res://core/save_store.gd")
const Learning = preload("res://core/learning.gd")

var store := Store.new()
const Setup = preload("res://tests/marsh_setup.gd")

var checks := 0
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, why: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func verify_content():
	var source: Dictionary = Marsh.CONTENT.data
	var file := "res://content/moonbridge.json"
	var errors := Flow.validate(source,file,{})
	check(errors.is_empty(),"production marsh content "+str(errors))
	var review := FileAccess.get_file_as_string("res://docs/moonbridge-review.md")
	for row in source.scores:
		check(row.id in review and row.text in review and row.review in review,"review includes "+row.id)
	for row in source.layouts:
		check(row.id in review,"review includes "+row.id)
	for fault in ["kind","fixture","version","location","asset","bank","prefix","exit","prerequisite","reward",
		"review","stock","total","fixed","unsolvable","one_fit","duplicate","variety"]:
		var bad := source.duplicate(true)
		var id: String = bad.id
		match fault:
			"kind": bad.kind = "other"
			"fixture":
				bad.kind = "fixture"
				bad.id = "bench_note"
				id = bad.id
			"version":
				bad.version = 99
				id = "quest"
			"location":
				bad.locations[0].marker = "swamp"
				id = "ferry"
			"asset":
				bad.locations[1].art = "res://assets/no.svg"
				id = "bell"
			"bank":
				bad.locations[5].bank = "near"
				id = "concert"
			"prefix":
				bad.scores[0].notes = ["bell","harp"]
				id = bad.scores[0].id
			"exit": bad.exit = "island"
			"prerequisite":
				bad.steps[1].links[0].requires = []
				id = "build"
			"reward":
				bad.steps[2].links[0].grant.once = false
				id = "island"
			"review":
				bad.scores[0].review = "approved by tests"
				id = bad.scores[0].id
			"stock":
				bad.layouts[0].stock = [1,2,1.5]
				id = bad.layouts[0].id
			"total":
				bad.layouts[0].total = 6
				id = bad.layouts[0].id
			"fixed":
				bad.layouts[-1].fixed = 19
				id = bad.layouts[-1].id
			"unsolvable":
				bad.layouts[3].stock = [2,4,8]
				id = bad.layouts[3].id
			"one_fit":
				bad.layouts[3].stock = [3,4,8]
				id = bad.layouts[3].id
			"duplicate":
				bad.scores.append(bad.scores[0])
				id = bad.scores[0].id
			"variety": bad.layouts.pop_back()
		var name: String = "invalid_"+fault+".json"
		errors = Flow.validate(bad,name,{})
		var diagnostic := "%s [%s]" % [name,id]
		check(errors.any(func(error): return error.begins_with(diagnostic)),"reject "+fault+" with filename and ID")
	var post: Dictionary = Post.CONTENT.data.duplicate(true)
	post.kind = "fixture"
	check(not Flow.validate(post,"firefly_post.json",{},true).is_empty(),"the postal quest cannot declare its own exemption")
	var scene := Site.SCENE.instantiate()
	var access := Site.access()
	for id in Site.NEAR+Site.ISLAND:
		check(access[id].open and access[id]["return"] and access[id].broken == (id in Site.NEAR),"verified approaches on both versions of the real scene "+id)
	var points := Site.approaches(scene)
	var corners := Site.waypoints(scene)
	for a in Site.NEAR:
		for b in Site.ISLAND:
			var broken := Site.areas(scene,false)
			check(not Ground.segment(broken,points[a],points[b]) and Ground.path(broken,corners,points[a],points[b]).is_empty(),"broken graph and diagonal "+a+" to "+b)
	scene.free()

func finish_score(m: Dictionary):
	var r := Marsh.active_round(m)
	var expected := Marsh.expected(r).duplicate()
	for note in expected:
		var wrong: String = "drum" if note == "bell" else "bell"
		var before: Array = r.notes.duplicate()
		check(not Marsh.play(m,wrong) and r.notes == before,"wrong note preserves completed prefix")
		check(Marsh.play(m,note),"correct deliberate press "+note)
	check(r.step == "build" and r.notes == expected,"last note advances once")

func complete_fit(m: Dictionary, choice: int):
	var r := Marsh.active_round(m)
	var stock: Array = Marsh.layout(r).stock
	var fits := Flow.combinations(stock,Marsh.remaining(r))
	var selected: Array = fits.keys()[choice%fits.size()]
	check(not Marsh.repair(m),"shortfall cannot open the bridge")
	for length in selected:
		var i := 0
		while int(stock[i]) != length or i in r.pieces:
			i += 1
		check(Marsh.place(r,i) and not Marsh.place(r,i),"plank identity can be placed only once")
	check(Marsh.remaining(r) == 0 and Marsh.lengths(r) == selected,"stock and piece order match the exact fit")
	for i in stock.size():
		check(not Marsh.place(r,i),"full span rejects extra pieces")
	check(Marsh.repair(m) and not Marsh.repair(m),"valid fit advances once")

func all_exact_fits():
	for spec in Marsh.CONTENT.data.layouts:
		for fit in Flow.combinations(spec.stock,int(spec.total-spec.fixed)):
			var placements: Array = fit.duplicate()
			for reverse_order in [false,true]:
				if reverse_order:
					placements.reverse()
				var round_data := {"step":"build","layout":{"id":spec.id},"pieces":[]}
				for length in placements:
					var i := 0
					while int(spec.stock[i]) != length or i in round_data.pieces:
						i += 1
					check(Marsh.place(round_data,i),"specific stock piece fits "+spec.id)
				check(Marsh.remaining(round_data) == 0 and Marsh.lengths(round_data) == placements,
					"every exact combination in either placement order "+spec.id)


func variants():
	for reading in 3:
		for math in 3:
			var adventure := Adventure.new()
			var p := adventure.data
			p.reading.mode = reading
			p.math.mode = math
			var m: Dictionary = p.marsh
			var scores := []
			var layouts := []
			var bridge := {}
			for turn in 4:
				var practice := turn > 0
				check(Marsh.start(m,p,practice) and not Marsh.start(m,p,practice),"each round can be started once")
				var r := Marsh.active_round(m)
				check(r.score.band == reading and r.layout.band == math,"independent band settings for %d / %d" % [reading,math])
				scores.append(r.score.id)
				layouts.append(r.layout.id)
				finish_score(m)
				complete_fit(m,turn)
				if practice:
					check(m.round == bridge and m.awards == [Marsh.MEMENTO] and m.concert == "shell","practice preserves bridge order, concert and memento")
				else:
					check(Marsh.repaired(m) and m.awards.is_empty(),"the crossing opens before a reward")
					check(Marsh.perform(m,"drum") and Marsh.perform(m,"shell") and m.awards == [Marsh.MEMENTO],"first performance grants once and later choices persist")
					bridge = m.round.duplicate(true)
				check(Marsh.decode(m) == m,"all round combinations decode")
			check(Flow.unique(scores.slice(0,3)) and scores[3] == scores[0],"rotate scores before repeating")
			check(Flow.unique(layouts.slice(0,3)) and layouts[3] == layouts[0],"rotate layouts before repeating")
	var p := Adventure.new().data
	check(Marsh.start(p.marsh,p) and p.marsh.round.score.band == 0 and p.marsh.round.layout.band == 0,"fresh Auto with Pip")
	p = Adventure.new().data
	var reading := Learning.state(p,"missing_word")
	reading.aid = true
	reading.epoch = 1
	reading.recent = [[1,1,true,0,1]]
	var math := Learning.state(p,"missing_addend")
	math.recent = [[2,0,false,0,0]]
	var before: Dictionary = p.learning.duplicate(true)
	check(Marsh.start(p.marsh,p) and p.marsh.round.score.band == 1 and p.marsh.round.score.aid
		and p.marsh.round.layout.band == 2 and p.learning == before,"Auto reads separate bands and aid without recording evidence")
	p.reading.mode = 0
	p.math.mode = 1
	finish_score(p.marsh)
	complete_fit(p.marsh,1)
	check(p.marsh.round.score.band == 1 and p.marsh.round.layout.band == 2 and Marsh.decode(p.marsh) == p.marsh,"changes preserve frozen round")
	check(Marsh.start(p.marsh,p,true) and p.marsh.practice.score.band == 0 and p.marsh.practice.layout.band == 1,"later practice reads new settings")

func same_profile(p: Dictionary, earlier: Dictionary, label_text: String):
	check(store.store(p),label_text+" writes")
	var reloaded := store.restore()
	check(reloaded == p,label_text+" round trip")
	var shared := reloaded.duplicate(true)
	shared.erase("marsh")
	shared.erase("picnic")
	shared.version = 7
	check(shared == earlier,label_text+" preserves every non-marsh field")
	return reloaded

func migrations():
	var v6 = load("res://tests/fixtures/godot-v6-post.json").data.profile
	var model := Adventure.new()
	model.data = store.decode(v6)
	var p := model.data
	var post: Dictionary = p.post
	check(Post.accept(post,p) and Post.choose_home(post,"acorn") and Post.choose_route(post,"spark"),"prepare a v7 letter")
	check(Post.reach(post,"spark_one","walk"),"v7 carries one partial route")
	for rescue in ["hinted","meadow","empty"]:
		if rescue == "meadow":
			while p.run.step < 4:
				var q := model.question()
				model.submit(false,p.run.task,q.options.find(q.answer))
			model.collect(1)
			Post.reach(p.post,"spark_two","walk")
			Post.move_light(p.post,1)
		elif rescue == "empty":
			p.run = {}
		var v7 := p.duplicate(true)
		v7.version = 7
		v7.erase("marsh")
		v7.erase("picnic")
		var current := store.decode(v7)
		check(current.marsh == Marsh.fresh(),"v7 "+rescue+" starts untouched")
		check(current.rain.built == ["raft"] and current.rain.grants == 2 and not current.learning.practice.is_empty()
			and not current.village.lamp.is_empty() and current.play_mode == "explorer","v7 profile holds keepsake, materials, practice, lantern and outfit")
		current = same_profile(current,v7,rescue+" landing")
		var m: Dictionary = current.marsh
		Marsh.start(m,current)
		var first: String = Marsh.expected(m.round)[0]
		Marsh.play(m,first)
		m.round.hinted = true
		current = same_profile(current,v7,rescue+" partial score")
		m = current.marsh
		for note in Marsh.expected(m.round).slice(1):
			Marsh.play(m,note)
		Marsh.place(m.round,0)
		current = same_profile(current,v7,rescue+" partial build")
		m = current.marsh
		m.round.pieces.clear()
		complete_fit(m,0)
		m.anchor = "concert"
		current = same_profile(current,v7,rescue+" before concert on island")
		m = current.marsh
		Marsh.perform(m,"bell")
		Marsh.start(m,current,true)
		Marsh.play(m,Marsh.expected(m.practice)[0])
		current = same_profile(current,v7,rescue+" concert and partial practice")
		check(current.marsh.awards == [Marsh.MEMENTO],"reload does not add a grant")
		for fault in ["schema","quest","wrong_note","prefix","reuse","short","too_long","anchor","reward","choice","task","replay"]:
			var bad := current.duplicate(true)
			match fault:
				"schema": bad.marsh.version = 2
				"quest": bad.marsh.quest = "other"
				"wrong_note": bad.marsh.practice.notes[0] = "harp"
				"prefix": bad.marsh.practice.notes = Marsh.expected(bad.marsh.practice)
				"reuse": bad.marsh.round.pieces[1] = bad.marsh.round.pieces[0]
				"short": bad.marsh.round.pieces.pop_back()
				"too_long": bad.marsh.round.pieces = range(Marsh.layout(bad.marsh.round).stock.size())
				"anchor": bad.marsh.anchor = "water"
				"reward": bad.marsh.awards.append(Marsh.MEMENTO)
				"choice": bad.marsh.concert = ""
				"task": bad.marsh.round.layout.v = 2
				"replay": bad.marsh.practice.step = "celebrate"
			check(store.decode(bad).is_empty() and not store.store(bad) and store.read(store.slot) == current,"reject "+fault+" with "+rescue+" and retain slot")
		var filename := store.slot+"-export.json"
		check(store.store(current,filename) and store.read(filename) == current,"exact schema v9 export and import "+rescue)
	var no_bridge := p.duplicate(true)
	Marsh.start(no_bridge.marsh,no_bridge)
	no_bridge.marsh.anchor = "concert"
	check(store.decode(no_bridge).is_empty(),"island anchor rejected before repair")
	no_bridge.marsh.anchor = "workshop"
	no_bridge.marsh.awards = [Marsh.MEMENTO]
	check(store.decode(no_bridge).is_empty(),"reward without a performance rejected")
	var backup := store.read(store.slot+".bak")
	var corrupt := FileAccess.open(store.slot,FileAccess.WRITE)
	corrupt.store_string("broken v8 slot")
	corrupt.close()
	check(store.restore() == backup and not store.warning.is_empty(),"corrupt main slot recovers the last good backup")

func rotation_regression():
	var counts := [0,0,0,0]
	for read in 3:
		for math in 3:
			for read_next in 3:
				for math_next in 3:
					var p := Adventure.new().data
					Setup.prepare(p,read,math)
					p.reading.mode = read_next
					p.math.mode = math_next
					check(store.store(p),"save the completed miniature and new settings")
					p = store.restore()
					var previous := p.duplicate(true)
					var before: Dictionary = previous.marsh
					Marsh.start(p.marsh,p,true)
					var saved := store.store(p)
					var group := int(read != read_next)+2*int(math != math_next)
					counts[group] += int(saved)
					check(saved,"save rotation %d/%d → %d/%d" % [read,math,read_next,math_next])
					if not saved:
						check(store.restore() == previous,"rejected transition keeps the previous snapshot")
						continue
					check(store.restore() == p and p.marsh.round == before.round and p.marsh.concert == before.concert
						and p.marsh.awards == before.awards,"rotation keeps the real bridge, show and reward")
					for i in 2:
						var band: int = [read_next,math_next][i]
						var group_name: String = ["scores","layouts"][i]
						var task: String = ["score","layout"][i]
						var examples := Marsh.examples(group_name,band)
						var next: int = before.rotation[i][band]
						check(p.marsh.practice[task].id == examples[next].id,"changed band uses its current cursor")
						for inactive in 3:
							if inactive != band:
								check(p.marsh.rotation[i][inactive] == before.rotation[i][inactive],"inactive cursor stays intact")
					p = store.restore()
					Setup.finish(p.marsh)
					check(store.store(p),"complete the changed practice")
					p.reading.mode = read
					p.math.mode = math
					for replay in 4:
						var cursors: Array = p.marsh.rotation.duplicate(true)
						Marsh.start(p.marsh,p,true)
						check(p.marsh.practice.score.id == Marsh.examples("scores",read)[cursors[0][read]].id
							and p.marsh.practice.layout.id == Marsh.examples("layouts",math)[cursors[1][math]].id,
							"switch back and rotate through wraparound")
						check(store.store(p) and store.restore() == p,"each wrapped selection survives production storage")
						p = store.restore()
						Setup.finish(p.marsh)
	print("Moonbridge rotation saves [unchanged, reading, math, both] ",counts," / [9, 18, 18, 36].")
	check(counts == [9,18,18,36],"all 81 transitions round-trip")

func rotation_auto_save():
	var p := Adventure.new().data
	Setup.prepare(p,0,0)
	p.reading.mode = -1
	p.math.mode = -1
	var reading := Learning.state(p,"missing_word")
	reading.epoch = 1
	reading.aid = true
	reading.recent = [[1,1,true,0,1]]
	var math := Learning.state(p,"missing_addend")
	math.recent = [[2,0,false,0,0]]
	check(store.store(p),"production Auto evidence saves")
	p = store.restore()
	Marsh.start(p.marsh,p,true)
	check(p.marsh.practice.score.band == 1 and p.marsh.practice.score.aid and p.marsh.practice.layout.band == 2,
		"Auto resumes at different reading and math bands from the previous miniature")
	check(store.store(p) and store.restore() == p,"Auto mixed bands save through temporary validation")
	var first: String = Marsh.expected(p.marsh.practice)[0]
	Marsh.play(p.marsh,first)
	var prior: Dictionary = p.marsh.duplicate(true)
	p.math.mode = 0
	check(not Marsh.start(p.marsh,p,true) and store.store(p) and store.restore().marsh == prior,
		"a settings change during an unfinished miniature keeps its original recipes and prefix")

func run():
	store.slot = "user://moonbridge-%d.json" % OS.get_process_id()
	rotation_regression()
	rotation_auto_save()
	verify_content()
	variants()
	all_exact_fits()
	migrations()
	for suffix in ["",".bak",".tmp","-export.json","-export.json.bak"]:
		if FileAccess.file_exists(store.slot+suffix):
			DirAccess.remove_absolute(store.slot+suffix)
	print("Moonbridge model, content and saves: %d checks, %d failures." % [checks,failures])
	quit(1 if failures else 0)
