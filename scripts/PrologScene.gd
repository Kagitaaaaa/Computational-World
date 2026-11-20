extends Node2D

const SFX_ALARM: AudioStream = preload("res://assets/audio/sfx/alarm_jumpscare.wav")

@onready var cam: Camera2D = $Camera2D
@onready var black_rect: ColorRect = $OverlayLayer/BlackRect
@onready var flash_rect: ColorRect = $OverlayLayer/FlashRect
@onready var blurry_container: Control = $OverlayLayer/BlurryCenter
@onready var blurry_label: Label = $OverlayLayer/BlurryCenter/BlurryLabel
@onready var jumpscare_container: Control = $OverlayLayer/JumpscareCenter
@onready var jumpscare_label: Label = $OverlayLayer/JumpscareCenter/JumpscareLabel
@onready var btn_skip: Button = get_node_or_null("SkipLayer/SkipMargin/BtnSkip")
@onready var popup_konfirmasi_skip: Control = get_node_or_null("SkipLayer/PopupKonfirmasiSkip")

var _sway_active: bool = false
var _sway_time: float = 0.0
var _shake_active: bool = false
var _shake_strength: float = 0.0
var _base_cam_pos: Vector2 = Vector2.ZERO
var _base_jumpscare_pos: Vector2 = Vector2.ZERO
var _konfirmasi_terbuka: bool = false
var _prolog_dilewati: bool = false
var _sedang_transisi_lobby: bool = false
var _tween_popup: Tween = null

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

	_siapkan_skip_ui()
	_terapkan_shader_blur_pada_teks()
	_jalankan_prolog()

func _exit_tree() -> void:
	if get_tree() and get_tree().paused:
		get_tree().paused = false
	var db := Global.dapatkan_dialogue_box()
	if db and db.has_method("set_input_terjeda"):
		db.set_input_terjeda(false)
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)

func _siapkan_skip_ui() -> void:
	if btn_skip:
		btn_skip.add_to_group("dialog_passthrough_button")
		btn_skip.visible = true
		if not btn_skip.pressed.is_connected(_on_btn_skip_pressed):
			btn_skip.pressed.connect(_on_btn_skip_pressed)

	if popup_konfirmasi_skip == null:
		return
	popup_konfirmasi_skip.visible = false

	var panel := popup_konfirmasi_skip.get_node_or_null("Center/Susun/Panel") as PanelContainer
	var lbl_judul := popup_konfirmasi_skip.get_node_or_null("Center/Susun/Panel/VBox/Judul") as Label
	var lbl_pesan := popup_konfirmasi_skip.get_node_or_null("Center/Susun/Panel/VBox/Pesan") as Label
	var btn_batal := popup_konfirmasi_skip.get_node_or_null("Center/Susun/Tombol/BtnKembali") as Button
	var btn_lewati := popup_konfirmasi_skip.get_node_or_null("Center/Susun/Tombol/BtnKeluar") as Button

	if panel:
		panel.custom_minimum_size = Vector2(680, 360)
	if lbl_judul:
		lbl_judul.text = "LEWATI PROLOG"
	if lbl_pesan:
		lbl_pesan.custom_minimum_size = Vector2(560, 0)
		lbl_pesan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_pesan.add_theme_font_size_override("font_size", 40)
		lbl_pesan.text = "Lewati cerita prolog dan langsung masuk ke Lobby?"
	if btn_batal:
		btn_batal.text = "BATAL"
		btn_batal.focus_mode = Control.FOCUS_ALL
		var sc_esc := Shortcut.new()
		var ev_esc := InputEventKey.new()
		ev_esc.physical_keycode = KEY_ESCAPE
		sc_esc.events = [ev_esc]
		btn_batal.shortcut = sc_esc
		btn_batal.shortcut_in_tooltip = false
		if not btn_batal.pressed.is_connected(_tutup_konfirmasi_skip):
			btn_batal.pressed.connect(_tutup_konfirmasi_skip)
	if btn_lewati:
		btn_lewati.text = "LEWATI"
		btn_lewati.focus_mode = Control.FOCUS_ALL
		if not btn_lewati.pressed.is_connected(_konfirmasi_skip_ya):
			btn_lewati.pressed.connect(_konfirmasi_skip_ya)

