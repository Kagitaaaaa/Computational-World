extends Control

const TEX_CLEAN_PATCH: Texture2D = preload("res://assets/ui_ux/splash/rooftop_mc_clean_patch.png")
const TEX_MC_BREATH: Texture2D = preload("res://assets/ui_ux/splash/rooftop_mc_breathing_sheet.png")

const WINDOW_DEFS: Array[Dictionary] = [
	{"rect": Rect2(1126, 457, 9, 10), "on": Color(0.74, 0.59, 0.46), "off": Color(0.06, 0.05, 0.11)},
	{"rect": Rect2(1079, 470, 8, 9), "on": Color(0.76, 0.61, 0.48), "off": Color(0.02, 0.02, 0.06)},
	{"rect": Rect2(1079, 434, 8, 8), "on": Color(0.72, 0.56, 0.44), "off": Color(0.02, 0.02, 0.07)},
	{"rect": Rect2(818, 475, 4, 7), "on": Color(0.73, 0.57, 0.46), "off": Color(0.09, 0.10, 0.15)},
	{"rect": Rect2(954, 288, 7, 4), "on": Color(0.82, 0.72, 0.61), "off": Color(0.15, 0.11, 0.09)},
	{"rect": Rect2(690, 406, 6, 6), "on": Color(0.77, 0.61, 0.47), "off": Color(0.22, 0.22, 0.18)},
	{"rect": Rect2(1085, 510, 3, 7), "on": Color(0.73, 0.60, 0.52), "off": Color(0.05, 0.07, 0.13)},
	{"rect": Rect2(818, 544, 4, 6), "on": Color(0.70, 0.54, 0.43), "off": Color(0.11, 0.10, 0.15)},
	{"rect": Rect2(1098, 300, 8, 5), "on": Color(0.78, 0.66, 0.57), "off": Color(0.19, 0.13, 0.15)},
	{"rect": Rect2(683, 237, 6, 3), "on": Color(0.82, 0.70, 0.58), "off": Color(0.22, 0.21, 0.16)},
	{"rect": Rect2(1115, 418, 4, 7), "on": Color(0.74, 0.58, 0.48), "off": Color(0.04, 0.06, 0.12)},
	{"rect": Rect2(924, 269, 7, 3), "on": Color(0.77, 0.65, 0.56), "off": Color(0.19, 0.17, 0.21)},
	{"rect": Rect2(1094, 391, 3, 6), "on": Color(0.70, 0.55, 0.46), "off": Color(0.06, 0.06, 0.12)},
	{"rect": Rect2(1009, 295, 5, 5), "on": Color(0.80, 0.65, 0.55), "off": Color(0.22, 0.19, 0.17)},
	{"rect": Rect2(936, 324, 4, 4), "on": Color(0.84, 0.75, 0.64), "off": Color(0.12, 0.12, 0.16)},
	{"rect": Rect2(902, 344, 5, 4), "on": Color(0.81, 0.69, 0.60), "off": Color(0.22, 0.20, 0.22)},
	{"rect": Rect2(1131, 496, 3, 4), "on": Color(0.72, 0.59, 0.50), "off": Color(0.02, 0.04, 0.10)},
	{"rect": Rect2(950, 376, 6, 3), "on": Color(0.75, 0.65, 0.57), "off": Color(0.18, 0.16, 0.19)},
	{"rect": Rect2(352, 206, 3, 3), "on": Color(0.78, 0.64, 0.53), "off": Color(0.11, 0.08, 0.14)},
	{"rect": Rect2(266, 187, 3, 3), "on": Color(0.73, 0.60, 0.50), "off": Color(0.03, 0.05, 0.11)},
]

var ambient_aktif: bool = false

var _mc_clean_patch: TextureRect = null
var _mc_breath_sprite: Sprite2D = null
var _breath_time: float = 0.0
var _breath_frame_seq: Array[int] = [0, 1, 2, 3]

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _stars: Array[Dictionary] = []
var _windows: Array[Dictionary] = []
var _shooting_stars: Array[Dictionary] = []
var _next_shoot_timer: float = 1.6
var _elapsed: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.randomize()

	_bangun_layer_mc()
	_inisialisasi_bintang()
	_inisialisasi_jendela()

