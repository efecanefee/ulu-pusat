extends SceneTree
## "Destan" düğmesi: ayar "3D" ise 3D açılış, "Resimli" ise resimli açılış başlar; yarıda kalan açılış menüden sürer.
## Ekran kartı gerekir (headless değil):  xvfb-run godot --path . -s res://tests/auto/opening_start_test.gd
## Son satır: [BASLANGIC] done errors=N

var errors: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("[BASLANGIC] ", "tamam  " if ok else "HATA   ", what)
	if not ok:
		errors += 1


func _menu() -> Node:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	for i in 5:
		await process_frame
	return current_scene


func _has(menu: Node, text: String) -> bool:
	for b: Button in menu.find_children("*", "Button", true, false):
		if b.text == text:
			return true
	return false


## Beklenen sahne açılana kadar (en çok 90 sn) bekler.
func _wait(path: String) -> bool:
	var end: int = Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < end:
		if current_scene and current_scene.scene_file_path == path:
			return true
		await process_frame
	return false


func _run() -> void:
	var st: Node = root.get_node("Settings")
	var o: GDScript = load("res://scripts/world/opening/opening.gd")
	var camp: GDScript = load("res://scripts/progression/campaign.gd")
	st.opening_pictures = false
	_check(o.wanted() == (RenderingServer.get_current_rendering_method() == "forward_plus"), "zayıf ekran kartında resimli açılış")
	o.any_card = true
	o.clear_save()
	var m: Node = await _menu()
	_check(not _has(m, "3D açılış (deneme)") and not _has(m, "3D açılışa devam et"), "menüde deneme düğmesi yok")
	st.opening_pictures = true
	m._new_campaign()
	_check(await _wait(camp.STORY_SCENE) and camp.story_id == "intro", "Resimli: resimli açılış")
	st.opening_pictures = false
	m = await _menu()
	m._new_campaign()
	_check(await _wait(o.SCENE) and current_scene.index == 0, "3D: 3D açılış ilk sahneden")
	o._save(3)
	m = await _menu()
	_check(_has(m, "3D açılışa devam et"), "yarıda kalan açılış menüde")
	m._open_opening(o.saved())
	_check(await _wait(o.SCENE) and current_scene.index == 3, "kaldığı sahneden sürüyor")
	current_scene.finish()
	_check(await _wait(camp.TRIBE_SCENE) and o.saved() == -1, "bitince boy seçimi")
	print("[BASLANGIC] done errors=%d" % errors)
	quit(1 if errors > 0 else 0)
