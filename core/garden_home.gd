extends RefCounted

const POST = preload("res://core/delivery.gd")
const GROUND = preload("res://core/walk_ground.gd")
const SCENE = preload("res://ui/garden.tscn")
const REACTIONS = [
	"The daisies open toward you.","A little swirl rises from the toadstools.",
	"A ripple spreads across the pond.","The crystals catch a stripe of light.",
	"The lantern gives a warm blink.","A little feather drifts from the birdhouse.",
	"An apple peeks out from the leaves.","A blossom petal floats to the grass.",
	"The flag tips in a gentle breeze.","A star glints on the statue."
]

static func garland(stars: int) -> Array:
	var sections := []
	for section in 5:
		sections.append(clampi(stars-section*7,0,7))
	return sections

static func residents(wins: Array, hero: int) -> Array:
	var present := [0]
	for i in wins.size():
		if wins[i] > 0:
			present.append(i+1)
	present.erase(hero)
	return present

static func souvenirs(d: Dictionary) -> Dictionary:
	var cards := []
	for home in POST.CONTENT.data.destinations:
		if home.stamp in d.post.stamps:
			cards.append(home.id)
	return {"lantern":d.village.lamp,"chime":"chime" in d.rain.built,"raft":"raft" in d.rain.built,
		"postcards":cards,"concert":d.marsh.concert if not d.marsh.awards.is_empty() else ""}

static func candidate_gift(d: Dictionary, bed: int, gift: int) -> Array:
	if bed < 0 or bed >= d.garden.size() or d.wins[bed] == 0 or gift not in [bed*2,bed*2+1]:
		return []
	var result: Array = d.garden.duplicate()
	result[bed] = gift
	return result

static func areas(world: Node2D) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for rect in world.get_node("Walkable").get_children():
		result.append(rect.get_rect())
	return result

static func corners(world: Node2D) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for point in world.get_node("Waypoints").get_children():
		result.append(point.position)
	return result

static func approaches(world: Node2D) -> Dictionary:
	var result := {}
	for mark in world.get_node("Landmarks").get_children():
		result[String(mark.name)] = mark.position+mark.get_node("Approach").position
	return result
