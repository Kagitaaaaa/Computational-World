extends Control

const TEX_CLOUD_FAR: Texture2D = preload("res://assets/ui_ux/credits/cloud_band_far.png")
const TEX_CLOUD_MID: Texture2D = preload("res://assets/ui_ux/credits/cloud_band_mid.png")
const TEX_CLOUD_NEAR: Texture2D = preload("res://assets/ui_ux/credits/cloud_band_near.png")

const TILE_WIDTH: float = 1152.0
const SKY_HEIGHT: float = 1296.0

var _elapsed: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _twinkle_stars: Array[Dictionary] = []
var _cloud_rows: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.seed = 20261122
	_inisialisasi_bintang_kelip()
	_inisialisasi_layer_awan()

func _inisialisasi_bintang_kelip() -> void:
	_twinkle_stars.clear()
	for i in range(78):
		var sx: float = floor(_rng.randf_range(12.0, TILE_WIDTH - 12.0))
		var sy: float = floor(_rng.randf_range(14.0, SKY_HEIGHT - 18.0))
		var is_warm: bool = _rng.randf() < 0.22
		var base_col := Color(1.0, 0.96, 0.84, 1.0) if is_warm else Color(0.84, 0.93, 1.0, 1.0)
		_twinkle_stars.append({
			"pos": Vector2(sx, sy),
			"size": 1.0 if _rng.randf() < 0.55 else 2.0,
			"sparkle": _rng.randf() < 0.16,
			"phase": _rng.randf_range(0.0, TAU),
			"speed": _rng.randf_range(1.2, 3.0),
			"min_a": _rng.randf_range(0.10, 0.28),
			"max_a": _rng.randf_range(0.68, 0.96),
			"color": base_col,
		})

func _inisialisasi_layer_awan() -> void:
	_cloud_rows = [
		{"tex": TEX_CLOUD_FAR,  "y": 42.0,   "offset": 40.0,  "speed": 9.0,  "alpha": 0.86, "bob_amp": 2.0, "bob_spd": 0.45, "phase": 0.2},
		{"tex": TEX_CLOUD_MID,  "y": 212.0,  "offset": 0.0,   "speed": 15.0, "alpha": 0.95, "bob_amp": 2.5, "bob_spd": 0.35, "phase": 1.4},
		{"tex": TEX_CLOUD_NEAR, "y": 472.0,  "offset": 140.0, "speed": 21.5, "alpha": 0.88, "bob_amp": 3.0, "bob_spd": 0.50, "phase": 2.7},
		{"tex": TEX_CLOUD_FAR,  "y": 668.0,  "offset": 480.0, "speed": 10.5, "alpha": 0.86, "bob_amp": 2.0, "bob_spd": 0.42, "phase": 3.9},
		{"tex": TEX_CLOUD_MID,  "y": 830.0,  "offset": 250.0, "speed": 16.5, "alpha": 0.95, "bob_amp": 2.5, "bob_spd": 0.38, "phase": 4.8},
		{"tex": TEX_CLOUD_NEAR, "y": 1018.0, "offset": 590.0, "speed": 23.0, "alpha": 0.72, "bob_amp": 2.0, "bob_spd": 0.48, "phase": 5.5},
	]

func jumlah_layer_awan() -> int:
	return _cloud_rows.size()

func _process(delta: float) -> void:
	if not visible:
		return
	var dt: float = minf(delta, 0.05)
	_elapsed += dt
	for row in _cloud_rows:
		row["offset"] = fposmod(float(row["offset"]) + float(row["speed"]) * dt, TILE_WIDTH)
	queue_redraw()

func _draw() -> void:
	for st in _twinkle_stars:
		var p: Vector2 = st["pos"]
		var sz: float = float(st["size"])
		var wave: float = 0.5 + 0.5 * sin(_elapsed * float(st["speed"]) + float(st["phase"]))
		var alpha: float = lerpf(float(st["min_a"]), float(st["max_a"]), wave * wave)
		var col: Color = st["color"]
		col.a = alpha
		draw_rect(Rect2(p, Vector2(sz, sz)), col)
		if bool(st["sparkle"]) and wave > 0.68:
			var glow := Color(col.r, col.g, col.b, alpha * 0.44)
			var arm: float = sz
			draw_rect(Rect2(p + Vector2(-arm, 0.0), Vector2(sz, sz)), glow)
			draw_rect(Rect2(p + Vector2(arm, 0.0), Vector2(sz, sz)), glow)
			draw_rect(Rect2(p + Vector2(0.0, -arm), Vector2(sz, sz)), glow)
			draw_rect(Rect2(p + Vector2(0.0, arm), Vector2(sz, sz)), glow)

	for row in _cloud_rows:
		var tex := row["tex"] as Texture2D
		if tex == null:
			continue
		var tex_sz: Vector2 = tex.get_size()
		var x0: float = floor(float(row["offset"]))
		var y_bob: float = floor(sin(_elapsed * float(row["bob_spd"]) + float(row["phase"])) * float(row["bob_amp"]))
		var y0: float = float(row["y"]) + y_bob
		var mod_col := Color(1.0, 1.0, 1.0, float(row["alpha"]))
		draw_texture_rect(tex, Rect2(Vector2(x0 - TILE_WIDTH, y0), tex_sz), false, mod_col)
		draw_texture_rect(tex, Rect2(Vector2(x0, y0), tex_sz), false, mod_col)
