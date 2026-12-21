extends "res://ui/page.gd"

const Picnic = preload("res://core/picnic.gd")
const Home = preload("res://core/garden_home.gd")
const Post = preload("res://core/delivery.gd")
const Marsh = preload("res://core/moonbridge.gd")
const COVER = Color("#fff5dd")

var garden
var kind := ""
var bed := -1
var draft := -1
var pending := {}
var continuation := ""
var next_focus := ""
var note := ""
var archive := ""
var berry_selected := false
var serial := 0
var feedback: Label

func open(host, screen: String, value):
	garden = host
	kind = screen
	if value is int:
		bed = value
	setup(host.app)
	draw()

func action(text: String,x,y,w,h,fn: Callable,id: String,tint := TEAL,px := 21) -> Button:
	var stamp := serial
	var control := btn(text,x,y,w,h,func():
		if stamp == serial and is_inside_tree() and (pending.is_empty() or id in ["GardenRetry","GardenClose"]):
			fn.call()
	,tint,px)
	control.name = id
	if not pending.is_empty() and id not in ["GardenRetry","GardenClose"]:
		control.disabled = true
	return control

func draw(focus := ""):
	serial += 1
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var stage: String = d.picnic.active.get("step","")
	var math := kind == "picnic" and stage == "share"
	var top := 552 if math else 592
	var dock := box(18,top,1244,787-top,COVER,EDGE,24)
	dock.mouse_filter = Control.MOUSE_FILTER_STOP
	action("Cancel" if kind == "gift" else "Back",1100,top+9,132,39,go_back,"GardenClose",NAVY,19)
	match kind:
		"bed": draw_bed()
		"gift": draw_gift()
		"picnic": draw_picnic(stage)
		"party": draw_party()
		"memory": draw_memory()
		"postcards": draw_postcards()
		"music": draw_music()
	if not pending.is_empty():
		var alert := box(37,736,1012,42,Color("#f8dda8"),Color("#873e44"),11)
		alert.mouse_filter = Control.MOUSE_FILTER_STOP
		label("Could not save. Retry keeps your choice.",52,737,682,40,21,Color("#782f43"),false,HORIZONTAL_ALIGNMENT_LEFT)
		action("Retry save",837,738,194,37,retry,"GardenRetry",GOLD,20)
		focus = "GardenRetry"
	var control: Button = get_node_or_null(focus) if focus != "" else null
	if (control == null or control.disabled) and math:
		for id in ["CheckShare","AddPip","AddLeaf"]:
			var fallback: Button = get_node(id)
			if not fallback.disabled:
				control = fallback
				break
	if control == null or control.disabled:
		control = get_node("GardenClose")
	control.grab_focus()

func heading_line(text: String):
	label(text,43,600,1048,43,29,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)

func describe(text: String,y := 645,w := 1059):
	label(text,43,y,w,52,22,INK,true,HORIZONTAL_ALIGNMENT_LEFT)

func draw_bed():
	var person: String = model.FRIENDS[bed+1]
	heading_line(person+"’s planting bed")
	if d.wins[bed] == 0:
		describe("Rescue "+person+" to bring a gift to this bed.")
		return
	var gift: int = d.garden[bed]
	if gift < 0:
		describe(person+" brought two gifts. Choose one to plant.")
		action("Choose a gift",43,709,236,52,open_gift,"ChangeGift",GOLD)
		return
	describe(note if note != "" else model.GIFTS[gift]+" grows here.")
	action("Visit",43,710,177,51,visit,"VisitGift")
	action("Change gift",235,710,222,51,open_gift,"ChangeGift",GOLD)

func open_gift():
	kind = "gift"
	draft = -1
	note = ""
	draw("GiftChoice0")

func visit():
	var index: int = bed
	garden.close_panel()
	garden.visit_gift(index)

