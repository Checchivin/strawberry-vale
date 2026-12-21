extends "res://ui/page.gd"

var q: Dictionary
var token: Dictionary
var choices: Array[Button]
var locked := false
var feedback: Label
var counted := {}
var total: Label

func build():
	q = model.question()
	var r: Dictionary = d.run
	token = r.task
	backdrop(false,0.39)
	heading(model.PLACES[r.id])
	back()
	total = wallet()
	if d.play_mode == Explorer.EXPLORER:
		explorer_visual(Vector2(296,238),0.91)
		pet(model.leader(),333,139,99,true)
	else:
		pet(model.leader(),265,90,165,true)
	box(442,141,396,80,NAVY,PALE,40)
	for i in 4:
		var x := 469+i*93
		var color := GOLD if i < r.step else (TEAL if i == r.step else Color("#436079"))
		box(x,150,62,62,color,PALE if i <= r.step else Color("#7093a4"),31)
		icon("star" if i < r.step else ("math" if i%2 == 0 else "book"),x+12,162,38)
	box(855,89,153,153,Color("#bfbeecbd"),Color("#f4e6ff"),78)
	var target := pet(r.id,860,91,143,true)
	target.modulate = Color.WHITE.lerp(Color("#826897"),0.65-r.step*0.16)
	box(137,261,1006,510)
	var math: bool = q.subject == "math"
	box(170,287,49,49,TEAL,TEAL,14)
	icon("math" if math else "book",179,296,31)
	label(model.Catalogue.SKILLS[token.skill][0],235,285,406,52,24,TEAL,false,HORIZONTAL_ALIGNMENT_LEFT)
	btn("Listen",926,286,176,54,listen,NAVY,23)
	if math:
		label(q.title,195,342,890,54,35)
		if not q.line.is_empty():
			label(q.line,182,402,916,74,38 if q.line.length() > 20 else 49)
		if q.marks > 0:
			stars()
	else:
		var px := 32 if q.line.length() > 50 else (38 if q.line.length() > 14 else 50)
		label(q.line,191,343,898,130,px,INK,true)
		label(q.title,177,472,924,78,30,TEAL,true)
	for i in 3:
		var word: String = q.options[i]
		var px := 35 if word.length() < 11 else 26
		while FONT.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > 270:
			px -= 1
		var b := btn(word,179+312*i,564,298,90,answer.bind(i),TEAL,px)
		b.name = "RescueChoice%d" % i
		b.disabled = i in r.misses
		choices.append(b)
	var guidance := "Choose an answer."
	if token.get("aid",false):
		guidance = "Count the objects, then check the choices." if math and q.marks > 0 else "Work through one part at a time."
	feedback = label(q.hint if r.hinted or r.wrong else guidance,177,673,731,77,24,INK,true)
	btn("Hint",926,682,176,56,hint,GOLD,23).name = "QuestHint"
	focus_answer()

func focus_answer():
	for choice in choices:
		if not choice.disabled:
			choice.grab_focus()
			return

func stars():
	var width := mini(64,868/int(q.marks))
	var y := 430 if token.skill == "count" else 482
	for i in q.marks:
		var x: int = 640 - width*q.marks/2 + i*width
		if token.skill == "count":
			var b := btn("",x+1,y,width-2,width-2,count_star.bind(i),Color("#f9eac2"))
			b.tooltip_text = "Mark a star"
			b.accessibility_name = "Mark star %d" % (i+1)
		var mark := icon("star",x+3,y+3,width-6)
		counted[i] = mark
		if i in d.run.marked:
			mark.modulate = Color("#6ac9a7")
		if q.split > 0 and i >= q.split:
			mark.modulate = Color("#ff9c9c")
		if i >= q.marks-q.cross:
			mark.modulate = Color("#66799672")
			label("×",x,y,width,width,30,INK)

func count_star(i: int):
	if locked:
		return
	if not model.adjust(false,token,"mark",i):
		return
	counted[i].modulate = Color("#6ac9a7") if i in d.run.marked else Color.WHITE
	app.save()
	app.chime(0)

func hint():
	if locked:
		return
	model.hint(false,token)
	feedback.text = q.hint
	app.save()

func listen():
	var phrase: String = q.title+" "+q.line if q.subject == "math" else q.line+". "+q.title
	phrase = phrase.replace("___"," blank ").replace("−"," minus ").replace("+"," plus ").replace("="," equals ")
	var decoding: bool = q.get("silent",token.skill in ["initial","rhyme"])
	if decoding:
		phrase = q.line if token.skill == "blend" else q.title
	else:
		phrase += ". Choices. "+" . ".join(q.options)
	if not app.speak(phrase):
		feedback.text = "Read the question on screen. No English voice is available."

func answer(i: int):
	if locked or choices[i].disabled:
		return
	var result: int = model.submit(false,token,i)
	if result < 0:
		return
	app.save()
	if result == 0:
		choices[i].disabled = true
		focus_answer()
		feedback.text = "Try again. "+q.hint
		app.chime(2)
		return
	locked = true
	feedback.text = "You found a light!    +1 star"
	feedback.add_theme_color_override("font_color",TEAL)
	total.text = str(d.stars)
	choices[i].add_theme_stylebox_override("normal",skin(GOLD,EDGE))
	app.chime(1)
	flash(929,160)
	get_tree().create_timer(0.85).timeout.connect(advance)

func advance():
	if is_inside_tree() and app.current == self:
		app.go("quest" if d.run.step < 4 else "meadow")

func _unhandled_key_input(event):
	if event.is_pressed() and not event.is_echo() and event.keycode in [KEY_1,KEY_2,KEY_3]:
		answer(event.keycode-KEY_1)
		get_viewport().set_input_as_handled()
