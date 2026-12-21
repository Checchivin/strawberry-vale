extends "res://ui/page.gd"

const NOTES = preload("res://core/adventure_notes.gd")
const FERRY = preload("res://assets/marsh/ferry.svg")
const MEMENTO = preload("res://assets/marsh/memento.svg")
const ICONS = {
	"rescue":preload("res://assets/star.svg"),
	"practice":preload("res://assets/paw.svg"),
	"picnic":preload("res://assets/garden/basket.svg"),
	"lantern":preload("res://assets/gifts/gift4.svg"),
	"rain":preload("res://assets/rain/bell.svg"),
	"bench":preload("res://assets/rain/bench.svg"),
	"mail":preload("res://assets/post/envelope.svg"),
	"marsh":FERRY
}
const PAGE_SIZE = 3

var narration: Label

func build():
	backdrop(false,0.52)
	btn("Map",26,23,163,58,app.go.bind("map","AdventuresEntry"),NAVY).name = "BackToMap"
	heading("My Adventures")
	box(109,103,1062,659)
	tab("Continue","continue","ContinueTab",138,220,preload("res://assets/bookmark.svg"))
	tab("Pebblebrook","pebblebrook","VillageTab",374,252,preload("res://assets/home.svg"))
	tab("Glowreed Marsh","glowreed_marsh","MarshTab",642,278,FERRY)
	var entries: Array[Dictionary] = []
	match app.journal_region:
		"continue":
			var paused := NOTES.paused(d)
			var all := NOTES.suggestions() if paused.is_empty() else paused
			var pages := maxi(1,ceili(all.size()/float(PAGE_SIZE)))
			app.journal_page = clampi(app.journal_page,0,pages-1)
			entries = all.slice(app.journal_page*PAGE_SIZE,(app.journal_page+1)*PAGE_SIZE)
			page_buttons(pages)
		"glowreed_marsh":
			entries.append(NOTES.from_region(NOTES.marsh_entry(d),"marsh"))
			if d.marsh.concert == "" and d.marsh.practice.get("step","island") != "island":
				entries.append(NOTES.bookmark("concert","First concert","The real crossing is open.","Meet the frogs","marsh","concert"))
		_:
			for row in NOTES.entries(d):
				entries.append(NOTES.from_region(row,"village"))
			label("%d of 3 stamps" % d.post.stamps.size(),926,126,203,30,18,PINE,false,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in entries.size():
		draw_row(entries[i],182+i*118)
	if app.journal_region == "glowreed_marsh":
		draw_marsh(entries.size())
	narration = label("",352,681,777 if app.journal_region != "continue" else 376,50,18,PINE,true)
	btn("Listen",144,684,181,47,listen.bind(entries),NAVY,20).name = "JournalListen"
	wire_focus(entries)
	var first: Button = get_node_or_null("Guide_"+entries[0].id) if not entries.is_empty() else null
	if first == null:
		first = get_node("BackToMap")
	first.grab_focus()

func wire_focus(entries: Array[Dictionary]):
	var rows: Array[String] = []
	for row in entries:
		if row.action != "":
			rows.append("Guide_"+row.id)
	var first := rows[0] if not rows.is_empty() else "JournalListen"
	var last := rows[-1] if not rows.is_empty() else "ContinueTab"
	link_focus(get_node("BackToMap"),[[],[],["ContinueTab"],["ContinueTab"]])
	link_focus(get_node("ContinueTab"),[["BackToMap"],["BackToMap"],["VillageTab"],[first]])
	link_focus(get_node("VillageTab"),[["ContinueTab"],["BackToMap"],["MarshTab"],[first]])
	link_focus(get_node("MarshTab"),[["VillageTab"],["BackToMap"],[],[first]])
	for i in rows.size():
		var up := rows[i-1] if i > 0 else "MarshTab"
		var down := rows[i+1] if i+1 < rows.size() else "JournalListen"
		link_focus(get_node(rows[i]),[["ContinueTab"],[up],[],[down]])
	link_focus(get_node("JournalListen"),[["BackToMap"],[last],["JournalPrevious","JournalNext"],[]])
	for pair in [["JournalPrevious",["JournalListen"],["JournalNext","JournalListen"]],
		["JournalNext",["JournalPrevious","JournalListen"],["BackToMap"]]]:
		var button := get_node_or_null(pair[0]) as Button
		if button != null and not button.disabled:
			link_focus(button,[pair[1],[last],pair[2],[]])

func tab(text: String,id: String,control_name: String,x: int,w: int,art: Texture2D):
	btn("       "+text,x,117,w,49,app.open_adventures.bind(id,control_name),TEAL if app.journal_region == id else NAVY,22).name = control_name
	pic(art,x+12,124,35,35)

func draw_row(row: Dictionary,y: int):
	box(138,y,1004,108,Color("#e7eddb"),Color("#9bb198"),17)
	pic(ICONS.get(row.id,FERRY),159,y+12,75,80)
	label(row.title,254,y+6,555,40,27,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	label(row.detail,254,y+44,551,61,20,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	if row.action != "":
		btn(row.action,832,y+27,283,54,open_entry.bind(row),TEAL,20).name = "Guide_"+row.id

func page_buttons(pages: int):
	if pages < 2:
		return
	var previous := btn("‹",745,684,76,47,move_page.bind(-1),NAVY,24)
	previous.name = "JournalPrevious"
	previous.accessibility_name = "Previous page"
	previous.disabled = app.journal_page == 0
	label("%d of %d" % [app.journal_page+1,pages],833,684,194,47,21,PINE)
	var next := btn("›",1039,684,76,47,move_page.bind(1),NAVY,24)
	next.name = "JournalNext"
	next.accessibility_name = "Next page"
	next.disabled = app.journal_page == pages-1

func move_page(delta: int):
	app.journal_page += delta
	app.go("adventures")

func draw_marsh(rows: int):
	var y := 193+rows*118
	var view := Control.new()
	view.clip_contents = true
	rect(view,138,y,1004,650-y)
	pic(preload("res://assets/marsh/water.svg"),0,-76,1004,628).reparent(view,false)
	pic(preload("res://assets/marsh/nori.svg"),790,y+20,167,199)
	if not d.marsh.awards.is_empty():
		box(175,y+95,477,147,NAVY,PALE,20)
		pic(MEMENTO,188,y+112,110,110)
		label("Moonbridge memento",307,y+127,329,78,25,CREAM)

func open_entry(row: Dictionary):
	match row.destination:
		"rescue": app.resume_rescue()
		"practice": app.resume_practice()
		"village": app.open_village(row.target)
		"marsh": app.open_marsh(row.target)
		"garden": app.open_garden("AdventuresEntry")
		"map": app.go("map",row.target)

func listen(entries: Array):
	var lines := []
	for row in entries:
		lines.append("%s. %s %s." % [row.title,row.detail,row.action])
	if not app.speak(" ".join(lines)):
		narration.text = "No English voice. Read the steps above."

func dismiss() -> bool:
	app.go("map","AdventuresEntry")
	return true
