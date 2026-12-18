extends "res://ui/page.gd"

const SLOTS = [Vector2(387,335),Vector2(649,305),Vector2(933,345),Vector2(504,515),Vector2(818,544)]
const FRIEND_SPOTS = [Vector2(166,448),Vector2(294,549),Vector2(560,376),Vector2(768,392),Vector2(1058,555),Vector2(691,589)]
var note: Label

func build():
	match app.route:
		"garden": garden()
		"gift": gift()
		"friends": friends()
		"trails": trails()
		"result": result()
		"trail_win": trail_win()
		"switch": switch_quest()

func garden():
	backdrop(true)
	back()
	heading("My garden")
	wallet()
	if d.stars >= 35:
		for i in 9:
			float_item(icon("star",328+72*i,132+sin(PI*i/8.0)*45,48),6)
	for i in 5:
		var p: Vector2 = SLOTS[i]
		var item: int = d.garden[i]
		var b := btn("",p.x-63,p.y-60,126,120,choose.bind(i),Color("#183b47ae") if item < 0 else Color("#fff0c470"))
		if item >= 0:
			icon("gifts/gift"+str(item),p.x-59,p.y-58,118)
			b.tooltip_text = model.GIFTS[item]
		elif d.wins[i] > 0:
			b.text = "+"
			b.add_theme_font_size_override("font_size",54)
		else:
			icon("lock",p.x-23,p.y-24,46)
	for i in model.rescued()+1:
		var p: Vector2 = FRIEND_SPOTS[i]
		var b := btn("",p.x-48,p.y-44,96,90,lead.bind(i),Color("#fff0c460"))
		b.tooltip_text = model.FRIENDS[i]
		pet(i,p.x-60,p.y-70,120,true)
	box(149,684,982,88,NAVY,PALE)
	note = label("Tap a gift spot to build or a friend to lead.",175,690,701,72,25,CREAM)
	btn("Friends",898,699,214,57,app.go.bind("friends"),GOLD)

func choose(i: int):
	if d.wins[i] == 0:
		note.text = "Find "+model.FRIENDS[i+1]+" to build here."
		return
	app.gift_id = i
	app.go("gift")

func gift():
	backdrop(true,0.49)
	var i: int = app.gift_id
	box(220,92,840,620)
	label(model.FRIENDS[i+1]+"’s garden gift",260,126,760,72,42)
	label("Pick one. You can change it any time.",260,205,760,56,26)
	for j in 2:
		var x := 289+j*365
		var id := i*2+j
		btn("",x,286,335,281,place.bind(id),Color("#fee2a4"))
		icon("gifts/gift"+str(id),x+65,301,205)
		label(model.GIFTS[id],x+5,505,325,49,28)
	btn("Garden",518,610,244,64,app.go.bind("garden"),NAVY)

func place(id: int):
	d.garden[app.gift_id] = id
	app.save()
	app.chime(1)
	app.go("garden")
	var p: Vector2 = SLOTS[app.gift_id]
	app.current.flash(p.x,p.y)

func friends():
	backdrop(true,0.44)
	back()
	heading("My friends")
	wallet()
	box(159,112,962,652)
	label("Choose who leads your next adventure.",197,130,886,63,30)
	for i in 6:
		var x := 212+(i%3)*295
		var y := 212+floori(i/3.0)*221
		var unlocked: bool = i <= model.rescued()
		var b := btn("",x,y,268,201,lead.bind(i),GOLD if i == d.hero else Color("#f7e8be"))
		var p := pet(i,x+63,y+5,142,i == d.hero)
		b.tooltip_text = model.FRIENDS[i]
		if not unlocked:
			p.modulate = Color("#273556cd")
			icon("lock",x+111,y+57,46)
		label(model.FRIENDS[i] if unlocked else model.PLACES[i],x+3,y+143,262,49,24)
		if i == d.hero:
			icon("star",x+211,y+15,43)
	var msg: String = "The garden stars are lit!" if d.stars >= 35 else "Find %d more stars to light up the garden." % (35-d.stars)
	note = label(msg,180,668,920,63,25)

func lead(i: int):
	if i > model.rescued():
		note.text = "Rescue "+model.FRIENDS[i]+" at "+model.PLACES[i]+"."
		return
	d.hero = i
	app.save()
	app.chime(0)
	if app.route == "garden":
		note.text = model.FRIENDS[i]+" will lead the way!"
	else:
		app.go("map")

func result():
	backdrop(true,0.45)
	var id: int = app.last_rescue
	box(252,47,776,688)
	label("All friends are home!" if id == 5 else model.FRIENDS[id]+" is free!",279,76,722,77,44)
	pet(id,507,164,266,true)
	label(model.MESSAGES[id],310,428,660,92,27,INK,true)
	label("+7 stars this quest",422,534,436,53,30,TEAL)
	btn("Map",352,620,238,72,app.go.bind("map"),NAVY,29)
	btn("Pick a gift",621,620,306,72,choose.bind(id-1),GOLD,29)
	app.chime(3)
	flash(640,260)

func switch_quest():
	backdrop(false,0.54)
	box(235,202,810,399)
	label("Switch quests?",256,231,768,72,42)
	label("You’ll keep your stars and friends. The unfinished rescue will start over.",300,325,680,110,27,INK,true)
	btn("Keep playing",320,466,306,70,app.go.bind("meadow" if d.run.step == 4 else "quest"),TEAL)
	btn("Switch",659,466,280,70,change,GOLD)

func change():
	d.run = {}
	model.begin(app.pending_id)
	app.save()
	app.go("quest")

func trails():
	backdrop(true,0.44)
	back()
	heading("Meadow trails")
	box(173,126,934,565)
	label("Walk through the signs in order.",190,164,900,61,36)
	for i in 2:
		var x := 237+i*424
		btn("",x,255,382,307,practice.bind(i),TEAL if i == 0 else NAVY)
		icon("math" if i == 0 else "book",x+139,285,104)
		label("Number trail" if i == 0 else "Word trail",x,409,382,62,34,CREAM)
		label("%d trails finished" % d.trails[i],x,480,382,43,23,PALE)
	label("Play for fun. Your rescue will wait for you.",205,590,870,65,26)

func practice(mode: int):
	app.trail_mode = mode
	app.go("practice")

func trail_win():
	backdrop(true,0.51)
	box(282,99,716,590)
	label("Trail complete!",310,133,660,73,44)
	pet(model.leader(),510,222,260,true)
	label("%d trails finished" % d.trails[app.trail_mode],332,489,616,54,28,TEAL)
	btn("Map",361,568,230,70,app.go.bind("map"),NAVY)
	btn("Next trail",620,568,295,70,app.go.bind("practice"),GOLD)
	app.chime(3)
