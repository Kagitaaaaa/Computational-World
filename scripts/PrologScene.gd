extends Node2D

const SFX_ALARM: AudioStream = preload("res://assets/audio/sfx/alarm_jumpscare.wav")

@onready var cam: Camera2D = $Camera2D
@onready var black_rect: ColorRect = $OverlayLayer/BlackRect
@onready var flash_rect: ColorRect = $OverlayLayer/FlashRect
@onready var blurry_container: Control = $OverlayLayer/BlurryCenter
@onready var blurry_label: Label = $OverlayLayer/BlurryCenter/BlurryLabel
@onready var jumpscare_container: Control = $OverlayLayer/JumpscareCenter
@onready var jumpscare_label: Label = $OverlayLayer/JumpscareCenter/JumpscareLabel

var _sway_active: bool = false
var _sway_time: float = 0.0
var _shake_active: bool = false
var _shake_strength: float = 0.0
var _base_cam_pos: Vector2 = Vector2.ZERO
var _base_jumpscare_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	Global.sedang_cutscene = true
	ScoreManager.set_jeda_cutscene(true)

	if cam:
		_base_cam_pos = cam.position
	if jumpscare_label:
		_base_jumpscare_pos = jumpscare_label.position
	if black_rect:
		black_rect.visible = true
		black_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	if flash_rect:
		flash_rect.visible = false
		flash_rect.color = Color(1.0, 0.92, 0.85, 0.0)
	if blurry_container:
		blurry_container.visible = false
	if jumpscare_container:
		jumpscare_container.visible = false

	_terapkan_shader_blur_pada_teks()
	_jalankan_prolog()

func _exit_tree() -> void:
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)

func _terapkan_shader_blur_pada_teks() -> void:
	if blurry_label == null:
		return
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float blur_amount = 1.6;
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * blur_amount;
	vec4 col = vec4(0.0);
	col += texture(TEXTURE, UV + vec2(-px.x, -px.y)) * 0.1;
	col += texture(TEXTURE, UV + vec2(0.0, -px.y)) * 0.12;
	col += texture(TEXTURE, UV + vec2(px.x, -px.y)) * 0.1;
	col += texture(TEXTURE, UV + vec2(-px.x, 0.0)) * 0.12;
	col += texture(TEXTURE, UV) * 0.16;
	col += texture(TEXTURE, UV + vec2(px.x, 0.0)) * 0.12;
	col += texture(TEXTURE, UV + vec2(-px.x, px.y)) * 0.1;
	col += texture(TEXTURE, UV + vec2(0.0, px.y)) * 0.12;
	col += texture(TEXTURE, UV + vec2(px.x, px.y)) * 0.1;
	COLOR = col * COLOR;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	blurry_label.material = mat

func _process(delta: float) -> void:
	if _sway_active and blurry_container:
		_sway_time += delta
		blurry_container.position.x = sin(_sway_time * 1.9) * 14.0
		blurry_container.position.y = cos(_sway_time * 1.4) * 6.0
		blurry_container.modulate.a = 0.58 + 0.25 * sin(_sway_time * 2.5)

	if _shake_active:
		var ox := randf_range(-_shake_strength, _shake_strength)
		var oy := randf_range(-_shake_strength, _shake_strength)
		if cam:
			cam.offset = Vector2(ox, oy)
		if jumpscare_container:
			jumpscare_container.position = Vector2(ox * 1.2, oy * 1.2)
	else:
		if cam and cam.offset != Vector2.ZERO:
			cam.offset = Vector2.ZERO
		if jumpscare_container and jumpscare_container.position != Vector2.ZERO:
			jumpscare_container.position = Vector2.ZERO

func _mulai_screen_shake(durasi: float, kekuatan: float) -> void:
	_shake_active = true
	_shake_strength = kekuatan
	var tw := create_tween()
	tw.tween_property(self, "_shake_strength", 0.0, durasi).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	_shake_active = false
	_shake_strength = 0.0

func _tampilkan_teks_samar(teks: String) -> void:
	if blurry_label == null or blurry_container == null:
		return
	blurry_label.text = teks
	blurry_container.visible = true
	_sway_active = true

func _sembunyikan_teks_samar() -> void:
	_sway_active = false
	if blurry_container:
		blurry_container.visible = false

