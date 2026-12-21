extends RefCounted

const Marsh = preload("res://core/moonbridge.gd")
const Flow = preload("res://core/quest_flow.gd")
const Adventure = preload("res://core/adventure.gd")

static func finish(m: Dictionary):
	var r := Marsh.active_round(m)
	for note in Marsh.expected(r):
		Marsh.play(m,note)
	var stock: Array = Marsh.layout(r).stock
	var fit: Array = Flow.combinations(stock,Marsh.remaining(r)).keys()[0]
	for length in fit:
		var piece := 0
		while stock[piece] != length or piece in r.pieces:
			piece += 1
		Marsh.place(r,piece)
	Marsh.repair(m)

static func prepare(p: Dictionary, reading: int, math: int):
	p.reading.mode = reading
	p.math.mode = math
	Marsh.start(p.marsh,p)
	finish(p.marsh)
	Marsh.perform(p.marsh,"shell")
	Marsh.start(p.marsh,p,true)
	finish(p.marsh)
