extends SceneTree

const A = preload("res://core/adventure.gd")
const Store = preload("res://core/save_store.gd")
const Home = preload("res://core/garden_home.gd")
const Picnic = preload("res://core/picnic.gd")
const Ground = preload("res://core/walk_ground.gd")
const Learning = preload("res://core/learning.gd")

var checks := 0
var failures := 0
var store := Store.new()

func _initialize():
	call_deferred("run")

func check(ok: bool, why: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func scene_and_rewards():
	var scene := Home.SCENE.instantiate()
	var start: Vector2 = scene.get_node("Actors/Leader").position
	var areas := Home.areas(scene)
	var corners := Home.corners(scene)
	for id in Home.approaches(scene):
		var at: Vector2 = Home.approaches(scene)[id]
		check(not Ground.path(areas,corners,start,at).is_empty() and not Ground.path(areas,corners,at,start).is_empty(),"gate and "+id+" are connected both ways")
	scene.free()
	for row in [[0,[0,0,0,0,0]],[1,[1,0,0,0,0]],[6,[6,0,0,0,0]],[7,[7,0,0,0,0]],[34,[7,7,7,7,6]],[35,[7,7,7,7,7]],[36,[7,7,7,7,7]],[99999999,[7,7,7,7,7]]]:
		check(Home.garland(row[0]) == row[1],"individual star lights from cumulative stars "+str(row[0]))
	var p := A.new().data
	p.wins[0] = 5
	p.stars = 35
	check(Home.garland(p.stars) == [7,7,7,7,7] and Home.residents(p.wins,0) == [1] and p.garden[0] == -1,"early 35 via replays and one unplanted rescued bed")
	check(Home.candidate_gift(p,1,2).is_empty(),"locked bed cannot plant")
	for hero in 6:
		for mode in ["animal","explorer"]:
			p.wins = [5,1,1,1,1]
			p.hero = hero
			p.play_mode = mode
			var seen := Home.residents(p.wins,hero)
			check(seen.size() == 5 and hero not in seen,"one actor for the selected pet "+str(hero)+mode)
	for i in 10:
		var planted := Home.candidate_gift(p,i/2,i)
		check(not planted.is_empty() and planted[i/2] == i and p.garden == [-1,-1,-1,-1,-1],"gift draft isolation "+str(i))
	check(Home.souvenirs(p) == {"lantern":"","chime":false,"raft":false,"postcards":[],"concert":""},"fresh keepsakes are hidden")

func content_checks():
	var original: Dictionary = Picnic.CONTENT.data
	var file := "res://content/starlight_picnic.json"
	var broken := "res://tests/fixtures/picnic-invalid.json"
	var errors := Picnic.validate(load(broken).data,broken)
	for id in ["wrong_initial","uneven_eight"]:
		check(errors.any(func(error): return error.begins_with("%s [%s]" % [broken,id])),"shipped malformed fixture names "+id)
	check(Picnic.validate(original,file).is_empty(),"production picnic validates")
	for fault in ["asset","duplicate","initial","answer","review","fixed","split","stock","layout_total","hints","variety"]:
		var bad := original.duplicate(true)
		var id: String = bad.id
		match fault:
			"asset":
				bad.choices[0].art = "res://assets/missing.svg"
				id = "leaf"
			"duplicate":
				bad.choices.append(bad.choices[0])
				id = "leaf"
			"initial":
				bad.clues[0].text = "Find T."
				id = bad.clues[0].id
			"answer":
				bad.clues[0].answer = "kite"
				id = bad.clues[0].id
			"review":
				bad.clues[0].review = "unknown"
				id = bad.clues[0].id
			"fixed":
				bad.layouts[-1].fixed = [20,0]
				id = bad.layouts[-1].id
			"split":
				bad.layouts[3].target = [6,2]
				id = bad.layouts[3].id
			"stock":
				bad.layouts[0].target = [2,2]
				id = bad.layouts[0].id
			"layout_total":
				bad.layouts[0].total = 7
				id = bad.layouts[0].id
			"hints":
				bad.layouts[0].hint = ""
				id = bad.layouts[0].id
			"variety": bad.layouts.pop_back()
		var mark := "%s [%s]" % [file,id]
		check(Picnic.validate(bad,file).any(func(error): return error.begins_with(mark)),"reject "+fault+" with file and ID")

func fill(a: Dictionary):
	var task := Picnic.spec(a)
	for i in 2:
		for j in int(task.target[i]-task.fixed[i])-int(a.moved[i]):
			check(Picnic.move(a,-1,i),"move one from the tray")
	check(Picnic.check(a),"check exact two-plate distribution")

func catalogue():
	for reading in 3:
		for math in 3:
			var p := A.new().data
			p.reading.mode = reading
			p.math.mode = math
			var visited_scores := {}
			var visited_layouts := {}
			var learnt: Dictionary = p.learning.duplicate(true)
			for turn in 7:
				var previous: Dictionary = p.picnic.done.duplicate(true)
				check(Picnic.start(p.picnic,p) and not Picnic.start(p.picnic,p),"start one frozen round")
				var a: Dictionary = p.picnic.active
				var score := Picnic.row("clues",a.clue.id)
				var task := Picnic.spec(a)
				check(a.clue.band == reading and a.layout.band == math,"independent band pair")
				if turn == 6:
					check(score.id == Picnic.examples("clues",reading)[0].id and task.id == Picnic.examples("layouts",math)[0].id,"clue and layout wrap")
				visited_scores[score.id] = true
				visited_layouts[task.id] = true
				var wrong: String = a.clue.options.filter(func(id): return id != score.answer)[0]
				var prior_order: Array = a.clue.options.duplicate()
				check(Picnic.choose(a,wrong) and a.step == "cloth" and a.clue.options == prior_order and a.wrong_cloth,"miss keeps all choices")
				check(Picnic.choose(a,score.answer),"correct choice")
				check(not Picnic.check(a),"shortfall cannot finish")
				check(Picnic.move(a,-1,1) and Picnic.undo(a) and a.moved == [0,0],"undo returns one exact move")
				var before_move: Array = a.moved.duplicate()
				check(not Picnic.move(a,0,1) and a.moved == before_move,"fixed pieces cannot be shifted")
				fill(a)
				check(p.picnic.done == previous and Picnic.finish(p.picnic,"starlight"),"only finishing replaces the table")
				check(Picnic.decode(p.picnic) == p.picnic,"completed arrangement round-trips")
			check(visited_scores.size() == 6 and visited_layouts.size() == 3 and p.learning == learnt,"all content cycles without assessment writes")

func auto_changes():
	var p := A.new().data
	check(Picnic.start(p.picnic,p),"fresh Auto round")
	check(p.picnic.active.clue.band == 0 and p.picnic.active.layout.band == 0,"fresh Auto uses the first bands")
	var reading := Learning.state(p,"missing_word")
	reading.epoch = 1
	reading.aid = true
	reading.recent = [[1,1,true,0,1]]
	var math := Learning.state(p,"missing_addend")
	math.recent = [[2,0,false,0,0]]
	var a: Dictionary = p.picnic.active
	Picnic.choose(a,Picnic.row("clues",a.clue.id).answer)
	fill(a)
	Picnic.finish(p.picnic,"sunshine")
	check(Picnic.start(p.picnic,p) and p.picnic.active.clue.band == 1 and p.picnic.active.clue.aid
		and p.picnic.active.layout.band == 2,"later Auto reads mixed bands and aid")
	var frozen: Dictionary = p.picnic.active.duplicate(true)
	p.reading.mode = 2
	p.math.mode = 0
	check(p.picnic.active == frozen and Picnic.decode(p.picnic) == p.picnic,"settings changes keep an unfinished invitation")

func shared(p: Dictionary) -> Dictionary:
	var result := p.duplicate(true)
	result.erase("picnic")
	result.version = 8
	return result

func migration():
	var old: Dictionary = load("res://tests/fixtures/godot-v8-garden.json").data
	var m := A.new()
	m.data = store.decode(old)
	check(m.data.version == 9 and m.data.picnic == Picnic.fresh(),"authentic v8 starts without a picnic")
	check(JSON.parse_string(JSON.stringify(shared(m.data))) == JSON.parse_string(JSON.stringify(old)),"first v8 import keeps every earlier serialized field")
	check(m.data.run.hinted and m.data.village.lamp == "bridge" and m.data.rain.built == ["raft"]
		and not m.data.learning.practice.is_empty() and m.data.marsh.practice.notes.size() == 1 and m.data.post.letter.moved == 1,
		"fixture carries a rescue, Pip practice, lantern, keepsake, mail, concert and partial miniature")
	for rescue in ["hinted","meadow","empty"]:
		if rescue == "meadow":
			while m.data.run.step < 4:
				var q := m.question()
				m.submit(false,m.data.run.task,q.options.find(q.answer))
			m.collect(1)
		elif rescue == "empty":
			m.data.run = {}
		var v8 := shared(m.data)
		var profile := store.decode(v8)
		check(profile.picnic == Picnic.fresh() and shared(profile) == v8,"v8 "+rescue+" migration preserves all previous fields")
		var p: Dictionary = profile.picnic
		Picnic.start(p,profile)
		var a: Dictionary = p.active
		a.read_hint = true
		Picnic.choose(a,Picnic.row("clues",a.clue.id).answer)
		Picnic.move(a,-1,0)
		check(store.store(profile) and store.restore() == profile,"partly set table and undo round-trip "+rescue)
		profile = store.restore()
		p = profile.picnic
		a = p.active
		fill(a)
		check(store.store(profile),"save before choosing the scene")
		var temp := profile.duplicate(true)
		Picnic.finish(temp.picnic,"starlight")
		check(not store.store(temp,store.slot+"/missing/picnic.json") and store.restore() == profile,"I/O failure keeps the last good table")
		check(store.store(temp) and store.restore() == temp and shared(store.restore()) == v8,"completed table changes only picnic fields")
		for fault in ["version","scene","counts","clue","options","layout","overstock","undo","cursor","wrong_cloth"]:
			var bad := temp.duplicate(true)
			Picnic.start(bad.picnic,bad)
			match fault:
				"version": bad.picnic.version = 2
				"scene": bad.picnic.done.scene = "new"
				"counts": bad.picnic.done.plates = [9,9]
				"clue": bad.picnic.active.clue.id = "other"
				"options": bad.picnic.active.clue.options = ["leaf","leaf","sun"]
				"layout": bad.picnic.active.layout.v = 99
				"overstock": bad.picnic.active.moved = [20,20]
				"undo": bad.picnic.active.undo = [2,2]
				"cursor": bad.picnic.next[0][0] = 99
				"wrong_cloth": bad.picnic.active.cloth = "sun"
			check(store.decode(bad).is_empty() and not store.store(bad) and store.restore() == temp,"reject "+fault+" with "+rescue+" before replacing valid slot")
		check(store.store(temp,store.slot+"-export") and store.read(store.slot+"-export") == temp,"v9 export/import "+rescue)
	var prior := store.read(store.slot+".bak")
	var f := FileAccess.open(store.slot,FileAccess.WRITE)
	f.store_string("{corrupt")
	f.close()
	check(store.restore() == prior and not store.warning.is_empty(),"backup survives corrupt main save")

func run():
	store.slot = "user://garden-model-%d.json" % OS.get_process_id()
	scene_and_rewards()
	content_checks()
	catalogue()
	auto_changes()
	migration()
	for suffix in ["",".tmp",".bak","-export","-export.bak"]:
		if FileAccess.file_exists(store.slot+suffix):
			DirAccess.remove_absolute(store.slot+suffix)
	print("Garden model, content and saves: %d checks, %d failures." % [checks,failures])
	quit(1 if failures else 0)
