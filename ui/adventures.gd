extends "res://ui/page.gd"

const NOTES = preload("res://core/adventure_notes.gd")
const FERRY = preload("res://assets/marsh/ferry.svg")
const MEMENTO = preload("res://assets/marsh/memento.svg")
const ICONS = {
	"lantern":preload("res://assets/gifts/gift4.svg"),
	"rain":preload("res://assets/rain/bell.svg"),
	"bench":preload("res://assets/rain/bench.svg"),
	"mail":preload("res://assets/post/envelope.svg"),
	"marsh":FERRY
}

var narration: Label

func build():
	backdrop(false,0.52)
	btn("Map",26,23,163,58,app.go.bind("map","AdventuresEntry"),NAVY).name = "BackToMap"
	heading("My Adventures")
	box(109,103,1062,659)
	var marsh: bool = app.journal_region == "glowreed_marsh"
	btn("       Pebblebrook",138,117,262,49,app.open_adventures.bind("pebblebrook","VillageTab"),TEAL if not marsh else NAVY,23).name = "VillageTab"
	pic(preload("res://assets/home.svg"),151,122,40,38)
	btn("       Glowreed Marsh",416,117,273,49,app.open_adventures.bind("glowreed_marsh","MarshTab"),TEAL if marsh else NAVY,23).name = "MarshTab"
	pic(FERRY,429,121,40,40)
	var entries := [NOTES.marsh_entry(d)] if marsh else NOTES.entries(d)
	for i in entries.size():
		var row: Array = entries[i]
		var y := 182+i*118
		box(138,y,1004,108,Color("#e7eddb"),Color("#9bb198"),17)
		pic(ICONS[row[4]],159,y+12,75,80)
		label(row[0],254,y+6,555,40,27,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
		label(row[1],254,y+44,551,61,20,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
		if row[2] != "":
			var action: Callable = app.open_marsh.bind(row[3]) if marsh else app.open_village.bind(row[3])
			btn(row[2],832,y+27,283,54,action,TEAL,20).name = "Guide_"+row[4]
	if marsh:
		var view := Control.new()
		view.clip_contents = true
		rect(view,138,313,1004,337)
		pic(preload("res://assets/marsh/water.svg"),0,-76,1004,628).reparent(view,false)
		pic(preload("res://assets/marsh/nori.svg"),775,366,203,239)
		if not d.marsh.awards.is_empty():
			box(175,463,477,147,NAVY,PALE,20)
			pic(MEMENTO,188,480,110,110)
			label("Moonbridge memento",307,494,329,78,25,CREAM)
	else:
		label("%d of 3 stamps" % d.post.stamps.size(),849,126,270,30,19,PINE,false,HORIZONTAL_ALIGNMENT_RIGHT)
	narration = label("",356,676,767,56,18,PINE,true)
	btn("Listen",144,684,181,47,listen.bind(entries),NAVY,20).name = "JournalListen"
	get_node("BackToMap").grab_focus()

func listen(entries: Array):
	var lines := []
	for row in entries:
		lines.append(row[0]+". "+row[1])
	if not app.speak(" ".join(lines)):
		narration.text = "No English voice is available. The next steps are shown here."

func dismiss() -> bool:
	app.go("map","AdventuresEntry")
	return true
