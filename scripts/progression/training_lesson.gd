extends Resource
## Antrenman dersi: tek bir hedefi olan kısa alıştırma.
## Dersler data/training/*.tres dosyalarında durur; Godot'da çift tıklayıp düzenlenebilir.
## Hikâye modu (ileride) bu dersleri "eğitim" bölümü olarak sırayla açabilir:
## TrainingManager her ders bitince lesson_completed(lesson_id) sinyali yayar ve
## ilerlemeyi user://progress.cfg dosyasına yazar.

enum Goal {
	FREE,        ## Hedef yok, serbest çalışma.
	HITS,        ## Kukla'ya en az min_speed hızla goal_value kez vur.
	KNOCKDOWNS,  ## Kuklayı goal_value kez yere yık.
	BLOCKS,      ## Kuklanın saldırılarını sağ tıkla goal_value kez karşıla.
	AIR_HITS,    ## Havadayken (trambolinden kalkmışken) goal_value kez vur.
	POINTS,      ## Maçtaki gibi goal_value puan topla (temiz vuruş +1, güçlü +2).
}

enum Dummy {
	STILL,    ## Kukla hiçbir şey yapmaz.
	GUARD,    ## Kukla sürekli savunmada durur.
	ATTACK,   ## Kukla saldırır ama hiç savunmaz.
	FULL_AI,  ## Tam yapay zekâ (maçtaki gibi).
}

## Kalıcı kimlik (kayıt ve hikâye bağlantısı için; değiştirme).
@export var id: String = "ders"
@export var title: String = "Ders"
@export_multiline var description: String = ""
@export var goal: Goal = Goal.FREE
@export var goal_value: int = 5
## HITS ve AIR_HITS için en düşük vuruş hızı (px/sn). Güçlü vuruş ~700+.
@export var min_speed: float = 0.0
@export var dummy: Dummy = Dummy.STILL
## Kukla yapay zekâsı açıkken tepki süresi (sn); yüksek = daha kolay.
@export var dummy_reaction_time: float = 0.35