func _jalankan_prolog() -> void:
	await get_tree().create_timer(0.5).timeout
	if not is_inside_tree():
		return

	# 1. Tahap Gelap Gulita + Panggilan Mamah Samar/Blur Bergoyang Pelan (tanpa potret agar gelap bersih)
	_tampilkan_teks_samar("Saaa... yaaang... baa... nguuun...")
	await Global.jalankan_dialog_baris("Mamah (???)", "Saaa... yaaang... baa... nguuun...", "", false)
	if not is_inside_tree():
		return

	_sembunyikan_teks_samar()
	await Global.jalankan_dialog_baris("MC", "Mmmm....", "", false)
	if not is_inside_tree():
		return

	_tampilkan_teks_samar("Banguuun... sudah jam berapa iniii...")
	await Global.jalankan_dialog_baris("Mamah", "Banguuun... sudah jam berapa iniii...", "", false)
	if not is_inside_tree():
		return

	_sembunyikan_teks_samar()
	await Global.jalankan_dialog_baris("MC", "Hmmm... lima menit lagi, Mah...", "", false)
	if not is_inside_tree():
		return

	# 2. JUMPSCARE: Screen Shake + Teks Raksasa + SFX Alarm/Teriakan
	await get_tree().create_timer(0.25).timeout
	if not is_inside_tree():
		return

	Global.mainkan_sfx(SFX_ALARM, 1.0)
	if jumpscare_container and jumpscare_label:
		jumpscare_label.text = "BANGUN!!\nNANTI KAMU TELAT IKUT TES!!"
		jumpscare_container.visible = true
		jumpscare_container.scale = Vector2(0.7, 0.7)
		var tw_pop := create_tween()
		tw_pop.tween_property(jumpscare_container, "scale", Vector2(1.06, 1.06), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_pop.tween_property(jumpscare_container, "scale", Vector2.ONE, 0.08)

	if flash_rect:
		flash_rect.visible = true
		flash_rect.color = Color(1.0, 0.25, 0.20, 0.45)
		var tw_fl := create_tween()
		tw_fl.tween_property(flash_rect, "color:a", 0.0, 0.35)
		tw_fl.tween_callback(func(): flash_rect.visible = false)

	_mulai_screen_shake(0.65, 20.0)
	await Global.jalankan_dialog_baris("Mamah", "BANGUN!! NANTI KAMU TELAT IKUT TES!!", "", false)
	if not is_inside_tree():
		return

	if jumpscare_container:
		jumpscare_container.visible = false

	_mulai_screen_shake(0.25, 8.0)
	await Global.jalankan_dialog_baris("MC", "Hah?! Astaga!!")
	if not is_inside_tree():
		return

	# 3. BGM Mulai Diputar (Tanpa Visualisasi Kamar, tetap layar gelap bersih)
	Global.mainkan_bgm()
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree():
		return

	await Global.jalankan_dialog_baris("MC (Dalam Hati)", "(Hari ini aku genap berusia 18 tahun.)")
	if not is_inside_tree():
		return
	await Global.jalankan_dialog_baris("MC (Dalam Hati)", "(Di dunia ini, setiap warga yang menginjak usia 18 tahun wajib mengikuti Tes Penentuan di gedung pusat.)")
	if not is_inside_tree():
		return
	await Global.jalankan_dialog_baris("MC (Dalam Hati)", "(Tes ini menguji bagaimana cara kita berpikir dan menyelesaikan berbagai rintangan...)")
	if not is_inside_tree():
		return
	await Global.jalankan_dialog_baris("MC (Dalam Hati)", "(Dari hasil tes hari inilah, jalur karir dan masa depanku akan ditentukan!)")
	if not is_inside_tree():
		return

	# 4. Pamit Berangkat
	await Global.jalankan_dialog_baris("MC", "Mah, aku berangkat dulu ya! Doain lancar!")
	if not is_inside_tree():
		return

	await Global.jalankan_dialog_baris("Mamah", "Iya, hati-hati di jalan ya! Jangan sampai salah masuk ruangan!", "mc")
	if not is_inside_tree():
		return

	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)
	await Global.transisi_ke_scene("res://scenes/levels/lobby/lobby_room.tscn", "Spawn_Masuk", 0.45)
