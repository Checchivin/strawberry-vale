extends "res://ui/page.gd"

const Picnic = preload("res://core/picnic.gd")
const NOTES = preload("res://core/adventure_notes.gd")
const FERRY_ART = preload("res://assets/marsh/ferry.svg")
const MAIL_ART = preload("res://assets/post/envelope.svg")

const SPOTS = [Vector2(232,574),Vector2(622,546),Vector2(1056,475),Vector2(680,337),Vector2(328,220),Vector2(1005,155)]
var status: Label

func build():
	backdrop()
	var next: int = model.next_id()
	var count: int = model.rescued()
	heading("Starberry Vale")
	var friends := btn("        Friends   %d/5" % count,28,25,234,60,app.go.bind("friends"),NAVY,23)
	friends.name = "FriendsEntry"
	if d.play_mode == Explorer.EXPLORER:
		explorer_visual(Vector2(51,78),0.36)
		pet(d.hero,59,32,44)
	else:
		pet(d.hero,17,12,78)
	wallet()
	var parent := btn("",1012,24,65,58,app.go.bind("parents"),NAVY)
	parent.tooltip_text = "Parent settings"
	parent.name = "ParentsEntry"
	icon("gear",1025,34,38)
	# Fairy lights follow the painted path to the first rescue.
	for v in [Vector2(345,643),Vector2(390,649),Vector2(433,641),Vector2(477,626),Vector2(513,608)]:
		float_item(icon("star",v.x-10,v.y-10,21),2)
	for i in 6:
		var p: Vector2 = SPOTS[i]
		var locked := i > count+1
		var active := i == next
		var tint := NAVY if locked else (GOLD if active else TEAL)
		var tag: String = model.PLACES[i]
		var width := 214 if i == 2 else 194
		var b := btn(tag,p.x-width/2,p.y+32,width,50,site.bind(i),tint,22)
		b.tooltip_text = "Visit "+tag
		var hit := btn("",p.x-44,p.y-46,88,84,site.bind(i),tint)
		hit.tooltip_text = tag
		if i == 0:
			b.name = "GardenHome"
			hit.name = "GardenPortrait"
			icon("home",p.x-28,p.y-33,57)
		elif locked:
			icon("lock",p.x-22,p.y-26,44)
		else:
			pet(i,p.x-46,p.y-60,92,active)
			if not active:
				icon("star",p.x+17,p.y-56,38)
	# The lower bend leaves this destination clear of the rescue sites and village buttons.
	var marsh := btn("      Glowreed Marsh\n      "+NOTES.marsh_cue(d),752,563,303,83,app.open_marsh,TEAL,24)
	marsh.name = "MarshEntry"
	pic(FERRY_ART,766,575,57,57)
	box(225,674,830,106)
	var rescue_friend: int = model.leader() if d.hero != next else 0
	if d.play_mode == Explorer.EXPLORER:
		explorer_visual(Vector2(259,770),0.58)
		pet(rescue_friend,273,704,65)
	else:
		pet(rescue_friend,234,668,105,true)
	var complete: bool = count == 5 and d.run.is_empty()
	var title: String = "All friends are home!" if complete else "Rescue "+model.FRIENDS[next]
	label(title,353,684,470,43,31,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
	var msg: String = "Clear the mist at "+model.PLACES[next]+"."
	if complete:
		msg = "Visit the garden or try the trails."
	elif not d.run.is_empty():
		msg = "Catch the last stars!" if d.run.step == 4 else "%d of 4 lights found." % d.run.step
	status = label(msg,353,727,465,40,21,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
	btn(("Replay" if complete else "Play") if d.run.is_empty() else "Resume",829,691,202,70,site.bind(next),GOLD,31).name = "PlayEntry"
	var garden_cue := Picnic.cue(d.picnic)
	btn("Garden" if garden_cue == "" else "Garden\n"+garden_cue,26,693,178,70,app.open_garden,NAVY,25 if garden_cue == "" else 19).name = "GardenEntry"
	var journal := btn("     My Adventures",1077,560,177,38,app.open_adventures.bind(app.journal_region),NAVY,16)
	journal.name = "AdventuresEntry"
	pic(MAIL_ART,1085,569,24,20)
	btn("Village\n"+NOTES.map_cue(d),1077,601,177,64,app.go.bind("village"),GOLD,19).name = "VillageEntry"
	btn("Trails",1077,693,177,70,app.go.bind("trails"),NAVY).name = "TrailsEntry"

func site(id: int):
	if id == 0:
		app.open_garden("GardenHome")
		return
	if not model.begin(id):
		if id > model.rescued()+1:
			status.text = "First find "+model.FRIENDS[model.rescued()+1]+"."
		else:
			app.pending_id = id
			app.go("switch")
		return
	app.save()
	app.chime(0)
	app.go("meadow" if d.run.step == 4 else "quest")
