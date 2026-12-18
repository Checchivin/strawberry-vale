extends "res://ui/page.gd"

const NOTES = preload("res://core/adventure_notes.gd")
const POST = preload("res://core/delivery.gd")
const ICONS = {
	"lantern":preload("res://assets/gifts/gift4.svg"),
	"rain":preload("res://assets/rain/bell.svg"),
	"bench":preload("res://assets/rain/bench.svg"),
	"mail":preload("res://assets/post/envelope.svg")
}

var narration: Label

func build():
	backdrop(false,0.52)
	btn("Map",26,23,163,58,app.go.bind("map","AdventuresEntry"),NAVY).name = "BackToMap"
	heading("My Adventures")
	box(109,121,1062,641)
	var entries := NOTES.entries(d)
	for i in entries.size():
		var row: Array = entries[i]
		var y := 154+i*129
		box(138,y,1004,115,Color("#e7eddb"),Color("#9bb198"),17)
		pic(ICONS[row[4]],159,y+17,75,80)
		label(row[0],254,y+10,555,40,27,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
		label(row[1],254,y+47,551,62,20,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
		if row[2] != "":
			btn(row[2],832,y+30,283,54,app.open_village.bind(row[3]),TEAL,20).name = "Guide_"+row[4]
	narration = label("",418,686,716,48,18,PINE,true)
	btn("Listen",144,685,181,47,listen.bind(entries),NAVY,20).name = "JournalListen"
	get_node("BackToMap").grab_focus()
	var owned: int = d.post.stamps.size()
	label("%d of 3 stamps" % owned,849,119,270,30,19,PINE,false,HORIZONTAL_ALIGNMENT_RIGHT)

func listen(entries: Array):
	var lines := []
	for row in entries:
		lines.append(row[0]+". "+row[1])
	if not app.speak(" ".join(lines)):
		narration.text = "No English voice is available. The next steps are shown here."

func dismiss() -> bool:
	app.go("map","AdventuresEntry")
	return true
