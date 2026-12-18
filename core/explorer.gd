extends RefCounted

const ANIMAL = "animal"
const EXPLORER = "explorer"
const MODES = [ANIMAL, EXPLORER]
const OPTIONS = {
	"skin": {"ivory":"Warm ivory", "tan":"Peach tan", "brown":"Warm brown", "deep":"Deep brown"},
	"hair": {"side_part":"Side part", "curls":"Soft curls", "puffs":"Puff buns"},
	"coat": {"fern":"Fern", "berry":"Berry", "rain":"Rain"},
	"scarf": {"marigold":"Marigold", "plum":"Plum", "sky":"Sky"},
	"accessory": {"none":"None", "leaf":"Leaf Badge", "lantern":"Lantern Pin"}
}

static func defaults() -> Dictionary:
	return {"skin":"tan", "hair":"side_part", "coat":"fern", "scarf":"marigold", "accessory":"none"}

static func unlocked(id: String, profile: Dictionary) -> bool:
	match id:
		"none": return true
		"leaf": return profile.wins[0] > 0
		"lantern": return profile.village.lamp in ["cottage", "bridge"]
	return false

static func decode(appearance, profile: Dictionary) -> Dictionary:
	if not appearance is Dictionary or appearance.size() != OPTIONS.size():
		return {}
	var clean := {}
	for layer in OPTIONS:
		var id = appearance.get(layer)
		if not id is String or not OPTIONS[layer].has(id):
			return {}
		clean[layer] = id
	return clean if unlocked(clean.accessory, profile) else {}
