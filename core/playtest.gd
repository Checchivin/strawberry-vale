extends RefCounted

const FLAGS = {"--sample-adventure":"sample","--controller-check":"controller"}
const LABELS = {"sample":"Sample adventure","controller":"Controller check"}
const SOURCES = {"sample":"family-pickup-v9.json","controller":"controller-home-v9.json"}

static func mode_from(args: PackedStringArray) -> String:
	var found := ""
	for argument in args:
		if FLAGS.has(argument):
			if found != "" and found != FLAGS[argument]:
				return "!conflict"
			found = FLAGS[argument]
	return found

static func seed(store, mode: String) -> Dictionary:
	var name: String = SOURCES[mode]
	var packaged := "res://content/playtest/"+name
	var source := packaged if FileAccess.file_exists(packaged) else "res://tests/fixtures/"+name
	return store.read(source)