func draw_gift():
	heading_line(model.FRIENDS[bed+1]+"’s garden gift")
	for i in 2:
		var id := bed*2+i
		var x := 43+i*294
		var active := draft == id
		action("",x,654,278,99,preview.bind(id),"GiftChoice%d" % i,GOLD if active else TEAL).accessibility_name = model.GIFTS[id]
		pic(load("res://assets/gifts/gift%d.svg" % id),x+12,661,82,83)
		var title: String = model.GIFTS[id]
		if d.garden[bed] == id:
			title += "\nPlanted"
		label(title,x+98,660,172,86,22,INK if active else CREAM)
	var text := "Try a gift in the bed. Then confirm your choice."
	if draft >= 0:
		text = "Previewing "+model.GIFTS[draft]+"."
	label(text,648,648,564,52,21,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	var commit := action("Plant gift",650,709,231,47,commit_gift,"ConfirmGift",GOLD)
	commit.disabled = draft < 0 or not pending.is_empty()

func preview(id: int):
	draft = id
	garden.refresh_display()
	draw("ConfirmGift")

func commit_gift():
	var gifts := Home.candidate_gift(d,bed,draft)
	if not gifts.is_empty():
		write({"garden":gifts},"gift","VisitGift")

func draw_picnic(stage: String):
	var p: Dictionary = d.picnic
	var a: Dictionary = p.active
	match stage:
		"cloth": draw_clues(a)
		"share": draw_share(a)
		"scene": draw_scene(false)
		_:
			if p.done.is_empty():
				heading_line("Pip’s invitation")
				describe("“Will you help me set the table for our starlight picnic?”")
				action("Read the invitation",43,709,294,52,start,"StartPicnic",GOLD)
			else:
				draw_scene(true)

func draw_clues(a: Dictionary):
	var row := Picnic.row("clues",a.clue.id)
	heading_line("Choose a picnic cloth")
	label(row.text,43,643,1022,41,22,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	for i in 3:
		var id: String = a.clue.options[i]
		var choice := Picnic.row("choices",id)
		var x := 43+i*282
		action("",x,691,266,73,choose.bind(id),"Cloth_"+id,TEAL).accessibility_name = choice.label+" cloth"
		pic(garden.fabric(id),x+8,699,126,54)
		var display: String = choice.label
		if a.read_hint or a.clue.aid:
			display = choice.label.left(1)+"  ·  "+choice.label
		label(display,x+134,698,121,56,22,CREAM)
	action("Listen",900,690,147,43,listen.bind(row.text),"PicnicListen",NAVY)
	action("Hint",1061,690,151,43,hint.bind("read_hint"),"PicnicHint",GOLD)
	var help: String = note
	if help == "" and a.read_hint:
		help = row.hint
	label(help,892,733,326,51,16,PINE,true)

func draw_share(a: Dictionary):
	var task := Picnic.spec(a)
	var counts := Picnic.plates(a)
	label("Share the berries",43,556,490,39,28,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	label(task.text,43,600,592,49,21,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	var tray_count := Picnic.tray_count(a)
	label("%d in tray" % tray_count,663,554,177,38,20,INK)
	pic(preload("res://assets/garden/tray.svg"),658,585,185,59)
	for i in tray_count:
		var x := 675+(i%10)*15+floori((i%10)/5.0)*7
		icon("berry",x,600+floori(i/10.0)*11,12)
	var sharing: bool = a.layout.band == 1
	var radius := 14 if task.total > 10 else 17
	for plate in 2:
		var x := 871+plate*114
		var title := "Pip · %d" % counts[0] if plate == 0 else "Leaf · %d" % counts[1]
		label(title,x-18,558,127,32,18,PINE).name = "ShareCount%d" % plate
		for i in mini(counts[plate],20):
			var px: int = x+(i%5)*(radius+1)
			var py: int = 589+floori(i/5.0)*12
			var fill := Color("#cee4ba") if sharing and i < mini(counts[0],counts[1]) else Color("#efe1c4")
			if i < task.fixed[plate]:
				fill = Color("#9dcbb9")
			var fixed: bool = i < task.fixed[plate]
			box(px-1,py-1,radius+1,15,fill,Color("#7f956b"),2 if fixed else 6)
			icon("berry",px,py,radius-1)
			if fixed:
				label("×",px+3,py+2,11,12,9,NAVY)
	var line := note
	if line == "":
		line = Picnic.guidance(a)
	label(line,43,643,1181,34,20,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	var add_pip := action("Add to Pip",43,681,152,42,move.bind(-1,0),"AddPip")
	var add_leaf := action("Add to leaf",207,681,152,42,move.bind(-1,1),"AddLeaf")
	for i in 2:
		var plate := action("",693+i*123,450,108,77,move.bind(-1,i),"TapPlate%d" % i)
		plate.focus_mode = Control.FOCUS_NONE
		plate.tooltip_text = "Add a berry to "+("Pip’s plate" if i == 0 else "the leaf plate")
		plate.accessibility_name = plate.tooltip_text
		plate.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		plate.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
		plate.add_theme_stylebox_override("hover",skin(Color(1,0.9,0.68,0.18),PALE,14,0))
		plate.disabled = not pending.is_empty() or Picnic.tray_count(a) == 0
	var return_pip := action("Return from Pip",371,681,189,42,move.bind(0,-1),"ReturnPip",NAVY,19)
	var return_leaf := action("Return from leaf",572,681,201,42,move.bind(1,-1),"ReturnLeaf",NAVY,19)
	var send_leaf := action("Pip → leaf",785,681,187,42,move.bind(0,1),"MoveLeaf",NAVY,19)
	var send_pip := action("Leaf → Pip",984,681,230,42,move.bind(1,0),"MovePip",NAVY,19)
	for button in [add_pip,add_leaf]:
		button.disabled = not pending.is_empty() or Picnic.tray_count(a) == 0
	for button in [return_pip,send_leaf]:
		button.disabled = not pending.is_empty() or a.moved[0] == 0
	for button in [return_leaf,send_pip]:
		button.disabled = not pending.is_empty() or a.moved[1] == 0
	action("Pick a berry",43,735,159,40,select_berry,"PickBerry",GOLD if berry_selected else NAVY,19).disabled = not pending.is_empty() or Picnic.tray_count(a) == 0
	action("Undo",215,735,119,40,undo,"UndoBerry",NAVY,19).disabled = not pending.is_empty() or a.undo.is_empty()
	action("Listen",348,735,119,40,listen.bind(task.text),"PicnicListen",NAVY,19)
	action("Hint",481,735,103,40,hint.bind("math_hint"),"PicnicHint",TEAL,19)
	action("Check",1026,732,188,47,check_share,"CheckShare",GOLD,23)

func draw_scene(completed: bool):
	var done: Dictionary = d.picnic.done
	heading_line("Your picnic table" if completed else "Choose your picnic scene")
	if completed:
		describe(note if note != "" else Picnic.REACTIONS[d.hero])
	else:
		describe("Your berries are shared. Set the table in sunshine or starlight.")
	var scene: String = done.get("scene","") if completed else ""
	action("Sunshine",43,710,208,51,choose_scene.bind("sunshine"),"Sunshine",GOLD if scene == "sunshine" else TEAL)
	action("Starlight",265,710,208,51,choose_scene.bind("starlight"),"Starlight",GOLD if scene == "starlight" else NAVY)
	if completed:
		action("New picnic",487,710,219,51,start,"NewPicnic",TEAL)

func draw_party():
	heading_line("Who comes to the picnic?")
	describe("Walk with your party and see your friend’s reaction at the blanket.")
	for i in model.rescued()+1:
		var x: int = 43+179*i
		action("",x,706,164,56,choose_party.bind(i),"GardenPet%d" % i,GOLD if i == d.hero else TEAL).accessibility_name = "Choose "+model.FRIENDS[i]
		pet(i,x+8,709,48)
		label(model.FRIENDS[i],x+58,708,100,52,21,INK if i == d.hero else CREAM)

func draw_memory():
	heading_line("Garden stories")
	var earned: int = mini(d.stars,35)
	var first := "Stars from rescues light our garden."
	if earned > 0 and earned < 35:
		first += " The next star lights the next bulb."
	elif earned >= 35:
		first += " Your whole garland is glowing."
	describe(first,644,1155)
	var source: Dictionary = garden.source
	var detail: String = "Pebblebrook’s lamp shines at the "+source.lantern.capitalize()+"." if source.lantern != "" else "A Pebblebrook lantern will add a little window light."
	if source.chime or source.raft:
		detail += " Look for your porch chime or boat by the water."
	label(detail,43,689,1160,30,19,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	action("Rescues",43,730,163,43,app.go.bind("map","PlayEntry"),"SourceRescues",TEAL)
	action("Pebblebrook",216,730,209,43,app.open_village.bind(source.lantern if source.lantern != "" else "rain_bell"),"SourceVillage",NAVY)
	action("Rain Bell",437,730,179,43,app.open_village.bind("rain_bell"),"SourceRain",NAVY)
	action("Postcards",628,730,177,43,show_postcards,"SourceCards",NAVY)
	action("Glowreed Marsh",817,730,224,43,app.open_marsh,"SourceMarsh",NAVY)

func show_postcards():
	kind = "postcards"
	draw()

func draw_postcards():
	if archive != "":
		var home := Post.home(archive)
		heading_line("A saved reply from "+home.recipient)
		describe(home.reply,647,991)
		pic(load(Post.location(home.location).art),1097,646,104,96)
		action("All postcards",43,711,225,49,clear_archive,"AllCards",NAVY)
		action("Listen",280,711,158,49,listen.bind(home.reply),"PicnicListen",TEAL)
		label(note,456,710,611,48,20,PINE,true,HORIZONTAL_ALIGNMENT_LEFT)
		return
	heading_line("Postcards from Pebblebrook")
	describe("Read a saved reply or visit Flick for your next letter.")
	for i in Post.CONTENT.data.destinations.size():
		var home: Dictionary = Post.CONTENT.data.destinations[i]
		var x := 43+i*226
		action(home.label,x,708,213,54,read_archive.bind(home.id),"Card_"+home.id).disabled = home.id not in garden.source.postcards
	action("Village Post",732,708,243,54,app.open_village.bind("mail_post"),"SourcePost",NAVY)

func read_archive(id: String):
	archive = id
	note = ""
	draw("AllCards")

func clear_archive():
	var card := "Card_"+archive
	archive = ""
	note = ""
	draw(card)

func draw_music():
	var choice: String = garden.source.concert
	heading_line("Moonbridge music box")
	describe(Marsh.NAMES[choice]+" leads the frogs. Listen here or visit the marsh.")
	pic(load("res://assets/marsh/frog_"+choice+".svg"),1018,651,101,98)
	pic(load("res://assets/marsh/"+choice+".svg"),1118,655,82,84)
	action("Play the music box",43,708,296,54,garden.play_music,"PlayMusic",GOLD)
	action("Visit the concert",352,708,250,54,app.open_marsh.bind("concert"),"SourceConcert",NAVY)

func listen(words: String):
	if not app.speak(words):
		note = "No English voice is available. Read the words here."
		draw("PicnicListen")

func go_back():
	if archive != "":
		clear_archive()
	else:
		garden.close_panel()

func choose_party(id: int):
	if model.friend_available(id):
		write({"hero":id},"party","GardenPet%d" % id)

func start():
	var next: Dictionary = d.picnic.duplicate(true)
	if Picnic.start(next,d):
		note = ""
		write({"picnic":next},"picnic","PicnicHint")

func choose(id: String):
	var next: Dictionary = d.picnic.duplicate(true)
	if Picnic.choose(next.active,id):
		note = "Keep the choices in place. "+Picnic.row("clues",next.active.clue.id).hint if next.active.step == "cloth" else ""
		write({"picnic":next},"picnic","Cloth_"+id if next.active.step == "cloth" else "AddPip")

func hint(key: String):
	var next: Dictionary = d.picnic.duplicate(true)
	next.active[key] = true
	note = ""
	write({"picnic":next},"picnic","PicnicHint")

func select_berry():
	berry_selected = true
	note = "One tray berry is ready. Choose Pip’s plate or the leaf plate."
	draw("AddPip")

func move(from: int, to: int):
	var next: Dictionary = d.picnic.duplicate(true)
	if Picnic.move(next.active,from,to):
		berry_selected = false
		note = ""
		var focus: String = ["","AddPip","AddLeaf"][to+1] if from == -1 else ("ReturnPip" if from == 0 else "ReturnLeaf") if to == -1 else ("MoveLeaf" if to == 1 else "MovePip")
		write({"picnic":next},"picnic",focus)

func undo():
	var next: Dictionary = d.picnic.duplicate(true)
	if Picnic.undo(next.active):
		note = ""
		write({"picnic":next},"picnic","AddPip")

func check_share():
	var next: Dictionary = d.picnic.duplicate(true)
	if Picnic.check(next.active):
		note = ""
		write({"picnic":next},"picnic","Starlight")
	else:
		note = Picnic.feedback(next.active)
		draw("CheckShare")

func choose_scene(scene: String):
	var next: Dictionary = d.picnic.duplicate(true)
	if next.active.is_empty() and not next.done.is_empty():
		next.done.scene = scene
	elif not Picnic.finish(next,scene):
		return
	note = Picnic.REACTIONS[d.hero]
	write({"picnic":next},"show",scene.capitalize())

func write(fields: Dictionary, after: String, focus: String):
	pending = fields
	continuation = after
	next_focus = focus
	retry()

func retry():
	if pending.is_empty():
		return
	if not app.save_fields(pending):
		garden.refresh_display()
		draw()
		return
	pending = {}
	match continuation:
		"gift":
			if app.route == "gift":
				app.open_garden()
				var new_page = app.current
				new_page.leader.position = new_page.approaches["bed%d" % bed]
				new_page.reset_follower()
				new_page.targets["bed%d" % bed][0].grab_focus()
				new_page.visit_gift(bed)
				return
			kind = "bed"
			draft = -1
		"party": garden.update_party()
		"show": app.chime(3)
	garden.refresh_display()
	draw(next_focus)