func _on_btn_skip_pressed() -> void:
	if _konfirmasi_terbuka or _prolog_dilewati or _sedang_transisi_lobby or popup_konfirmasi_skip == null:
		return
	_konfirmasi_terbuka = true
	Global.mainkan_ui_sfx("ui_open", -2.0)

	var db := Global.dapatkan_dialogue_box()
	if db and db.has_method("set_input_terjeda"):
		db.set_input_terjeda(true)

	get_tree().paused = true
	if btn_skip:
		btn_skip.visible = false

	var isi := popup_konfirmasi_skip.get_node_or_null("Center") as Control
	popup_konfirmasi_skip.visible = true
	popup_konfirmasi_skip.modulate.a = 0.0
	if isi:
		isi.pivot_offset = get_viewport_rect().size * 0.5
		isi.scale = Vector2(0.86, 0.86)

	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()
	_tween_popup = create_tween().set_parallel(true)
	_tween_popup.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_popup.tween_property(popup_konfirmasi_skip, "modulate:a", 1.0, 0.15)
	if isi:
		_tween_popup.tween_property(isi, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var btn_batal := popup_konfirmasi_skip.get_node_or_null("Center/Susun/Tombol/BtnKembali") as Button
	if btn_batal:
		btn_batal.grab_focus()

func _tutup_konfirmasi_skip() -> void:
	if not _konfirmasi_terbuka or _prolog_dilewati:
		return
	_konfirmasi_terbuka = false
	Global.mainkan_ui_sfx("ui_close", -2.0)

	var isi := popup_konfirmasi_skip.get_node_or_null("Center") as Control
	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()
	_tween_popup = create_tween().set_parallel(true)
	_tween_popup.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_popup.tween_property(popup_konfirmasi_skip, "modulate:a", 0.0, 0.12)
	if isi:
		_tween_popup.tween_property(isi, "scale", Vector2(0.9, 0.9), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_popup.chain().tween_callback(func() -> void:
		if not is_inside_tree():
			return
		popup_konfirmasi_skip.visible = false
		if btn_skip and not _prolog_dilewati and not _sedang_transisi_lobby:
			btn_skip.visible = true
		get_tree().paused = false
		var db := Global.dapatkan_dialogue_box()
		if db and db.has_method("set_input_terjeda"):
			db.set_input_terjeda(false)
	)

func _konfirmasi_skip_ya() -> void:
	if _prolog_dilewati or _sedang_transisi_lobby:
		return
	_prolog_dilewati = true
	_konfirmasi_terbuka = false
	_sedang_transisi_lobby = true

	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()
	if popup_konfirmasi_skip:
		popup_konfirmasi_skip.visible = false
	if btn_skip:
		btn_skip.visible = false

	_sway_active = false
	_shake_active = false
	_shake_strength = 0.0
	if cam:
		cam.offset = Vector2.ZERO
	if blurry_container:
		blurry_container.visible = false
	if jumpscare_container:
		jumpscare_container.visible = false
	if flash_rect:
		flash_rect.visible = false

	get_tree().paused = false
	var db := Global.dapatkan_dialogue_box()
	if db and db.has_method("tutup_dialog_paksa"):
		db.tutup_dialog_paksa()

	Global.mainkan_bgm()
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)
	await Global.transisi_ke_scene("res://scenes/levels/lobby/lobby_room.tscn", "Spawn_Masuk", 0.45)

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
	await get_tree().create_timer(0.5, false).timeout
	if not is_inside_tree() or _prolog_dilewati:
		return

	_tampilkan_teks_samar("Saaa... yaaang... baa... nguuun...")
	await Global.jalankan_dialog_baris("Mamah (???)", "Saaa... yaaang... baa... nguuun...", "", false)
	if not is_inside_tree() or _prolog_dilewati:
		return

	_sembunyikan_teks_samar()
	await Global.jalankan_dialog_baris("MC", "Mmmm....", "", false)
	if not is_inside_tree() or _prolog_dilewati:
		return

	_tampilkan_teks_samar("Banguuun... sudah jam berapa iniii...")
	await Global.jalankan_dialog_baris("Mamah", "Banguuun... sudah jam berapa iniii...", "", false)
	if not is_inside_tree() or _prolog_dilewati:
		return

	_sembunyikan_teks_samar()
	await Global.jalankan_dialog_baris("MC", "Hmmm... lima menit lagi, Mah...", "", false)
	if not is_inside_tree() or _prolog_dilewati:
		return

	await get_tree().create_timer(0.25, false).timeout
	if not is_inside_tree() or _prolog_dilewati:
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
	if not is_inside_tree() or _prolog_dilewati:
		return

	if jumpscare_container:
		jumpscare_container.visible = false

	_mulai_screen_shake(0.25, 8.0)
	await Global.jalankan_dialog_baris("MC", "Hah?! Astaga!!")
	if not is_inside_tree() or _prolog_dilewati:
		return

	Global.mainkan_bgm()
	await get_tree().create_timer(0.35, false).timeout
	if not is_inside_tree() or _prolog_dilewati:
		return

	await Global.jalankan_dialog_baris("MC (Dalam Hati)", "(Hari ini aku genap berusia 18 tahun.)")
	if not is_inside_tree() or _prolog_dilewati:
		return
	await Global.jalankan_dialog_baris("MC (Dalam Hati)", "(Di dunia ini, setiap warga yang menginjak usia 18 tahun wajib mengikuti Tes Penentuan di gedung pusat.)")
	if not is_inside_tree() or _prolog_dilewati:
		return
	await Global.jalankan_dialog_baris("MC (Dalam Hati)", "(Tes ini menguji bagaimana cara kita berpikir dan menyelesaikan berbagai rintangan...)")
	if not is_inside_tree() or _prolog_dilewati:
		return
	await Global.jalankan_dialog_baris("MC (Dalam Hati)", "(Dari hasil tes hari inilah, jalur karir dan masa depanku akan ditentukan!)")
	if not is_inside_tree() or _prolog_dilewati:
		return

	await Global.jalankan_dialog_baris("MC", "Mah, aku berangkat dulu ya! Doain lancar!")
	if not is_inside_tree() or _prolog_dilewati:
		return

	await Global.jalankan_dialog_baris("Mamah", "Iya, hati-hati di jalan ya! Jangan sampai salah masuk ruangan!", "mc")
	if not is_inside_tree() or _prolog_dilewati:
		return

	_sedang_transisi_lobby = true
	if btn_skip:
		btn_skip.visible = false
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)
	await Global.transisi_ke_scene("res://scenes/levels/lobby/lobby_room.tscn", "Spawn_Masuk", 0.45)
