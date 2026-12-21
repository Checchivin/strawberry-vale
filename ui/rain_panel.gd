extends "res://ui/page.gd"

const Rain = preload("res://core/rain_bell.gd")
const GUIDE = preload("res://core/field_guide.gd")
const WEATHER_ART = {
	"bell":preload("res://assets/rain/bell.svg"),
	"gust":preload("res://assets/rain/cloud_gust.svg"),
	"calm":preload("res://assets/rain/cloud_calm.svg"),
	"dry":preload("res://assets/rain/pool_dry.svg"),
	"wet":preload("res://assets/rain/pool_wet.svg"),
	"clapper":preload("res://assets/rain/clapper.svg"),
	"drop":preload("res://assets/rain/drop.svg"),
	"leaf":preload("res://assets/rain/leaf.svg"),
	"star":preload("res://assets/star.svg"),
	"chime":preload("res://assets/rain/chime.svg"),
	"raft":preload("res://assets/rain/raft.svg"),
	"pennant":preload("res://assets/rain/pennant.svg"),
	"reed":preload("res://assets/rain/reed.svg"),
	"bead":preload("res://assets/rain/bead.svg")
}
const FRIEND_COLORS = ["#ed9667","#8db66f","#7ec2d1","#dda17b","#b5a3d8","#f4c95f"]
const HELPER_JOBS = ["Follow prints","Grow a vine","Open a channel","Bounce a mushroom","Reveal a mark","Aim a sunbeam"]
const FOUND = ["The last print led to the clapper.", "The vine lifted the clapper out.", "The clapper floated along the channel.",
	"The mushroom bounced the clapper free.", "The lantern revealed the hidden clapper.", "The sunbeam revealed the clapper in the mist."]
const SPOTS = ["Left","Middle","Right"]

var village
var screen := ""
var rain: Dictionary
var e: Dictionary
var rendering := 0
var note := ""
var pending := {}
var next_screen := ""
var next_focus := ""
var next_sound := -1
var preview := ""
var placed: Array[String] = []

func open(host, place: String):
	setup(host.app)
	village = host
	mouse_filter = Control.MOUSE_FILTER_STOP
	screen = place
	redraw("Begin" if place == "bell" else "Recipe_chime")

