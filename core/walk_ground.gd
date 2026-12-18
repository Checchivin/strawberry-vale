extends RefCounted

static func walkable(areas: Array[Rect2], point: Vector2) -> bool:
	return areas.any(func(area): return area.has_point(point))

static func segment(areas: Array[Rect2], a: Vector2, b: Vector2) -> bool:
	if not walkable(areas,a) or not walkable(areas,b):
		return false
	# Between rectangle edges, every point stays on the same side of each boundary.
	var cuts: Array[float] = [0.0,1.0]
	var direction := b-a
	for area in areas:
		for axis in 2:
			if is_zero_approx(direction[axis]):
				continue
			for edge in [area.position[axis],area.end[axis]]:
				var t: float = (edge-a[axis])/direction[axis]
				if t > 0.0 and t < 1.0:
					cuts.append(t)
	cuts.sort()
	for i in range(1,cuts.size()):
		if not walkable(areas,a.lerp(b,(cuts[i-1]+cuts[i])*0.5)):
			return false
	return true

static func path(areas: Array[Rect2], corners: Array[Vector2], a: Vector2, b: Vector2) -> PackedVector2Array:
	var nodes: Array[Vector2] = [a,b]
	nodes.append_array(corners)
	var graph := AStar2D.new()
	for i in nodes.size():
		graph.add_point(i,nodes[i])
		for j in i:
			if segment(areas,nodes[j],nodes[i]):
				graph.connect_points(j,i)
	return graph.get_point_path(0,1)
