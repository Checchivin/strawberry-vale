extends SceneTree

const Store = preload("res://core/save_store.gd")
const Family = preload("res://tests/fixtures/family-pickup-v9.json")

class FaultyStore extends "res://core/save_store.gd":
	var failure := ""

	func write_bytes(path: String, bytes: PackedByteArray) -> bool:
		if failure == "write" and ".writing-" in path:
			super.write_bytes(path,bytes.slice(0,23))
			return false
		return super.write_bytes(path,bytes)

	func rename_file(from: String, to: String) -> Error:
		if failure == "backup" and ".backing-up-" in from:
			return ERR_CANT_CREATE
		if failure in ["final","interrupted"] and ".writing-" in from:
			if failure == "interrupted" and FileAccess.file_exists(to):
				DirAccess.remove_absolute(to)
			return ERR_CANT_CREATE
		if failure == "archive" and ".unreadable-" in to:
			return ERR_CANT_CREATE
		return super.rename_file(from,to)

var folder := ""
var expected: Dictionary
var updated: Dictionary
var checks := 0
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, why: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func opener(slot: String) -> Store:
	var store := Store.new()
	store.slot = slot
	return store

func exact_probe():
	var store := opener(folder.path_join("exact.json"))
	check(store.store(expected,store.slot+".tmp"),"create exact temporary-only fixture")
	var recovered := store.restore()
	var rejected := expected.duplicate(true)
	rejected.version = -1
	var refused := not store.store(rejected)
	var same := opener(store.slot).restore() == expected
	print("Recovered: ",recovered == expected,"  Rejected: ",refused,"  Survived restart: ",same)
	check(recovered == expected and refused and same,"original reproduction passes all three assertions")

func seed_file(path: String, data: Dictionary):
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()

func matrix():
	var invalid := expected.duplicate(true)
	invalid.version = -1
	for source in ["primary","tmp","bak","corrupt+tmp","corrupt+bak","none","malformed"]:
		for failure in ["write","validation","final"]:
			var path := folder.path_join(source+"-"+failure+".json")
			var store := FaultyStore.new()
			store.slot = path
			if source.begins_with("corrupt") or source == "malformed":
				seed_file(path,{"broken":true})
			if source == "malformed":
				seed_file(path+".tmp",{"bad":"tmp"})
				seed_file(path+".bak",{"bad":"backup"})
			var previous := expected
			match source:
				"primary": seed_file(path,expected)
				"tmp","corrupt+tmp": seed_file(path+".tmp",expected)
				"bak","corrupt+bak": seed_file(path+".bak",expected)
				_: previous = opener(path).restore() if source in ["none","malformed"] else expected
			var initial := opener(path)
			check(initial.restore() == previous,"recognize "+source)
			if source == "malformed":
				check("none could load" in initial.warning,"explicit warning when all copies fail")
			if source in ["tmp","bak","corrupt+tmp","corrupt+bak"]:
				check("Recovered" in initial.warning,"notice for "+source)
			store.failure = failure
			check(not store.store(invalid if failure == "validation" else updated),"reject "+failure+" for "+source)
			check(opener(path).restore() == previous,"fresh restart after "+failure+" for "+source)
			store.failure = ""
			check(store.store(updated),"successful subsequent write "+source+" "+failure)
			check(opener(path).restore() == updated and opener(path).restore() == updated,"two exact relaunches after successful commit")
			if source.begins_with("corrupt") or source == "malformed":
				var files := DirAccess.get_files_at(folder)
				check(Array(files).any(func(name): return name.begins_with(path.get_file()+".unreadable-primary-")),"unreadable primary retained")

func interruptions():
	var path := folder.path_join("interrupted.json")
	seed_file(path,expected)
	seed_file(path+".tmp",updated)
	var faults := FaultyStore.new()
	faults.slot = path
	faults.failure = "backup"
	check(not faults.store(updated) and opener(path).restore() == expected,"failed backup promotion keeps prior main")
	faults.failure = "interrupted"
	check(not faults.store(updated) and not FileAccess.file_exists(path) and opener(path).restore() == expected,
		"case with no primary and no rollback recovers the exact previous profile")
	check(opener(path).read(path+".bak") == expected,"interrupted rename retains validated predecessor")
	var archived := folder.path_join("archive-fail.json")
	seed_file(archived,{"unreadable":"keep"})
	seed_file(archived+".tmp",expected)
	var original := FileAccess.get_file_as_bytes(archived)
	faults.slot = archived
	faults.failure = "archive"
	check(not faults.store(updated) and FileAccess.get_file_as_bytes(archived) == original and opener(archived).restore() == expected,
		"failed unreadable-file archive leaves both original and fallback")
	var ignored := folder.path_join("uncommitted.json")
	seed_file(ignored+".writing-interrupted",updated)
	seed_file(ignored+".backing-up-interrupted",expected)
	var reopened := opener(ignored)
	check(reopened.restore().run.is_empty() and "none could load" in reopened.warning,"uncommitted files are never recovery candidates")

func export_copy():
	var primary := folder.path_join("live.json")
	seed_file(primary,updated)
	var export_path := folder.path_join("My exported game.json")
	seed_file(export_path,expected)
	var original := FileAccess.get_file_as_bytes(export_path)
	var faults := FaultyStore.new()
	faults.slot = primary
	faults.failure = "final"
	check(not faults.store(updated,export_path) and FileAccess.get_file_as_bytes(export_path) == original,
		"failed export overwrite is byte-for-byte unchanged")
	var invalid := updated.duplicate(true)
	invalid.picnic = {}
	check(not faults.store(invalid,export_path) and opener(export_path).restore() == expected,"invalid export leaves previous copy")
	check(opener(primary).restore() == updated,"export failure leaves live slot untouched")
	faults.failure = ""
	check(faults.store(updated,export_path) and opener(export_path).restore() == updated,"later valid export replaces the old copy")

func run():
	folder = "user://recovery-probe-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(folder)
	expected = Store.new().decode(Family.data)
	updated = expected.duplicate(true)
	updated.picnic.active.moved = [1,1]
	updated.picnic.active.undo = [1,0]
	if expected.is_empty() or Store.new().decode(updated).is_empty():
		printerr("Invalid recovery fixture")
		quit(1)
		return
	exact_probe()
	matrix()
	interruptions()
	export_copy()
	print("Recovery: %d checks, %d failures." % [checks,failures])
	quit(1 if failures else 0)