func redraw(focus_name := ""):
	rendering += 1
	moving.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	rain = d.rain
	e = rain.encounter
	var shade := ColorRect.new()
	shade.color = Color("#0d263dbb")
	rect(shade,0,0,1280,800)
	box(42,52,1196,709,CREAM,EDGE,29)
	box(43,53,1194,94,NAVY,PALE,28)
	var bench: bool = screen == "bench" or screen == "preview"
	label("Pebblebrook workbench" if bench else "The Rain Bell",257,64,762,60,40,CREAM)
	control("Village",67,77,164,48,village.close_weather,NAVY,21,"VillageBack")
	control("Map",1068,77,140,48,app.go.bind("map"),NAVY,21,"PanelMap")
	match screen:
		"bell": greeting()
		"encounter": encounter()
		"helpers": helpers()
		"bench": bench_cards()
		"preview": recipe_preview()
	if not pending.is_empty():
		for child in get_children():
			if child is Button and child.name not in ["VillageBack","PanelMap"]:
				child.disabled = true
		box(73,674,1135,70,Color("#f5deb8"),EDGE,15)
		label("The last action could not be saved.",93,684,830,48,24,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
		control("Retry save",967,686,218,46,retry,GOLD,23,"RetryWeather")
		focus_name = "RetryWeather"
	var focus: Button = get_node_or_null(focus_name) if not focus_name.is_empty() else null
	if focus == null or focus.disabled:
		focus = get_node("VillageBack")
	focus.grab_focus()

# Panels rebuild in place after a meaningful action. Ignore events from a previous drawing.
func control(text: String,x,y,w,h,action: Callable,fill: Color,px: int,id: String) -> Button:
	var stamp := rendering
	var b := btn(text,x,y,w,h,func():
		if is_inside_tree() and stamp == rendering:
			action.call()
	,fill,px)
	b.name = id
	return b

func art(id: String,x,y,w,h) -> TextureRect:
	return pic(WEATHER_ART[id],x,y,w,h)

func banner(text: String):
	label(text,88,681,1104,56,22,PINE,true)

func greeting():
	var calm := Rain.restored(rain)
	var busy: bool = not e.is_empty() and e.stage != "calm"
	illustration(calm,e.get("helper",d.hero),false)
	var pitch := "Rumblebud sneezed the clapper out of the rain bell. The brook still flows, but the little pool needs rain."
	var title := "A little storm needs help"
	var action := "Help"
	if busy:
		title = "Rumblebud is waiting"
		pitch = "Pick up where you left off. Your helper and the bell’s clues are ready."
		action = "Continue"
	elif calm:
		title = "The pool is full!"
		pitch = "Help Rumblebud again with a new puzzle or a different friend. The pool and your keepsakes stay here."
		if rain.grants == 2:
			pitch += " You’ve earned both pairs of materials."
		action = "Play again"
	label(title,515,217,650,101,42,PINE,true,HORIZONTAL_ALIGNMENT_LEFT)
	label(pitch,520,326,642,139,28,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	var begin := control(action,521,495,299,62,begin_encounter,GOLD,29,"Begin")
	begin.disabled = not busy and e.get("turn",-1) >= Rain.MAX_TURN
	if calm:
		control("Visit bench",842,495,303,62,visit_bench,TEAL,25,"VisitBench")
	if not calm and not busy:
		banner("Find the clapper  ·  Read the spell  ·  Ring the bell")

func illustration(calm: bool, helper: int, working: bool):
	box(77,174,407,490,Color("#dfebd5") if calm else Color("#dce5df"),Color("#759887"),24)
	var settled: bool = calm and (e.is_empty() or e.stage == "calm")
	var cloud := art("calm" if settled else "gust",109,190,238,151)
	if d.motion:
		float_item(cloud,3.5)
	art("bell",308,326,143,157)
	if working and e.stage in ["spell","drops","calm"]:
		art("clapper",365,421 if e.stage == "spell" else 411,31,37)
	art("wet" if calm else "dry",179,495,274,120)
	var pair: bool = d.play_mode == Explorer.EXPLORER or d.hero != helper
	if d.play_mode == Explorer.EXPLORER:
		explorer_visual(Vector2(126,513),0.74)
	elif d.hero != helper:
		pet(d.hero,87,404,92)
	var companion := pet(helper,153 if pair else 96,376,133,false)
	companion.name = "EncounterCompanion"
	if working and e.stage == "find":
		control("Change helper",102,592,353,52,show_helpers,NAVY,22,"Helpers")
	else:
		label(model.FRIENDS[helper],90,611,380,39,22,PINE)
		if settled and working:
			for i in 5:
				var drop := art("drop",217+i*37,512+(i%2)*17,13,18)
				drop.modulate = Color("#b3e5ef")
				if d.motion:
					float_item(drop,6)

func encounter():
	var stage: String = e.stage
	var calm: bool = stage == "calm"
	illustration(calm or Rain.restored(rain),e.helper,true)
	var name_by_stage := {"find":"Find the clapper","spell":"Choose the spell","drops":"Charge the bell","calm":"The pool is full!"}
	label(name_by_stage[stage],515,174,672,61,40,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	match stage:
		"find": helper_action()
		"spell": spell()
		"drops": drops()
		"calm": result()
	if not note.is_empty():
		banner(note)

func begin_encounter():
	if not e.is_empty() and e.stage != "calm":
		switch_to("encounter",focus_for(e))
	else:
		change(func(r): return Rain.new_encounter(r,d,d.hero),"encounter","Action0",0)

func focus_for(stage: Dictionary) -> String:
	match stage.stage:
		"find": return "Action0"
		"spell": return "Object_"+str(stage.clue.order[0])
		"drops": return "AddDrop"
		_: return "VisitBench"

func helper_action():
	var a: Dictionary = e.action
	var target := Rain.mark(e)
	var goal := ""
	var feedback := ""
	match e.helper:
		0:
			goal = "Follow the %s print." % Rain.MARKS[Rain.next_spot(e)].to_lower()
			feedback = "Match the shape in the middle of a print."
		1:
			goal = "Guide the vine to anchor %d." % (a.step+1)
			feedback = "Start with 1, then go to 2. The loose knot cannot hold the vine."
		2:
			goal = "Open the channel that reaches the clapper."
			feedback = "Follow each channel. A stone blocks the short ones."
		3:
			goal = "Move the mushroom under the clapper. Then bounce."
			feedback = "Line up the mushroom directly under the clapper."
		4:
			goal = "Move Luna’s light over the reeds. Match the hidden mark."
			feedback = "Match the mark in the lantern light." if a.pos == target else "Try another patch of reeds. The mark will shine in the light."
		5:
			goal = "Aim at the %s mirror. Then shine." % Rain.MARKS[target].to_lower()
			feedback = "Compare the mirror’s shape with the shape in the goal."
	label(goal,518,234,667,83,27,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	var is_night: bool = e.helper == 4
	box(518,325,667,183,Color("#23354f") if is_night else Color("#e3edd8"),Color("#829988"),18)
	for i in 3:
		var x := 533+i*218
		var title: String = SPOTS[i]
		var verb := "position"
		match e.helper:
			0:
				trail_print(x+103,404,i)
				title = Rain.MARKS[i]+" print"
				verb = "trail"
			1:
				var first := i == target
				var second := i == (target+1)%3
				var anchor := "1" if first else ("2" if second else "×")
				vine_anchor(x+103,i,anchor)
				title = "Anchor "+anchor if first or second else "Loose knot"
				verb = "trail"
			2:
				water_gate(x,i)
				title += " gate"
			3:
				mushroom(x,i)
				title += " spot"
			4:
				light_reeds(x,i)
				title += " reeds"
			5:
				mirror(x,i)
				title = Rain.MARKS[i]+" mirror"
		control(title,x,522,202,53,find_action.bind(verb,i,"Action%d" % i),GOLD if a.pos == i else TEAL,21,"Action%d" % i)
	if e.helper in [2,3,5]:
		var verb: String = {2:"Open gate",3:"Bounce",5:"Shine"}[e.helper]
		control(verb,752,595,203,54,find_action.bind("use",0,"CommitFind"),GOLD,23,"CommitFind").disabled = a.pos < 0
	elif e.helper == 4:
		for i in 3:
			control(Rain.MARKS[i],533+i*218,595,202,51,find_action.bind("symbol",i,"Symbol%d" % i),NAVY,20,"Symbol%d" % i).disabled = a.pos < 0
	else:
		label("%d of 2 %s" % [a.step,"prints" if e.helper == 0 else "anchors"],535,598,633,45,22,PINE)
	if note.is_empty():
		var reaction: String = "Rumblebud blew the clapper into the reeds. "+model.FRIENDS[e.helper]+" can help."
		if a.step == 1:
			reaction = "Rumblebud says, “One print down!”" if e.helper == 0 else "Rumblebud says, “The vine has caught the first anchor!”"
		banner(feedback if a.wrong else reaction)

func trail_print(x: int,y: int,mark: int):
	box(x-46,y-28,93,76,Color("#b18c6b"),Color("#81694e"),28)
	for offset in [-33,0,33]:
		box(x+offset-12,y-47,24,25,Color("#b18c6b"),Color("#81694e"),12)
	symbol(Vector2(x,y+7),mark,CREAM,19)

func vine_anchor(x: int, index: int, digit: String):
	box(x-9,343,18,142,Color("#b2885f"),EDGE,7)
	box(x-35,365,70,64,CREAM,EDGE,16)
	label(digit,x-34,365,68,64,35,INK)
	if e.action.step > 0 and index == Rain.mark(e):
		line_scene(PackedVector2Array([Vector2(x-61,493),Vector2(x-26,458),Vector2(x+15,435),Vector2(x-13,405)]),Color("#588458"),13)
		art("leaf",x-62,432,52,52)

func water_gate(x: int, i: int):
	var open_path := i == Rain.mark(e)
	var tint := Color("#6cb6c7") if e.action.pos == i else Color("#a0c7c5")
	line_scene(PackedVector2Array([Vector2(x+35,484),Vector2(x+96,444),Vector2(x+99,402),Vector2(x+150,365)]),tint,23)
	box(x+57,432,68,21,Color("#bd956b"),EDGE,7)
	if open_path:
		art("clapper",x+132,344,37,47)
	else:
		box(x+125,356,48,40,Color("#909c94"),Color("#566f64"),15)
	label("To the reeds" if open_path else "Stone",x+9,462,188,37,18,PINE)

func mushroom(x: int, i: int):
	var at := Vector2(x+102,437)
	if i == Rain.mark(e):
		art("clapper",x+84,342,38,48)
		line_scene(PackedVector2Array([Vector2(x+103,393),Vector2(x+103,417)]),Color("#8e8174"),3)
	if e.action.pos == i:
		box(at.x-10,at.y+11,20,34,Color("#eacbac"),EDGE,8)
		box(at.x-46,at.y-12,92,33,Color("#bd6d66"),EDGE,17)
		for k in 3:
			box(at.x-31+k*25,at.y-5,10,10,CREAM,CREAM,5)
	else:
		line_scene(PackedVector2Array([at+Vector2(-38,45),at+Vector2(38,45)]),Color("#769770"),4)

func light_reeds(x: int, i: int):
	var lit: bool = e.action.pos == i
	if lit:
		polygon_scene(PackedVector2Array([Vector2(x+101,350),Vector2(x+16,489),Vector2(x+186,489)]),Color("#e6d09b"))
		box(x+83,338,36,28,GOLD,EDGE,9)
	for k in 5:
		var px := x+34+k*35
		line_scene(PackedVector2Array([Vector2(px+2,490),Vector2(px+8,454),Vector2(px-4,433-(k%2)*17)]),Color("#5d796c") if lit else Color("#526879"),5)
	if lit:
		if i == Rain.mark(e):
			symbol(Vector2(x+101,424),i,INK,24)
			label(Rain.MARKS[i],x+9,450,185,34,20,INK)
		else:
			label("Only reeds",x+9,450,185,34,20,INK)

func mirror(x: int, i: int):
	if e.action.pos == i:
		polygon_scene(PackedVector2Array([Vector2(x+26,349),Vector2(x+70,451),Vector2(x+141,428)]),Color("#ffd67d"))
	box(x+53,372,96,95,Color("#cbe0e5"),Color("#608092"),25)
	symbol(Vector2(x+101,419),i,INK,24)
	box(x+85,468,33,27,Color("#a78567"),EDGE,9)

func symbol(at: Vector2, shape: int, color: Color, radius: int):
	if shape == 0:
		var patch := Control.new()
		rect(patch,0,0,1280,800)
		patch.draw.connect(func(): patch.draw_circle(at,radius,color,true,-1,true))
	else:
		var vertices := PackedVector2Array([at+Vector2(0,-radius),at+Vector2(radius,radius if shape == 2 else 0)])
		if shape == 1:
			vertices.append(at+Vector2(0,radius))
		vertices.append(at+Vector2(-radius,radius if shape == 2 else 0))
		polygon_scene(vertices,color)

func polygon_scene(vertices: PackedVector2Array, color: Color):
	var patch := Control.new()
	rect(patch,0,0,1280,800)
	patch.draw.connect(func(): patch.draw_colored_polygon(vertices,color))

func line_scene(vertices: PackedVector2Array, color: Color, width: float):
	var patch := Control.new()
	rect(patch,0,0,1280,800)
	patch.draw.connect(func(): patch.draw_polyline(vertices,color,width,true))

func find_action(verb: String,value: int,focus: String):
	var attempt := rain.duplicate(true)
	if not Rain.find(attempt.encounter,verb,value):
		return
	var success: bool = attempt.encounter.stage == "spell"
	write(attempt,"encounter",focus_for(attempt.encounter) if success else focus,1 if success else -1)

func show_helpers():
	switch_to("helpers","Choose0")

func helpers():
	label("Who will help find the clapper?",88,161,1104,57,35,PINE)
	for id in 6:
		var x := 87+(id%3)*369
		var y := 233+floori(id/3.0)*196
		var unlocked: bool = model.friend_available(id)
		box(x,y,350,179,Color("#e7edda"),Color("#829987"),17)
		pet(id,x+13,y+15,82)
		label(model.FRIENDS[id],x+107,y+11,226,45,24,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
		if unlocked:
			label(HELPER_JOBS[id],x+107,y+58,224,35,20,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
			var choice := control("Helping" if e.helper == id else "Choose",x+98,y+110,231,47,choose_helper.bind(id),GOLD if e.helper == id else TEAL,21,"Choose%d" % id)
			choice.tooltip_text = HELPER_JOBS[id]
		else:
			var clue: String = GUIDE.entry(id).clue
			label(clue,x+16,y+100,318,62,19,INK,true)
	control("Back to the bell",489,648,304,56,switch_to.bind("encounter","Helpers"),NAVY,23,"HelperBack")

func choose_helper(id: int):
	if id == e.helper:
		switch_to("encounter","Action0")
	elif model.friend_available(id):
		change(func(r): return Rain.change_helper(r.encounter,d.wins,id),"encounter","Action0")

func spell():
	var clue := Rain.clue(e.clue.id)
	label(clue.text,518,235,664,129,29,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	for i in 3:
		var id: String = e.clue.order[i]
		var x := 521+i*224
		var excluded: bool = id in e.misses
		var object_name := id.capitalize()
		if e.clue.aid:
			object_name = object_name[0]+"  •  "+object_name
		var b := control("",x,377,212,195,choose_object.bind(id),TEAL,26,"Object_"+id)
		b.tooltip_text = object_name
		b.accessibility_name = object_name
		b.disabled = excluded
		art(id,x+54,386,102,109).modulate.a = 0.52 if excluded else 1.0
		label(object_name,x+8,505,196,57,26,INK if excluded else CREAM)

	control("Listen",518,604,147,51,listen_to.bind(clue.text.replace("___"," blank ")),NAVY,22,"Listen")
	control("Hint",681,604,147,51,give_hint,GOLD,22,"Hint")
	if note.is_empty():
		var text: String = FOUND[e.helper]+" Rumblebud points to three spell marks."
		if e.read_hint or not e.misses.is_empty():
			text = ("Try another mark. " if not e.misses.is_empty() else "")+clue.hint
		banner(text)

func choose_object(id: String):
	var attempt := rain.duplicate(true)
	if not Rain.choose_object(attempt.encounter,id):
		return
	var solved: bool = attempt.encounter.stage == "drops"
	var focus := "AddDrop"
	if not solved:
		for option in attempt.encounter.clue.order:
			if option not in attempt.encounter.misses:
				focus = "Object_"+option
				break
	write(attempt,"encounter",focus,1 if solved else 2)

func drops():
	var task: Dictionary = e.math
	var line := Rain.math_line(task)
	label(line,518,235,666,88,29,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	box(519,336,666,173,Color("#deece4"),Color("#829987"),18)
	var count_text := "%d fixed   ·   %d added" % [task.fixed,e.drops] if task.fixed else "%d drops added" % e.drops
	label(count_text,535,344,633,33,24,PINE)
	var filled: int = task.fixed+e.drops
	var slots: int = task.fixed+task.cap
	var use_slots: bool = task.aid or task.band == 0
	for i in slots:
		if i >= filled and not use_slots:
			break
		var x := 598+(i%10)*50
		var y := 390+floori(i/10.0)*52
		var fixed: bool = i < task.fixed
		var color := Color("#aacbdc") if fixed else (GOLD if i < filled else Color("#ebf3ea"))
		box(x,y,43,43,color,Color("#567f8b"),7 if fixed else 19)
		if i < filled:
			art("drop",x+10,y+4,23,33)
		if fixed:
			label("−",x+3,y+13,35,24,17,INK)
	control("Add 1 drop",520,531,206,62,move_drop.bind(1),TEAL,25,"AddDrop").disabled = e.drops == task.cap
	control("Return 1",744,531,205,62,move_drop.bind(-1),NAVY,25,"ReturnDrop").disabled = e.drops == 0
	control("Ring",968,531,215,62,ring,GOLD,27,"Ring")
	control("Listen",520,609,147,48,listen_to.bind(line.replace("+"," plus ").replace("?"," blank ").replace("="," equals ")),NAVY,21,"Listen")
	control("Hint",681,609,147,48,give_hint,GOLD,21,"Hint")
	if note.is_empty():
		var difference: int = task.target-filled
		var text := "The clapper clicks into place. Rumblebud gathers drops."
		if e.checked == e.drops:
			text = "Count the drops in the tray. %s, then try Ring again." % ("Add more" if difference > 0 else "Return some")
		elif e.math_hint:
			text = "Start with the %d fixed drops. Count on to %d." % [task.fixed,task.target] if task.fixed else "Count one drop at a time until you reach %d." % task.target
		banner(text)

func give_hint():
	change(func(r): return Rain.hint(r.encounter),"encounter","Hint")

func move_drop(by: int):
	var focus := "AddDrop" if by > 0 else "ReturnDrop"
	if e.drops+by in [0,e.math.cap]:
		focus = "Ring"
	change(func(r): return Rain.move_drop(r.encounter,by),"encounter",focus)

func ring():
	var attempt := rain.duplicate(true)
	if not Rain.ring(attempt):
		return
	var done: bool = attempt.encounter.stage == "calm"
	write(attempt,"encounter","VisitBench" if done else "Ring",4 if done else 2)

func result():
	label("“That’s a much better sneeze!”",519,257,664,64,30,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
	label("The bell rang, soft rain fell, and the little pool filled up.",520,331,655,84,26,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	if e.turn < 2:
		art("reed",533,423,76,76)
		art("bead",648,423,76,76)
		label("+1",610,432,41,62,23,PINE)
		label("+1",724,432,45,62,23,PINE)
		label("A smooth reed and a sky bead",520,506,650,53,24,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	else:
		label("You’ve already earned both keepsake pairs. You can still help Rumblebud again.",520,425,653,115,24,PINE,true,HORIZONTAL_ALIGNMENT_LEFT)
	control("Visit bench",521,581,302,61,visit_bench,GOLD,26,"VisitBench")
	control("Play again",846,581,300,61,begin_encounter,TEAL,26,"Again").disabled = e.turn >= Rain.MAX_TURN

func visit_bench():
	village.close_weather()
	village.walk_to("bench")

func bench_cards():
	var owned := Rain.pairs(rain)
	ingredients(owned)
	for i in 2:
		var id: String = Rain.RECIPES.keys()[i]
		var x := 91+i*566
		box(x,260,534,336,Color("#e4eddb"),Color("#829b83"),21)
		art(id,x+183,276,168,154)
		if id == "raft":
			art("pennant",x+183,276,168,154).modulate = Color(FRIEND_COLORS[d.hero])
		label(Rain.RECIPES[id],x+12,430,510,47,30,PINE)
		art("reed",x+181,480,35,35)
		label("1",x+218,480,39,35,23)
		art("bead",x+269,480,35,35)
		label("1",x+306,480,39,35,23)
		control("Built" if id in rain.built else "Choose",x+138,530,257,47,open_recipe.bind(id),GOLD if i == 0 else TEAL,23,"Recipe_"+id).disabled = id in rain.built
	var text := "Ring the rain bell to find a smooth reed and a sky bead." if owned == 0 else "Choose a keepsake. Each one uses one reed and one bead."
	if rain.built.size() == Rain.RECIPES.size():
		text = "Both keepsakes are in Pebblebrook. Try tapping them there."
	banner(text if note.is_empty() else note)

func ingredients(owned: int):
	art("reed",226,172,64,64)
	label("Smooth reeds   %d" % owned,291,171,325,59,25,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	art("bead",662,172,64,64)
	label("Sky beads   %d" % owned,728,171,345,59,25,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)

func open_recipe(id: String):
	preview = id
	placed.clear()
	switch_to("preview","PlaceReed")

func recipe_preview():
	var owned := Rain.pairs(rain)
	ingredients(owned)
	box(92,259,465,386,Color("#e4eddb"),Color("#829b83"),21)
	art(preview,211,288,223,223)
	if preview == "raft":
		art("pennant",211,288,223,223).modulate = Color(FRIEND_COLORS[craft_helper()])
	label(Rain.RECIPES[preview],103,535,441,64,37,PINE)
	var ready := placed.size() == 2 and owned > 0
	label("Set one of each on the workbench.",579,263,602,65,26,PINE,true)
	for i in 2:
		var material: String = ["reed","bead"][i]
		var x := 606+i*286
		var staged := material in placed
		box(x,347,259,143,Color("#fcf1d4") if staged else Color("#e8ebdf"),Color("#829b83"),16)
		art(material,x+82,357,96,86).modulate.a = 1.0 if staged else 0.38
		label("1 in place" if staged else "1 needed",x+7,447,245,34,21,PINE)
		var n: String = ["Reed","Bead"][i]
		control("Take back" if staged else "Place "+n.to_lower(),x,506,259,54,place.bind(material,n),TEAL,22,"Place"+n).disabled = owned == 0
	control("Back",612,586,246,58,cancel_recipe,NAVY,25,"CancelRecipe")
	control("Build",888,586,246,58,build_recipe,GOLD,25,"Build").disabled = not ready
	banner("Ring the rain bell to earn both ingredients." if owned == 0 else "Only Build uses your ingredients.")

func place(material: String, material_name: String):
	if Rain.pairs(rain) <= 0:
		return
	if material in placed:
		placed.erase(material)
	else:
		placed.append(material)
	redraw("Place"+material_name)

func cancel_recipe():
	placed.clear()
	switch_to("bench","Recipe_"+preview)

func craft_helper() -> int:
	return e.get("helper",d.hero)

func build_recipe():
	if placed.size() != 2:
		return
	var attempt := rain.duplicate(true)
	if Rain.craft(attempt,preview,craft_helper()):
		write(attempt,"bench","Recipe_raft" if preview == "chime" else "VillageBack",3)

func listen_to(words: String):
	if not app.speak(words):
		note = "No English voice is available. You can read the words here."
		redraw("Listen")

func change(action: Callable, dest: String, focus: String, sound := -1):
	var candidate := rain.duplicate(true)
	if action.call(candidate):
		write(candidate,dest,focus,sound)

func write(candidate: Dictionary, dest: String, focus: String, sound: int):
	pending = candidate
	next_screen = dest
	next_focus = focus
	next_sound = sound
	retry()

func retry():
	if not app.save_fields({"rain":pending}):
		redraw()
		return
	pending = {}
	village.refresh_weather()
	if next_sound != -1:
		app.chime(next_sound)
	switch_to(next_screen,next_focus)

func switch_to(dest: String, focus: String):
	app.stop_speech()
	screen = dest
	note = ""
	redraw(focus)
