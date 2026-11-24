extends Control

const TEX_UPRIGHT_NAVY: Texture2D = preload("res://assets/ui_ux/splash/car_iso_night.png")
const TEX_UPRIGHT_SILVER: Texture2D = preload("res://assets/ui_ux/splash/car_iso_upright_silver.png")
const TEX_UPRIGHT_TAXI: Texture2D = preload("res://assets/ui_ux/splash/car_iso_upright_taxi.png")
const TEX_ONCOMING_SILVER: Texture2D = preload("res://assets/ui_ux/splash/car_iso_oncoming_silver.png")
const TEX_ONCOMING_TEAL: Texture2D = preload("res://assets/ui_ux/splash/car_iso_oncoming_teal.png")

# Lajur isometrik (2:1) di bawah building_intro_pan_bg.png (1152x2032): dalam ke kanan-atas, luar ke kiri-bawah.
const LANE_UP_START: Vector2 = Vector2(410.0, 2188.0)
const LANE_UP_END: Vector2 = Vector2(1380.0, 1712.0)

const LANE_DOWN_START: Vector2 = Vector2(1340.0, 1838.0)
const LANE_DOWN_END: Vector2 = Vector2(460.0, 2270.0)

var _aktif: bool = false
var _cars: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false

	_siapkan_kendaraan()

func _siapkan_kendaraan() -> void:
	_cars.clear()
	var specs: Array[Dictionary] = [
		{"name": "CarUp_Navy", "tex": TEX_UPRIGHT_NAVY, "dir": 1, "start_u": 0.14, "speed": 0.30, "scale": 0.86, "z": 2},
		{"name": "CarUp_Taxi", "tex": TEX_UPRIGHT_TAXI, "dir": 1, "start_u": 0.48, "speed": 0.30, "scale": 0.86, "z": 2},
		{"name": "CarUp_Silver", "tex": TEX_UPRIGHT_SILVER, "dir": 1, "start_u": 0.81, "speed": 0.30, "scale": 0.86, "z": 2},
		{"name": "CarDown_Silver", "tex": TEX_ONCOMING_SILVER, "dir": -1, "start_u": 0.10, "speed": 0.33, "scale": 0.88, "z": 4},
		{"name": "CarDown_Teal", "tex": TEX_ONCOMING_TEAL, "dir": -1, "start_u": 0.44, "speed": 0.33, "scale": 0.88, "z": 4},
		{"name": "CarDown_Silver2", "tex": TEX_ONCOMING_SILVER, "dir": -1, "start_u": 0.77, "speed": 0.33, "scale": 0.88, "z": 4},
	]
	for sp in specs:
		var spr := Sprite2D.new()
		spr.name = str(sp["name"])
		spr.texture = sp["tex"] as Texture2D
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var sc: float = float(sp["scale"])
		spr.scale = Vector2(sc, sc)
		spr.z_index = int(sp["z"])
		spr.visible = false
		add_child(spr)

		var is_up := int(sp["dir"]) > 0
		var p0 := LANE_UP_START if is_up else LANE_DOWN_START
		var p1 := LANE_UP_END if is_up else LANE_DOWN_END
		_cars.append({
			"sprite": spr,
			"dir": int(sp["dir"]),
			"p0": p0,
			"p1": p1,
			"start_u": float(sp["start_u"]),
			"u": float(sp["start_u"]),
			"speed": float(sp["speed"]),
			"pos": p0.lerp(p1, float(sp["start_u"])),
		})

func apakah_aktif() -> bool:
	return _aktif

func jumlah_mobil() -> int:
	return _cars.size()

func mulai_adegan_jalan() -> void:
	_aktif = true
	visible = true
	for car in _cars:
		var u0: float = float(car["start_u"])
		car["u"] = u0
		var pos: Vector2 = (car["p0"] as Vector2).lerp(car["p1"] as Vector2, u0)
		car["pos"] = pos
		var spr := car["sprite"] as Sprite2D
		if spr:
			spr.position = pos
			spr.visible = true
	queue_redraw()

func hentikan_adegan_jalan() -> void:
	_aktif = false
	visible = false
	for car in _cars:
		var spr := car["sprite"] as Sprite2D
		if spr:
			spr.visible = false
	queue_redraw()

