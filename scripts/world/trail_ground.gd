extends "res://scripts/world/hideout_ground.gd"
## İz sürülen kanyon: tek yol kuzeye gider, FORK'tan sonra kayanın iki yanından ikiye ayrılır.

const FORK := 0.0
const END := 26.0
const ARM := 8.0                # kolların ortadan uzaklığı

var pits: Array = []            # iz parçaları: [x, y, yön, en, boy]


func dug(x: float, y: float) -> float:
	var d: float = 0.0
	for p: Array in pits:
		var c: float = cos(p[2])
		var s: float = sin(p[2])
		var u: float = (x - p[0]) * c - (y - p[1]) * s
		var v: float = (y - p[1]) * c + (x - p[0]) * s
		d = maxf(d, 0.16 * smoothstep(0.25, 0.9, minf(p[3] * 0.5 - absf(u), p[4] * 0.5 - absf(v))))
	return d


static func middle(y: float) -> float:
	return 1.5 * sin((y + 40.0) * 0.11)


## side: -1 sol kol, 1 sağ kol.
static func arm(y: float, side: int) -> float:
	return middle(y) + side * ARM * smoothstep(FORK - 1.0, FORK + 13.0, y)


func shape(x: float, y: float) -> Vector3:
	var off: float = minf(absf(x - arm(y, -1)), absf(x - arm(y, 1)))
	var out: float = maxf(off - lerpf(4.4, 3.2, smoothstep(FORK, FORK + 8.0, y)), maxf(y - END, SOUTH - y))
	out += _fine.get_noise_2d(x * 0.8, y * 0.8) * 1.8 + _n.get_noise_2d(y * 1.6, x * 1.6) * 1.0
	var w: float = smoothstep(0.0, 6.0, out) * (12.0 + 6.0 * _n.get_noise_2d(x + 300.0, y))
	var h: float = lerpf(w, (floorf(w / 3.0) + smoothstep(0.35, 1.0, fposmod(w, 3.0) / 3.0)) * 3.0, 0.75)
	h += _fine.get_noise_2d(x, y) * 0.05
	var path: float = 1.0 - smoothstep(0.8, 3.0, off + _fine.get_noise_2d(x * 2.0, y * 2.0) * 1.4)
	return Vector3(h, path * 0.45, smoothstep(0.004, 0.05, w / 12.0))
