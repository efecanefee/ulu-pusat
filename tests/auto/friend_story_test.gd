extends SceneTree
## Arkadaş sahneleri testi: her boy seçiminde bütün destanı baştan sona sayar.
## Her bölüm tam bir kez görünmeli, resmi olmayan sayfalar listelenir.
## godot --headless --path . -s res://tests/auto/friend_story_test.gd   → "[DOST] done errors=N"

const Campaign := preload("res://scripts/progression/campaign.gd")
const FriendStory := preload("res://scripts/progression/friend_story.gd")
const StoryData := preload("res://scripts/progression/story_data.gd")


func _initialize() -> void:
	var errors := 0
	var data: Dictionary = StoryData.parse_file(FriendStory.TEXT_PATH)
	var missing := {}
	for sec in data:
		for p in data[sec]:
			if str(p[1]).strip_edges() == "":
				errors += 1
				print("[DOST] EMPTY ", sec)
			var a := "res://assets/story/" + str(p[2])
			if not ResourceLoader.exists(a + ".jpg") and not ResourceLoader.exists(a + ".png"):
				missing[p[2]] = true
	print("[DOST] sections=%d missing_art=%d %s" % [data.size(), missing.size(), str(missing.keys())])
	TranslationServer.set_locale("tr")
	for tribe in Campaign.ORDER:
		var order: Array = Campaign.tournament_order(tribe)
		var ids: Array = ["after_tribe"]
		for t in 7:
			for m in 3:
				var b: String = FriendStory.between(t, m, order)
				if b != "":
					ids.append(b)
			ids.append(Campaign.AFTER_TOURNAMENT_STORY.get(t, ""))
		ids += ["before_final", "ending_a", "ending_b", "ending_c"]
		var seen := {}
		var line := ""
		for id in ids:
			var base: Array = StoryData.get_scene(id)
			var pages: Array = FriendStory.merge(id, base, order)
			if pages.is_empty():
				errors += 1
				print("[DOST] NO PAGES ", id)
			var own := 0
			for p in pages:
				if p.size() > 3:
					seen[p[3]] = int(seen.get(p[3], 0)) + 1
				else:
					own += 1
			if own != base.size():
				errors += 1
			line += "%s:%d+%d " % [id, base.size(), pages.size() - own]
		var total := 0
		for sec in data:
			for i in (data[sec] as Array).size():
				total += 1
				var n: int = int(seen.get("%s%s_%d" % [FriendStory.PREFIX, sec, i + 1], 0))
				if n != 1:
					errors += 1
					print("[DOST] %s: %s seen %d times" % [tribe, sec, n])
		if tribe in ["pecenek", "uygur", "gokturk"]:
			print("[DOST] %s pages=%d %s" % [tribe, total, line])
	TranslationServer.set_locale("en")
	if FriendStory.between(1, 0, Campaign.tournament_order("pecenek")) != "" and not FileAccess.file_exists("res://data/story/dostlar_en.txt"):
		errors += 1
	print("[DOST] done errors=%d" % errors)
	quit(0)