func _bangun_layer_mc() -> void:
	_mc_clean_patch = TextureRect.new()
	_mc_clean_patch.name = "RooftopMCCleanPatch"
	_mc_clean_patch.texture = TEX_CLEAN_PATCH
	_mc_clean_patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mc_clean_patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mc_clean_patch.position = Vector2(380.0, 220.0)
	_mc_clean_patch.size = Vector2(180.0, 200.0)
	_mc_clean_patch.stretch_mode = TextureRect.STRETCH_KEEP
	add_child(_mc_clean_patch)

	_mc_breath_sprite = Sprite2D.new()
	_mc_breath_sprite.name = "RooftopMCBreath"
	_mc_breath_sprite.texture = TEX_MC_BREATH
	_mc_breath_sprite.hframes = 4
	_mc_breath_sprite.frame = 0
	_mc_breath_sprite.centered = false
	_mc_breath_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mc_breath_sprite.position = Vector2(380.0, 220.0)
	add_child(_mc_breath_sprite)

func _inisialisasi_bintang() -> void:
	_stars.clear()
	for i in range(42):
		var sx: float = _rng.randf_range(16.0, 1136.0)
		var sy: float = _rng.randf_range(8.0, 148.0)
		# Hindari area pojok kiri yang tertutup atap gedung dan pohon.
		if sx < 215.0 and sy > 28.0:
			sx = _rng.randf_range(235.0, 1136.0)
		var warm_tint := _rng.randf() < 0.25
		var base_col := Color(1.0, 0.94, 0.78, 1.0) if warm_tint else Color(0.84, 0.92, 1.0, 1.0)
		_stars.append({
			"pos": Vector2(floor(sx), floor(sy)),
			"size": 2.0 if _rng.randf() < 0.78 else 3.0,
			"cross": _rng.randf() < 0.24,
			"phase": _rng.randf_range(0.0, TAU),
			"speed": _rng.randf_range(1.1, 2.8),
			"base_a": _rng.randf_range(0.18, 0.42),
			"peak_a": _rng.randf_range(0.75, 1.0),
			"color": base_col,
		})

func _inisialisasi_jendela() -> void:
	_windows.clear()
	for def in WINDOW_DEFS:
		var start_on := _rng.randf() > 0.22
		var val := 1.0 if start_on else 0.0
		_windows.append({
			"rect": def["rect"],
			"on_col": def["on"],
			"off_col": def["off"],
			"value": val,
			"target": val,
			"timer": _rng.randf_range(0.4, 3.8),
			"lerp_speed": _rng.randf_range(2.2, 4.5),
			"shimmer_phase": _rng.randf_range(0.0, TAU),
		})

func mulai_ambient() -> void:
	if ambient_aktif:
		return
	ambient_aktif = true
	_next_shoot_timer = 1.4
	queue_redraw()

func hentikan_ambient() -> void:
	ambient_aktif = false
	_shooting_stars.clear()
	if _mc_breath_sprite:
		_mc_breath_sprite.frame = 0
	queue_redraw()

func picu_bintang_jatuh_sekarang() -> void:
	_spawn_shooting_star()
	queue_redraw()

func _spawn_shooting_star() -> void:
	var go_right := _rng.randf() < 0.65
	# Batasi lintasan agar tidak menumpuk di belakang teks judul.
	var start_x: float = _rng.randf_range(210.0, 520.0) if go_right else _rng.randf_range(440.0, 680.0)
	var start_y: float = _rng.randf_range(12.0, 58.0)
	var dx: float = _rng.randf_range(175.0, 255.0) * (1.0 if go_right else -1.0)
	var dy: float = _rng.randf_range(54.0, 92.0)
	_shooting_stars.append({
		"start": Vector2(start_x, start_y),
		"end": Vector2(start_x + dx, start_y + dy),
		"age": 0.0,
		"dur": _rng.randf_range(0.58, 0.82),
		"tail_len": _rng.randf_range(58.0, 92.0),
	})

