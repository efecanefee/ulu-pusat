extends SceneTree
## 3D sahnelerin kurulurken okuduğu doku, model ve sesleri data/world/onden_yukle.json'a yazar; yükleme ekranı bunları arkada okur.
## Sahneye yeni dosya eklenince bir kez çalıştır (eski liste oyunu bozmaz, yalnızca açılış biraz takılır):
##   godot --headless --path . -s res://tests/auto/onden_yukle.gd

const OUT := "res://data/world/onden_yukle.json"
const SCENES := ["caravan_road", "camp", "uygur_village", "trail", "hideout", "hun_visit"]


func _initialize() -> void:
	_run.call_deferred()


func _files(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".import"):
			out.append(dir + "/" + f.trim_suffix(".import"))
		elif f.get_extension() in ["tscn", "res", "tres", "gdshader"]:
			out.append(dir + "/" + f)
	for s in DirAccess.get_directories_at(dir):
		_files(dir + "/" + s, out)


func _run() -> void:
	var all: Array = []
	_files("res://assets", all)
	var table: Dictionary = {}
	for s: String in SCENES:
		var path: String = "res://scenes/world/%s.tscn" % s
		if not ResourceLoader.exists(path):
			continue
		var scene: PackedScene = load(path)
		var before: Array = all.filter(func(f: String) -> bool: return ResourceLoader.has_cached(f))
		var n: Node = scene.instantiate()
		root.add_child(n)
		current_scene = n
		for i in 3:
			await process_frame
		table[path] = all.filter(func(f: String) -> bool: return ResourceLoader.has_cached(f) and not before.has(f))
		n.free()
		scene = null
		(load("res://scripts/world/world_kit.gd") as GDScript).call("clear")
		await process_frame
		print("[ONDEN] ", s, " ", table[path].size())
	DirAccess.make_dir_recursive_absolute("res://data/world")
	FileAccess.open(OUT, FileAccess.WRITE).store_string(JSON.stringify(table, "\t"))
	quit()
