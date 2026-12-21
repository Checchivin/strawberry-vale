extends RefCounted

const GROUND = preload("res://core/walk_ground.gd")
const SCENE = preload("res://ui/glowreed_marsh.tscn")
const NEAR = ["ferry","bell","drum","shell","workshop"]
const ISLAND = ["concert","lily"]

static func areas(world: Node2D, repaired: bool) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for region in world.get_node("Walkable").get_children():
		if repaired or region.name != &"Moonbridge":
			result.append(region.get_rect())
	return result

static func waypoints(world: Node2D) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for point in world.get_node("Waypoints").get_children():
		result.append(point.position)
	return result

static func approaches(world: Node2D) -> Dictionary:
	var result := {}
	for point in world.get_node("InteractionPoints").get_children():
		var mark: Marker2D = point.get_node_or_null("Approach")
		if mark != null:
			result[String(point.name)] = point.position+mark.position
	return result

static func access() -> Dictionary:
	var world := SCENE.instantiate()
	var points := approaches(world)
	var corners := waypoints(world)
	var broken := areas(world,false)
	var open := areas(world,true)
	var landing: Vector2 = world.get_node("Actors/Leader").position
	world.free()
	var result := {}
	for id in points:
		result[id] = {
			"broken":not GROUND.path(broken,corners,landing,points[id]).is_empty(),
			"open":not GROUND.path(open,corners,landing,points[id]).is_empty(),
			"return":not GROUND.path(open,corners,points[id],landing).is_empty()
		}
	return result
