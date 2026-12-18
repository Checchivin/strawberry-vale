extends RefCounted

const CONTENT = preload("res://content/field_guide.json")
const IDS = ["pip", "clover", "ripple", "button", "luna", "sunny"]

static func entry(id: int) -> Dictionary:
	if id < 0 or id >= IDS.size() or not CONTENT.data is Array or CONTENT.data.size() != IDS.size():
		return {}
	var row = CONTENT.data[id]
	if not row is Dictionary or row.get("id") != IDS[id] or row.get("friend") != id:
		return {}
	if not row.get("home") is String or row.home.is_empty() or not row.get("clue") is String:
		return {}
	if id != 0 and row.clue.is_empty():
		return {}
	if not row.get("story") is Array or row.story.size() not in [2,3]:
		return {}
	for sentence in row.story:
		if not sentence is String or sentence.is_empty():
			return {}
	return row
