extends SceneTree
const Main = preload("res://main.tscn")
const Adventure = preload("res://core/adventure.gd")
const Lessons = preload("res://core/lessons.gd")
const Store = preload("res://core/save_store.gd")
var checks := 0
var errors := 0
var layouts := {}
var app
var store := Store.new()

func _init():
	call_deferred("run")

func check(value: bool,msg: String):
	checks += 1
	if not value:
		errors += 1
		if errors < 20:
			print("FAIL: ",msg)

func inspect():
	for child in app.current.get_children():
		if child.has_meta("planned"):
			var requested: Vector2 = child.get_meta("planned")
			var minimum: Vector2 = child.get_combined_minimum_size()
			if minimum.x > requested.x+1 or minimum.y > requested.y+1:
				layouts[app.route+" "+child.text] = [requested,minimum]

func clear_test():
	for suffix in ["",".bak",".tmp","-import.json","-import.json.bak"]:
		if FileAccess.file_exists(store.slot+suffix):
			DirAccess.remove_absolute(store.slot+suffix)

func validate_lessons():
	var l := Lessons.new()
	var q: Dictionary
	for i in 3:
		for j in 1000:
			for subject in ["math","reading"]:
				q = l.make(subject,i,j,1731+17*j)
				check(q.options.size()==3 and q.options.count(q.answer)==1,"unique answer")
				check(q.options[0]!=q.options[1] and q.options[0]!=q.options[2] and q.options[1]!=q.options[2],"distinct choices")
				if subject == "math":
					var v := int(q.answer)
					check(v > 0 and v <= [5,10,20][i],"range")
					if q.marks:
						check(q.marks-q.cross==v,"visual answer")
					elif q.type=="Patterns":
						var parts: PackedStringArray = q.line.split(",")
						check(2*int(parts[1])-int(parts[0])==v,"number pattern")
					elif q.type=="Comparing":
						for option in q.options:
							check(int(option)<=v,"comparison answer")
					else:
						var parts: PackedStringArray = q.line.split(" ")
						check(int(parts[0])+v==int(parts[4]),"missing addend")
	print("Checked 6,000 question instances.")

func validate_store():
	var actual := store.read("res://tests/fixtures/browser.json")
	check(not actual.is_empty() and actual.version == 9 and actual.stars == 5 and actual.run.caught == [0] and actual.math.first == 2,"real browser save transfer")
	var m := Adventure.new()
	var v1 := m.fresh()
	v1.version = 1
	v1.math.streak = 0
	v1.reading.streak = 0
	v1.erase("trails")
	v1.erase("motion")
	v1.erase("village")
	v1.run = null
	check(store.decode(v1).version==9,"v1 empty import")
	v1.wins = [1,1,0,0,0]
	v1.hero = 2
	v1.stars = 16
	v1.garden[0] = 1
	v1.math.skills = {"Counting":[1,2]}
	v1.run = {"id":3,"step":2,"caught":[],"q":{"ignored":"discard"}}
	m.data = store.decode(JSON.parse_string(JSON.stringify(v1)))
	check(m.data.hero==2 and m.data.run.step==2 and not m.question().is_empty(),"v1 transfer and fresh question")
	check(m.data.math.skills.count==[1,2] and m.data.garden[0]==1,"transferred skills and garden")
	v1.run = {"id":3,"step":4,"caught":[1,2]}
	check(store.decode(v1).run.caught==[1,2],"v1 star collection")
	v1.run.caught = [1,1]
	check(store.decode(v1).is_empty(),"duplicate stars rejected")
	v1.run = null
	v1.hero = 5
	check(store.decode(v1).is_empty(),"locked hero rejected")
	check(store.decode({"version":2}).is_empty(),"truncated file rejected")
	check(store.store(m.data),"first save")
	var q := m.question()
	m.submit(false,m.data.run.task,(q.options.find(q.answer)+1)%3)
	check(store.store(m.data),"second save")
	var other := Adventure.new()
	other.data = store.restore()
	check(other.data.run.wrong and other.question()==q,"round trip after wrong answer")
	var bad := FileAccess.open(store.slot,FileAccess.WRITE)
	bad.store_string("{}")
	bad.close()
	check(not store.restore().run.wrong,"recover previous valid slot")
	clear_test()

