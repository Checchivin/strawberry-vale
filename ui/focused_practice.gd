extends "res://ui/page.gd"

const Catalogue = preload("res://core/catalogue.gd")
const Learning = preload("res://core/learning.gd")
var r: Dictionary
var token: Dictionary
var q: Dictionary
var companion: String
var feedback: Label
var work: Control
var choices: Array[Button] = []
var locked := false
var bag: Label
var move_button: Button
var return_button: Button
var bundle_button: Button
var berry_texture = preload("res://assets/berry.svg")

func build():
	r = model.active(true)
	backdrop(true,0.54)
	back()
	heading("Practice with Pip")
	if r.is_empty():
		return
	companion = model.FRIENDS[r.companion]
	if r.step == 3:
		summary()
		return
	token = r.task
	q = model.question(true)
	box(78,114,1124,639)
	pet(r.companion,102,131,100,true)
	label(q.type,214,129,670,46,31,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	label("%s  ·  %s" % [companion,q.action],214,175,916,67,24,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	box(959,130,214,44,PINE,PALE,20)
	label("Item %d of 3" % (r.step+1),959,130,214,44,23,CREAM)
	var direct: bool = q.has("tiles") or (q.has("counter") and q.counter.direct)
	var main_text: String = q.line if not q.line.is_empty() else q.title
	if q.has("evidence"):
		main_text = q.title
	label(main_text,105,250,1070,59,31,INK,true)
	var wash := Color("#e7f3df")
	box(104,321,1072,221,wash,Color("#b4cdb1"),19)
	match q.style:
		"counter": counters()
		"tiles": tiles()
		"evidence": evidence()
	if direct:
		btn("Check",478,557,324,65,submit.bind(-1),TEAL,28).name = "Check"
	else:
		for i in 3:
			var b := btn(q.options[i],114+353*i,557,346,65,submit.bind(i),TEAL,26)
			b.disabled = i in r.misses
			b.name = "Choice%d" % i
			choices.append(b)
	feedback = label("",115,645,691,81,23,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	show_guidance()
	btn("Listen",820,658,164,54,listen,NAVY,23).name = "Listen"
	btn("Hint",999,658,164,54,hint,GOLD,23).name = "Hint"
	get_node("MapExit").grab_focus()

func back(text := "Map"):
	var b: Button = super.back(text)
	b.name = "MapExit"
	return b

func counters():
	var taking: bool = q.counter.operation == "take"
	move_button = btn("Give 1 berry" if taking else ("Add 1 star" if q.counter.bundle else "Add 1 berry"),959,337,196,54,adjust.bind("berry",1),TEAL,22)
	move_button.name = "MoveOne"
	return_button = btn("Take 1 back" if taking else "Return 1",959,400,196,54,adjust.bind("berry",-1),NAVY,22)
	return_button.name = "ReturnOne"
	if q.counter.bundle:
		bundle_button = btn("Add bundle of 10",959,463,196,54,adjust.bind("bundle",0),GOLD,19)
		bundle_button.name = "Bundle"
	draw_counter()

func clear_work():
	if is_instance_valid(work):
		work.queue_free()
		remove_child(work)
	work = Control.new()
	work.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(work)

func draw_counter():
	clear_work()
	move_button.disabled = locked or r.moved == q.counter.max
	return_button.disabled = locked or r.moved == 0
	if is_instance_valid(bundle_button):
		bundle_button.text = "Return bundle" if r.bundle else "Add bundle of 10"
	var taking: bool = q.counter.operation == "take"
	var title := "Your basket" if not q.counter.bundle else "Star mat"
	if q.counter.frame:
		title = "Ten-frame   ·   Blue spaces hold fixed berries"
	label_in_work(title,138,327,781,36,21,PINE)
	var shown: int = q.counter.start-r.moved if taking else q.counter.fixed+r.moved
	if q.counter.frame:
		for i in 10:
			var x := 275+(i%5)*78
			var y := 374+floori(i/5.0)*61
			var cell := box(x,y,68,53,Color("#b9dceb") if i < q.counter.fixed else Color("#f9f6dd"),PINE,10)
			move_to_work(cell)
			if i < shown:
				berry(x+15,y+5,39)
	elif q.counter.bundle:
		var group := box(153,394,192,82,PINE,PALE,18)
		move_to_work(group)
		label_in_work("★  Bundle of 10" if r.bundle else "Bundle space",153,394,192,82,20,CREAM)
		for i in shown:
			move_to_work(icon("star",372+i*57,411,45))
	else:
		if q.has("marks") and q.marks > 0 and q.skill == "count":
			label_in_work("Stars",135,366,105,41,20,PINE)
			for i in q.marks:
				move_to_work(icon("star",241+i*48,363,42))
		var pace := mini(54,720/maxi(shown,1))
		move_to_work(box(139,408,777,61,Color("#fff3d1"),Color("#ad8361"),12))
		for i in shown:
			if i < q.counter.fixed:
				move_to_work(box(157+i*pace,411,pace,53,Color("#b9dceb"),Color("#518096"),8))
			berry(159+i*pace,413,pace-4)
		if taking:
			move_to_work(box(139,481,777,48,Color("#fde0c8"),Color("#ad8361"),12))
			label_in_work("Clover’s basket",139,482,175,43,20,PINE)
			var spacing := mini(38,565/maxi(r.moved,1))
			for i in r.moved:
				berry(326+i*spacing,487,spacing-3)

func berry(x: int, y: int, width: int):
	move_to_work(pic(berry_texture,x,y,width,width))

func move_to_work(node: Control):
	node.reparent(work,false)

func label_in_work(value: String,x,y,w,h,px: int,color: Color):
	move_to_work(label(value,x,y,w,h,px,color))

func tiles():
	clear_work()
	var count: int = q.solution.size()
	var w := mini(240,970/count)
	var start := 640-count*w/2
	for i in count:
		var x := start+i*w
		move_to_work(box(x+4,343,w-8,78,CREAM,PINE,13))
		label_in_work(q.tiles[r.tiles[i]] if i < r.tiles.size() else "—",x,343,w,78,27,INK)
	var tile_width := mini(190,927/q.tiles.size())
	for i in q.tiles.size():
		var guided: bool = (r.hinted or r.wrong) and q.get("tile_hint") == q.tiles[i]
		var btn_tile := btn(q.tiles[i],138+i*tile_width,446,tile_width-9,69,adjust.bind("tile",i),GOLD if guided else TEAL,22)
		btn_tile.name = "Tile%d" % i
		btn_tile.disabled = i in r.tiles or r.tiles.size() == count
		move_to_work(btn_tile)
	var undo := btn("Undo",1066,446,86,69,adjust.bind("undo",0),NAVY,20)
	undo.name = "Undo"
	undo.disabled = r.tiles.is_empty()
	move_to_work(undo)

func evidence():
	clear_work()
	for i in 2:
		var chosen: bool = r.evidence == i
		var text: String = q.evidence[i]
		if (r.hinted or r.wrong) and i == q.evidence_answer:
			text = text.replace(q.detail,"‹"+q.detail+"›")
		var b := btn(text,126,346+i*88,1028,73,adjust.bind("evidence",i),GOLD if chosen else NAVY,24)
		b.name = "Evidence%d" % i
		move_to_work(b)

func adjust(action: String, value: int):
	if locked or not model.adjust(true,token,action,value):
		return
	app.save()
	if q.has("counter"):
		var focused := get_viewport().gui_get_focus_owner()
		draw_counter()
		if focused != null and focused.disabled:
			(get_node("Check") if choices.is_empty() else choices[0]).grab_focus()
	elif q.has("tiles"):
		tiles()
		for button in work.get_children():
			if button is Button and button.name.begins_with("Tile") and not button.disabled:
				button.grab_focus()
				return
		get_node("Check").grab_focus()
	else:
		evidence()
		work.get_node("Evidence%d" % value).grab_focus()

func show_guidance(prefix := ""):
	var text: String = q.hint if r.hinted or r.wrong else ("Choose a clue and an answer." if q.has("evidence") else "You can move pieces before you check.")
	feedback.text = prefix+companion+"  ·  "+text

func hint():
	if not locked and model.hint(true,token):
		show_guidance()
		if q.has("evidence"):
			evidence()
		elif q.has("tiles"):
			tiles()
		app.save()

func listen():
	if locked:
		return
	var words: String = q.action
	if q.has("evidence"):
		words += " "+(q.evidence[q.evidence_answer] if r.hinted else q.line)+" "+q.title
	elif q.get("skill") == "blend" or q.subject == "math":
		words += " "+q.line
	if not app.speak(companion+" says. "+words.replace("−"," minus ").replace("+"," plus ").replace("?"," blank ").replace("="," equals ")):
		feedback.text = "Read and play on screen. No English voice is available."

func submit(choice: int):
	if locked:
		return
	var result: int = model.submit(true,token,choice)
	if result < 0:
		return
	app.save()
	if result == 0:
		if choice >= 0:
			choices[choice].disabled = choice in r.misses
		if q.has("evidence"):
			evidence()
		elif q.has("tiles"):
			tiles()
		if choice >= 0 and choices[choice].disabled:
			for button in choices:
				if not button.disabled:
					button.grab_focus()
					break
		show_guidance("Try again. ")
		app.chime(2)
		return
	locked = true
	feedback.text = "%s  ·  You did it!" % companion
	app.chime(1)
	var next := btn("Finish" if r.step == 3 else "Next",995,655,165,60,app.go.bind("focused_practice"),GOLD,24)
	next.name = "NextItem"
	next.grab_focus()
	get_node("Listen").hide()
	get_node("Hint").hide()

func summary():
	box(224,125,832,581)
	pet(r.companion,554,144,172,true)
	label("Three activities finished!",253,320,774,66,40,PINE)
	label("%s practiced with you." % companion,257,386,766,42,26)
	var counts := [0,0,0]
	for result in r.results:
		counts[result[0]] += 1
	label(Catalogue.SKILLS[r.skill][0],259,437,762,47,30,PINE)
	label("%d on your own   ·   %d with a hint   ·   %d after a retry" % counts,244,498,792,74,25,INK,true)
	btn("Map",435,608,194,63,app.go.bind("map"),GOLD,27).grab_focus()
	btn("Trails",651,608,194,63,app.go.bind("trails"),NAVY,25)