func _process(delta: float) -> void:
	if not _aktif or not visible:
		return
	var dt := minf(delta, 0.05)
	for car in _cars:
		var u: float = fposmod(float(car["u"]) + dt * float(car["speed"]), 1.0)
		car["u"] = u
		var pos: Vector2 = (car["p0"] as Vector2).lerp(car["p1"] as Vector2, u)
		car["pos"] = pos
		var spr := car["sprite"] as Sprite2D
		if spr:
			spr.position = pos
			spr.visible = true
	queue_redraw()

func _draw() -> void:
	if not _aktif:
		return

	for car in _cars:
		var c: Vector2 = car["pos"]
		var is_up: bool = int(car["dir"]) > 0

		var sh_poly := PackedVector2Array([
			c + Vector2(-68.0, 14.0),
			c + Vector2(-8.0, 44.0),
			c + Vector2(72.0, 6.0),
			c + Vector2(16.0, -24.0),
		])
		draw_colored_polygon(sh_poly, Color(0.02, 0.03, 0.06, 0.45))

		if is_up:
			var beam_far := PackedVector2Array([
				c + Vector2(62.0, -16.0),
				c + Vector2(198.0, -96.0),
				c + Vector2(226.0, -52.0),
				c + Vector2(72.0, -2.0),
			])
			draw_colored_polygon(beam_far, Color(1.0, 0.87, 0.48, 0.07))

			var beam_mid := PackedVector2Array([
				c + Vector2(62.0, -15.0),
				c + Vector2(154.0, -70.0),
				c + Vector2(174.0, -40.0),
				c + Vector2(72.0, -4.0),
			])
			draw_colored_polygon(beam_mid, Color(1.0, 0.91, 0.56, 0.13))

			var beam_core := PackedVector2Array([
				c + Vector2(64.0, -13.0),
				c + Vector2(114.0, -44.0),
				c + Vector2(126.0, -26.0),
				c + Vector2(71.0, -5.0),
			])
			draw_colored_polygon(beam_core, Color(1.0, 0.96, 0.74, 0.21))

			var tail_outer := PackedVector2Array([
				c + Vector2(-66.0, 9.0),
				c + Vector2(-98.0, 24.0),
				c + Vector2(-76.0, 39.0),
				c + Vector2(-38.0, 24.0),
			])
			draw_colored_polygon(tail_outer, Color(0.95, 0.16, 0.14, 0.08))

			var tail_inner := PackedVector2Array([
				c + Vector2(-64.0, 11.0),
				c + Vector2(-84.0, 21.0),
				c + Vector2(-68.0, 31.0),
				c + Vector2(-46.0, 20.0),
			])
			draw_colored_polygon(tail_inner, Color(1.0, 0.24, 0.20, 0.14))
		else:
			var ob_far := PackedVector2Array([
				c + Vector2(-64.0, 8.0),
				c + Vector2(-212.0, 82.0),
				c + Vector2(-178.0, 114.0),
				c + Vector2(-34.0, 26.0),
			])
			draw_colored_polygon(ob_far, Color(1.0, 0.94, 0.72, 0.08))

			var ob_mid := PackedVector2Array([
				c + Vector2(-62.0, 10.0),
				c + Vector2(-162.0, 60.0),
				c + Vector2(-136.0, 86.0),
				c + Vector2(-36.0, 24.0),
			])
			draw_colored_polygon(ob_mid, Color(1.0, 0.96, 0.78, 0.14))

			var ob_core := PackedVector2Array([
				c + Vector2(-58.0, 12.0),
				c + Vector2(-114.0, 40.0),
				c + Vector2(-96.0, 56.0),
				c + Vector2(-40.0, 22.0),
			])
			draw_colored_polygon(ob_core, Color(1.0, 0.98, 0.86, 0.22))

			var ot_glow := PackedVector2Array([
				c + Vector2(62.0, -24.0),
				c + Vector2(92.0, -38.0),
				c + Vector2(102.0, -22.0),
				c + Vector2(72.0, -10.0),
			])
			draw_colored_polygon(ot_glow, Color(0.96, 0.18, 0.15, 0.12))
