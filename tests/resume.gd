extends SceneTree

const A = preload("res://core/adventure.gd")
const Store = preload("res://core/save_store.gd")
const Notes = preload("res://core/adventure_notes.gd")
const Picnic = preload("res://core/picnic.gd")
const Learning = preload("res://core/learning.gd")
const Fixture = preload("res://tests/fixtures/godot-v9-pickup.json")

var checks := 0
var errors := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, why: String):
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL: ",why)

func run():
	var store := Store.new()
	store.slot = "user://pickup-model-%d.json" % OS.get_process_id()
	var m := A.new()
	check(Notes.paused(m.data).is_empty() and Notes.suggestions().size() == 3,"fresh nonempty suggestions, no phantom work")
	m.data = store.decode(Fixture.data)
	var before := m.data.duplicate(true)
	var list := Notes.paused(m.data)
	check(list.map(func(row): return row.id) == ["rescue","practice","lantern","rain","mail","marsh","picnic"],"stable seven real bookmarks")
	check(list[2].target == "near_seeds" and list[3].target == "rain_bell" and list[4].destination == "village"
		and list[5].title == "Miniature Moonbridge" and list[6].target == "blanket","paused destinations target appropriate landmarks")
	check(before == m.data and store.store(m.data) and store.restore() == before,"projection is read-only and fixture round-trips")
	check(JSON.parse_string(JSON.stringify(before)) == JSON.parse_string(JSON.stringify(Fixture.data)),"schema v9 unchanged")
	var question := m.question()
	while m.data.run.step < 4:
		var q := m.question()
		m.submit(false,m.data.run.task,q.options.find(q.answer))
	m.collect(1)
	check("2 stars left" in Notes.paused(m.data)[0].detail and store.store(m.data) and store.restore() == m.data,"partial meadow has exact count and round-trips")
	m.data = before.duplicate(true)
	check(m.question() == question,"restored rescue question remains exact")
	var p: Dictionary = m.data.learning.practice.duplicate(true)
	m.data.learning.focus = ""
	check(m.practice_entry("") == "resume" and m.start_practice() and m.data.learning.practice == p,"Focus off resumes unchanged")
	m.data.learning.focus = "add"
	var cursor: int = m.data.learning.practice_cursor
	check(m.practice_entry("add") == "replace" and not m.start_practice() and m.data.learning.practice == p
		and m.data.learning.practice_cursor == cursor,"a different focus cannot overwrite a paused round by default")
	var history: Dictionary = m.data.learning.skills.duplicate(true)
	check(m.start_practice("add",true) and m.data.learning.practice_cursor == cursor+1 and m.data.run == before.run,
		"an explicit replacement starts exactly one practice alongside the rescue")
	for id in history:
		check(m.data.learning.skills[id] == history[id],"replacement preserves recorded "+str(id)+" history")
	m.data.math.mode = 0
	m.data.learning.focus = "missing_addend"
	check(m.practice_entry("missing_addend") == "resume" and m.start_practice(),"ineligible focus can resume a frozen task")
	var finished := m.fresh()
	finished.wins = [1,1,1,1,1]
	finished.stars = 35
	finished.rain.encounter = {"stage":"calm"}
	finished.marsh.round = {"step":"celebrate"}
	finished.marsh.practice = {"step":"island"}
	finished.village.stage = "lit"
	finished.post.letter = {"step":"home"}
	check(Notes.paused(finished).is_empty(),"finished collections do not masquerade as paused sessions")
	for row in Picnic.CONTENT.data.layouts:
		var skill: String = ["count","add","missing_addend"][int(row.band)]
		var profile := A.new().data
		if row.band == 1:
			profile.math.mode = 1
		else:
			for i in 3:
				Learning.record(profile,Learning.recipe(profile,skill,Learning.PRACTICE,i,7+i),Learning.PROMPTED,true,Learning.PRACTICE)
		var rows := Picnic.examples("layouts",int(row.band))
		profile.picnic.next[1][int(row.band)] = rows.find(row)
		Picnic.start(profile.picnic,profile)
		var a: Dictionary = profile.picnic.active
		Picnic.choose(a,Picnic.row("clues",a.clue.id).answer)
		var words := Picnic.guidance(a)
		check((row.band == 1) == ("Match " in words),"pairing guidance only for equal sharing "+row.id)
		if row.band != 1:
			check(a.layout.aid and (("Count %d" % row.target[0]) in words or ("fixed %d" % row.fixed[0]) in words),
				"real Auto evidence gives quantities and fixed berries "+row.id)
		a.math_hint = true
		check(Picnic.guidance(a) == row.hint and not Picnic.check(a),"Hint and shortfall "+row.id)
		if row.band == 1:
			for i in int(row.total):
				Picnic.move(a,-1,0)
			check(not Picnic.check(a) and "uneven" in Picnic.feedback(a),"unequal complete stock "+row.id)
			for i in int(row.target[1]):
				Picnic.move(a,0,1)
		else:
			for i in 2:
				for n in int(row.target[i]-row.fixed[i]):
					Picnic.move(a,-1,i)
		check(Picnic.check(a) and Picnic.plates(a) == Picnic.normalized(row.target),"corrected arrangement "+row.id)
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(store.slot+suffix):
			DirAccess.remove_absolute(store.slot+suffix)
	print("Resume model: %d checks, %d failures." % [checks,errors])
	quit(1 if errors else 0)