func _process(delta: float) -> void:
	if not ambient_aktif or not visible:
		return

	var dt := minf(delta, 0.05)
	_elapsed += dt

	if _mc_breath_sprite:
		_breath_time += dt * 1.75
		var idx: int = int(floor(_breath_time)) % _breath_frame_seq.size()
		_mc_breath_sprite.frame = _breath_frame_seq[idx]

	for w in _windows:
		w["timer"] = float(w["timer"]) - dt
		if float(w["timer"]) <= 0.0:
			var roll := _rng.randf()
			if roll < 0.34:
				w["target"] = 0.0
			elif roll < 0.56:
				w["target"] = 0.45
			elif roll < 0.85:
				w["target"] = 1.0
			else:
				w["target"] = 1.25
			w["timer"] = _rng.randf_range(1.2, 4.6)
		w["value"] = move_toward(float(w["value"]), float(w["target"]), dt * float(w["lerp_speed"]))

	_next_shoot_timer -= dt
	if _next_shoot_timer <= 0.0:
		_spawn_shooting_star()
		_next_shoot_timer = _rng.randf_range(3.6, 7.6)

	var i := _shooting_stars.size() - 1
	while i >= 0:
		var s: Dictionary = _shooting_stars[i]
		s["age"] = float(s["age"]) + dt
		if float(s["age"]) >= float(s["dur"]):
			_shooting_stars.remove_at(i)
		i -= 1

	queue_redraw()

func _draw() -> void:
	if not ambient_aktif:
		return

	for st in _stars:
		var p: Vector2 = st["pos"]
		var sz: float = float(st["size"])
		var wave: float = 0.5 + 0.5 * sin(_elapsed * float(st["speed"]) + float(st["phase"]))
		var alpha: float = lerpf(float(st["base_a"]), float(st["peak_a"]), wave * wave)
		var col: Color = st["color"]
		col.a = alpha
		draw_rect(Rect2(p, Vector2(sz, sz)), col)
		if bool(st["cross"]) and wave > 0.72:
			var glow_col := Color(col.r, col.g, col.b, alpha * 0.48)
			draw_rect(Rect2(p + Vector2(-sz, 0.0), Vector2(sz, sz)), glow_col)
			draw_rect(Rect2(p + Vector2(sz, 0.0), Vector2(sz, sz)), glow_col)
			draw_rect(Rect2(p + Vector2(0.0, -sz), Vector2(sz, sz)), glow_col)
			draw_rect(Rect2(p + Vector2(0.0, sz), Vector2(sz, sz)), glow_col)

	for s in _shooting_stars:
		var t: float = clampf(float(s["age"]) / maxf(0.001, float(s["dur"])), 0.0, 1.0)
		var start_p: Vector2 = s["start"]
		var end_p: Vector2 = s["end"]
		var head: Vector2 = start_p.lerp(end_p, t)
		var dir: Vector2 = (end_p - start_p).normalized()
		var fade_env: float = sin(t * PI)
		var tail_len: float = float(s["tail_len"]) * (0.45 + 0.55 * fade_env)
		var steps := 16
		for k in range(steps, 0, -1):
			var frac: float = float(k) / float(steps)
			var seg_pos: Vector2 = (head - dir * (tail_len * frac)).floor()
			var seg_sz: float = 2.0 if frac > 0.35 else 3.0
			var seg_a: float = pow(1.0 - frac, 1.35) * 0.82 * fade_env
			var seg_col := Color(0.82, 0.92, 1.0, seg_a)
			draw_rect(Rect2(seg_pos, Vector2(seg_sz, seg_sz)), seg_col)
		var head_px := head.floor()
		draw_rect(Rect2(head_px - Vector2(1.0, 1.0), Vector2(5.0, 5.0)), Color(1.0, 0.95, 0.78, 0.42 * fade_env))
		draw_rect(Rect2(head_px, Vector2(3.0, 3.0)), Color(1.0, 0.99, 0.94, 0.98 * fade_env))

	for w in _windows:
		var r: Rect2 = w["rect"]
		var val: float = float(w["value"])
		var on_col: Color = w["on_col"]
		var off_col: Color = w["off_col"]
		if val <= 0.98:
			var darkness: float = clampf(1.0 - val, 0.0, 1.0)
			var c_off := Color(off_col.r, off_col.g, off_col.b, darkness * 0.92)
			draw_rect(r, c_off)
		elif val > 1.02:
			var boost: float = clampf((val - 1.0) * 1.4, 0.0, 0.55)
			var shimmer: float = 0.85 + 0.15 * sin(_elapsed * 4.0 + float(w["shimmer_phase"]))
			var c_hi := Color(minf(1.0, on_col.r + 0.16), minf(1.0, on_col.g + 0.14), minf(1.0, on_col.b + 0.06), boost * shimmer)
			draw_rect(r, c_hi)
			draw_rect(r.grow(1.0), Color(1.0, 0.82, 0.45, boost * 0.22 * shimmer))

