extends RefCounted
## Oyun temposu (Efecan, 2026-12-06: "oyun hızı çok hızlı").
## Maç ve antrenmanda bütün oyun bu hızda akar (hareket, zıplama, kılıç, düşüş birlikte);
## his aynı kalır, yalnızca daha sakin olur. 1.0 = eski hız. Ağır çekim ve vuruş duraklaması
## bunun üstüne çarpılır. Menüler etkilenmez.
## Kullanım: const GameSpeed := preload("res://scripts/managers/game_speed.gd"); GameSpeed.SCALE

## 2026-12-29 Efecan: "oyun hızı baya hızlı" → 0.85 → 0.75.
const SCALE := 0.75