func check_pages():
	var m = app.model
	for subject in ["math","reading"]:
		for level in 3:
			for j in 24:
				m.data = m.fresh()
				var s: Dictionary = m.data[subject]
				s.mode = level
				m.rng.seed = 1700+j
				for id in m.Catalogue.ids(subject,level):
					m.Learning.state(m.data,id).items = j
					m.Learning.state(m.data,id).last = j if j%3 else 0
				m.begin(1)
				m.data.run.step = 0 if subject=="math" else 1
				m.prepare()
				app.go("quest")
				app.current.feedback.text = "Try again. "+app.current.q.hint
				inspect()
				if j%6==0:
					await process_frame
	m.data = m.fresh()
	app.go("map")

func campaign():
	var m = app.model
	check(app.route=="map","initial map")
	app.current.site(3)
	check(m.data.run.is_empty(),"locked site")
	for id in range(1,6):
		inspect()
		app.current.site(id)
		for turn in 4:
			check(app.route=="quest","quest screen")
			inspect()
			var q: Dictionary = m.question()
			check(q.subject==("math" if turn%2==0 else "reading"),"subject order")
			var answer: int = q.options.find(q.answer)
			if turn==0 and id==1:
				app.current.count_star(0)
				app.current.choices[(answer+1)%3].pressed.emit()
				check(m.data.stars==0 and m.data.run.wrong,"free retry")
				app.go("map")
				m.data = store.restore()
				app.current.site(1)
				check(m.question()==q,"restored pending question")
			var before: int = m.data.stars
			app.current.choices[answer].pressed.emit()
			app.current.answer(answer)
			check(m.data.stars==before+1,"no double award")
			check(store.read(store.slot)==m.data,"persistent progress")
			app.current.advance()
			await process_frame
		check(app.route=="meadow","meadow")
		for i in 3:
			var meadow = app.current
			meadow.marks[i][1].pressed.emit()
			for j in 70:
				meadow.tick(1.0/30)
			if i==0:
				app.go("map")
				m.data = store.restore()
				app.current.site(id)
				check(not app.current.marks.has(0),"collected star stays gone")
		app.current.complete()
		inspect()
		check(app.route=="result" and m.rescued()==id and m.data.stars==7*id,"quest rewards")
		app.current.get_node("PickGardenGift").pressed.emit()
		inspect()
		app.current.panel.get_node("GiftChoice1").pressed.emit()
		app.current.panel.get_node("ConfirmGift").pressed.emit()
		check(m.data.garden[id-1]==2*id-1,"decoration")
		inspect()
		app.go("friends")
		inspect()
		app.current.lead(id)
		check(m.data.hero==id and app.route=="friends","select leader and keep Friends open")
		app.go("map")
		await process_frame
	check(m.data.math.first==9 and m.data.reading.first==10,"independent help stats")
	check(m.data.learning.skills.size() > 4 and m.data.math.solved == 10 and m.data.reading.solved == 10,"varied skills and two questions per subject per rescue")
	app.go("parents")
	inspect()
	app.current.cycle("math")
	check(m.data.math.mode==0 and m.data.reading.mode==-1,"separate settings")
	app.current.selected(store.slot+"-import.json",true)
	check(store.read(store.slot+"-import.json").stars==35,"backup export")
	app.go("map")
	app.current.site(5)
	check(m.leader()==0,"replay fallback")
	app.go("map")
	app.current.site(1)
	inspect()
	app.current.change()
	check(m.data.run.id==1,"switch")
	var paused: Dictionary = m.data.run.duplicate(true)
	for mode in 2:
		app.go("trails")
		inspect()
		app.current.practice(mode)
		inspect()
		var meadow = app.current
		meadow.pickup(2)
		check(meadow.tally==0,"wrong order")
		for j in 3:
			meadow.pickup(j)
		meadow.complete()
		inspect()
		check(m.data.trails[mode]==1 and m.data.run==paused,"free play keeps rescue")
		await process_frame
	app.go("parents")
	app.current.replace(true)
	check(m.data.stars==0,"reset")
	print("All five rescues, garden, progress, practice and replay exercised.")

func run():
	store.slot = "user://smoke-"+str(OS.get_process_id())+".json"
	clear_test()
	validate_lessons()
	validate_store()
	store.warning = ""
	app = Main.instantiate()
	app.store = store
	root.add_child(app)
	await process_frame
	await check_pages()
	await campaign()
	if not layouts.is_empty():
		for key in layouts:
			print("LAYOUT ",key," ",layouts[key])
	check(layouts.is_empty(),"content bounds")
	print(checks," checks, ",errors," failures.")
	clear_test()
	app.queue_free()
	await create_timer(1.0).timeout
	quit(1 if errors else 0)
