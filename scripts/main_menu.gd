extends Control

signal _startup_skip_triggered
signal _startup_wait_done

const SKY_PAN_START_Y: float = 1296.0
const BUILDING_PAN_START_Y: float = -2032.0
const STARTUP_SKIP_GRACE_MS: int = 180

@onready var backdrop_pan: Control = $BackdropPan
@onready var tombol_menu: Control = $TombolMenu
@onready var btn_exit: Button = $TombolMenu/HBoxContainer/BtnExit
@onready var btn_setting: Button = $TombolMenu/HBoxContainer/BtnSetting
@onready var btn_about: Button = $TombolMenu/HBoxContainer/BtnAbout
@onready var btn_certificate: Button = $TombolMenu/HBoxContainer/BtnCertificate
@onready var tittle: TextureRect = $Tittle
@onready var start: LinkButton = $Start

@onready var popup_keluar: Control = $Popups/PopupKeluar
@onready var popup_pengaturan: Control = $Popups/PopupPengaturan
@onready var popup_tentang: Control = $Popups/PopupTentang
@onready var popup_konfirmasi_timpa: Control = $Popups/PopupKonfirmasiTimpa
@onready var certificate_ui: CanvasLayer = $CertificateUI

@onready var startup_splash_layer: CanvasLayer = get_node_or_null("StartupSplashLayer")
@onready var splash_bg: ColorRect = get_node_or_null("StartupSplashLayer/SplashOverlay/BgMalam")
@onready var splash_content: Control = get_node_or_null("StartupSplashLayer/SplashOverlay/Center/ContentBox")
@onready var rooftop_ambient: Control = get_node_or_null("BackdropPan/RooftopAmbient")
@onready var street_intro_layer: Control = get_node_or_null("BackdropPan/BuildingIntroBG/StreetIntroLayer")

var _popup_aktif: Control = null
var _sertifikat_terbuka: bool = false
var _sedang_intro: bool = false
var _sedang_startup_intro: bool = false
var _startup_skip_diminta: bool = false
var _startup_start_ms: int = 0
var _focus_kembali: Control = null
var _tween_popup: Tween = null
var _tween_intro: Tween = null
var _tween_splash: Tween = null
var _tween_reveal: Tween = null

func _ready() -> void:
	for p in [popup_keluar, popup_pengaturan, popup_tentang, popup_konfirmasi_timpa]:
		if p:
			p.visible = false
	if startup_splash_layer:
		startup_splash_layer.visible = false

	_siapkan_popup_konfirmasi_timpa()

	popup_keluar.get_node("Center/Susun/Tombol/BtnKembali").pressed.connect(_on_btn_kembali_pressed)
	popup_keluar.get_node("Center/Susun/Tombol/BtnKeluar").pressed.connect(_on_btn_keluar_pressed)
	popup_pengaturan.get_node("Center/Susun/BtnTutup").pressed.connect(_on_btn_kembali_pressed)
	popup_tentang.get_node("Center/Susun/BtnTutup").pressed.connect(_on_btn_kembali_pressed)
	if popup_konfirmasi_timpa:
		popup_konfirmasi_timpa.get_node("Center/Susun/Tombol/BtnKembali").pressed.connect(_on_btn_kembali_pressed)
		popup_konfirmasi_timpa.get_node("Center/Susun/Tombol/BtnKeluar").pressed.connect(_on_konfirmasi_timpa_ya)

	if certificate_ui and certificate_ui.has_signal("certificate_closed"):
		certificate_ui.certificate_closed.connect(_on_certificate_closed)

	if ScoreManager.has_signal("sertifikat_berubah") and not ScoreManager.sertifikat_berubah.is_connected(_on_sertifikat_berubah):
		ScoreManager.sertifikat_berubah.connect(_on_sertifikat_berubah)

	if start:
		start.mouse_entered.connect(func() -> void: Global.mainkan_ui_sfx("ui_hover", -4.0, 0.03))

	var punya_arsip: bool = _punya_sertifikat_tersimpan()
	if Global.main_menu_intro_dari_credits:
		var sertifikat_diperbarui: bool = Global.main_menu_sertifikat_diperbarui
		Global.main_menu_intro_dari_credits = false
		Global.main_menu_sertifikat_diperbarui = false
		Global.startup_intro_sudah_diputar = true
		Global.sedang_startup_splash = false
		_sedang_intro = true
		_atur_ui_interaktif(false)
		_set_elemen_menu_tampil(false, 0.0)
		if btn_certificate:
			btn_certificate.visible = sertifikat_diperbarui and punya_arsip
			btn_certificate.modulate = Color.WHITE if btn_certificate.visible else Color(1.0, 1.0, 1.0, 0.0)
		if backdrop_pan:
			backdrop_pan.position = Vector2(0.0, SKY_PAN_START_Y)
		call_deferred("_mainkan_intro_dari_credits", sertifikat_diperbarui)
	elif not Global.startup_intro_sudah_diputar:
		Global.startup_intro_sudah_diputar = true
		Global.sedang_startup_splash = true
		_sedang_intro = true
		_sedang_startup_intro = true
		_startup_skip_diminta = false
		_startup_start_ms = Time.get_ticks_msec()
		_atur_ui_interaktif(false)
		_set_elemen_menu_tampil(false, 0.0)
		if btn_certificate:
			btn_certificate.visible = punya_arsip
			btn_certificate.modulate = Color.WHITE
		if backdrop_pan:
			backdrop_pan.position = Vector2(0.0, BUILDING_PAN_START_Y)
		if startup_splash_layer:
			startup_splash_layer.visible = true
		if splash_bg:
			splash_bg.visible = true
			splash_bg.modulate.a = 1.0
		if splash_content:
			splash_content.visible = true
			splash_content.modulate.a = 0.0
			splash_content.scale = Vector2(0.93, 0.93)
		if rooftop_ambient and rooftop_ambient.has_method("hentikan_ambient"):
			rooftop_ambient.hentikan_ambient()
		call_deferred("_mainkan_startup_intro")
	else:
		Global.sedang_startup_splash = false
		if backdrop_pan:
			backdrop_pan.position = Vector2.ZERO
		if btn_certificate:
			btn_certificate.visible = punya_arsip
			btn_certificate.modulate.a = 1.0
		_set_elemen_menu_tampil(true, 1.0)
		_atur_ui_interaktif(true)
		if rooftop_ambient and rooftop_ambient.has_method("mulai_ambient"):
			rooftop_ambient.mulai_ambient()
		if start:
			start.grab_focus()

func _exit_tree() -> void:
	Global.sedang_startup_splash = false
	if ScoreManager.has_signal("sertifikat_berubah") and ScoreManager.sertifikat_berubah.is_connected(_on_sertifikat_berubah):
		ScoreManager.sertifikat_berubah.disconnect(_on_sertifikat_berubah)
	for tw in [_tween_popup, _tween_intro, _tween_splash, _tween_reveal]:
		if tw and tw.is_running():
			tw.kill()

func _on_sertifikat_berubah() -> void:
	if btn_certificate and not _sedang_intro:
		btn_certificate.visible = _punya_sertifikat_tersimpan()
		btn_certificate.modulate = Color.WHITE
		btn_certificate.scale = Vector2.ONE

func _punya_sertifikat_tersimpan() -> bool:
	return ScoreManager.has_method("apakah_punya_sertifikat_tersimpan") and ScoreManager.apakah_punya_sertifikat_tersimpan()

func _siapkan_popup_konfirmasi_timpa() -> void:
	if popup_konfirmasi_timpa == null:
		return
	var panel := popup_konfirmasi_timpa.get_node_or_null("Center/Susun/Panel") as PanelContainer
	var lbl_judul := popup_konfirmasi_timpa.get_node_or_null("Center/Susun/Panel/VBox/Judul") as Label
	var lbl_pesan := popup_konfirmasi_timpa.get_node_or_null("Center/Susun/Panel/VBox/Pesan") as Label
	var btn_batal := popup_konfirmasi_timpa.get_node_or_null("Center/Susun/Tombol/BtnKembali") as Button
	var btn_yakin := popup_konfirmasi_timpa.get_node_or_null("Center/Susun/Tombol/BtnKeluar") as Button
	if panel:
		panel.custom_minimum_size = Vector2(760, 390)
	if lbl_judul:
		lbl_judul.text = "PERINGATAN"
	if lbl_pesan:
		lbl_pesan.custom_minimum_size = Vector2(650, 0)
		lbl_pesan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_pesan.add_theme_font_size_override("font_size", 38)
		lbl_pesan.text = "Hasil sertifikat kamu yang sekarang akan ditimpa saat menyelesaikan ujian baru nanti.\nApakah kamu yakin?"
	if btn_batal:
		btn_batal.text = "BATAL"
	if btn_yakin:
		btn_yakin.text = "YAKIN"

func _set_elemen_menu_tampil(tampil: bool, alpha: float) -> void:
	for node in [tombol_menu, tittle, start]:
		if node:
			node.visible = tampil
			node.modulate.a = alpha

func _atur_ui_interaktif(aktif: bool) -> void:
	var mode_mouse: Control.MouseFilter = Control.MOUSE_FILTER_STOP if aktif else Control.MOUSE_FILTER_IGNORE
	var mode_focus: Control.FocusMode = Control.FOCUS_ALL if aktif else Control.FOCUS_NONE
	for btn: BaseButton in [btn_exit, btn_setting, btn_about, btn_certificate, start]:
		if btn:
			btn.mouse_filter = mode_mouse
			btn.focus_mode = mode_focus

func _tunggu_startup_skip(durasi: float) -> void:
	if _startup_skip_diminta or durasi <= 0.0 or not is_inside_tree():
		return
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = durasi
	add_child(timer)

	var selesai := {"flag": false}
	var cb := func() -> void:
		if selesai["flag"]:
			return
		selesai["flag"] = true
		_startup_wait_done.emit()
	timer.timeout.connect(cb, CONNECT_ONE_SHOT)
	_startup_skip_triggered.connect(cb, CONNECT_ONE_SHOT)
	timer.start()

	await _startup_wait_done
	if is_instance_valid(timer):
		if timer.timeout.is_connected(cb):
			timer.timeout.disconnect(cb)
		timer.queue_free()
	if _startup_skip_triggered.is_connected(cb):
		_startup_skip_triggered.disconnect(cb)

func _mainkan_startup_intro() -> void:
	if not is_inside_tree() or _startup_skip_diminta:
		return

	await get_tree().process_frame
	if not is_inside_tree() or _startup_skip_diminta:
		return

	if splash_content:
		splash_content.pivot_offset = splash_content.size * 0.5
		splash_content.scale = Vector2(0.93, 0.93)
		splash_content.modulate.a = 0.0

	Global.mainkan_ui_sfx("splash_wok", -1.5)
	if _tween_splash and _tween_splash.is_running():
		_tween_splash.kill()
	_tween_splash = create_tween().set_parallel(true)
	if splash_content:
		_tween_splash.tween_property(splash_content, "modulate:a", 1.0, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween_splash.tween_property(splash_content, "scale", Vector2.ONE, 0.40).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _tunggu_startup_skip(1.18)
	if not is_inside_tree() or _startup_skip_diminta:
		return

	if _tween_splash and _tween_splash.is_running():
		_tween_splash.kill()
	_tween_splash = create_tween().set_parallel(true)
	if splash_content:
		_tween_splash.tween_property(splash_content, "modulate:a", 0.0, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween_splash.tween_property(splash_content, "scale", Vector2(1.03, 1.03), 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await _tunggu_startup_skip(0.36)
	if not is_inside_tree() or _startup_skip_diminta:
		return

	Global.sedang_startup_splash = false
	Global.mainkan_bgm(Global.BGM_MAIN_MENU, -3.0, 1.2)

	if backdrop_pan:
		backdrop_pan.position = Vector2(0.0, BUILDING_PAN_START_Y)
	if street_intro_layer and street_intro_layer.has_method("mulai_adegan_jalan"):
		street_intro_layer.mulai_adegan_jalan()

	if _tween_splash and _tween_splash.is_running():
		_tween_splash.kill()
	_tween_splash = create_tween()
	if splash_bg:
		_tween_splash.tween_property(splash_bg, "modulate:a", 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	await _tunggu_startup_skip(1.25)
	if not is_inside_tree() or _startup_skip_diminta:
		return

	if startup_splash_layer:
		startup_splash_layer.visible = false

	if backdrop_pan:
		if _tween_intro and _tween_intro.is_running():
			_tween_intro.kill()
		_tween_intro = create_tween()
		_tween_intro.tween_property(backdrop_pan, "position:y", 0.0, 3.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	await _tunggu_startup_skip(2.40)
	if not is_inside_tree() or _startup_skip_diminta:
		return

	_set_elemen_menu_tampil(true, 0.0)
	if _tween_reveal and _tween_reveal.is_running():
		_tween_reveal.kill()
	_tween_reveal = create_tween().set_parallel(true)
	for node in [tombol_menu, tittle, start]:
		if node:
			_tween_reveal.tween_property(node, "modulate:a", 1.0, 0.60).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	await _tunggu_startup_skip(0.66)
	if not is_inside_tree() or _startup_skip_diminta:
		return

	_selesaikan_startup_intro()

func _lewati_startup_intro() -> void:
	if not _sedang_startup_intro or _startup_skip_diminta:
		return
	_startup_skip_diminta = true
	Global.mainkan_ui_sfx("ui_click", -5.0, 0.03)
	_startup_skip_triggered.emit()
	_selesaikan_startup_intro()

func _selesaikan_startup_intro() -> void:
	for tw in [_tween_splash, _tween_intro, _tween_reveal]:
		if tw and tw.is_running():
			tw.kill()

	_sedang_startup_intro = false
	_sedang_intro = false
	Global.sedang_startup_splash = false
	Global.mainkan_bgm(Global.BGM_MAIN_MENU, -3.0, 0.75)

	if startup_splash_layer:
		startup_splash_layer.visible = false
	if street_intro_layer and street_intro_layer.has_method("hentikan_adegan_jalan"):
		street_intro_layer.hentikan_adegan_jalan()
	if backdrop_pan:
		backdrop_pan.position = Vector2.ZERO
	if btn_certificate:
		btn_certificate.visible = _punya_sertifikat_tersimpan()
		btn_certificate.modulate = Color.WHITE
		btn_certificate.scale = Vector2.ONE

	_set_elemen_menu_tampil(true, 1.0)
	_atur_ui_interaktif(true)
	if rooftop_ambient and rooftop_ambient.has_method("mulai_ambient"):
		rooftop_ambient.mulai_ambient()
	if start:
		start.grab_focus()

func _mainkan_intro_dari_credits(sertifikat_diperbarui: bool = false) -> void:
	if not is_inside_tree():
		return
	_sedang_intro = true
	_atur_ui_interaktif(false)
	_set_elemen_menu_tampil(false, 0.0)
	var punya_arsip: bool = _punya_sertifikat_tersimpan()
	if btn_certificate:
		btn_certificate.visible = sertifikat_diperbarui and punya_arsip
		btn_certificate.modulate = Color.WHITE if btn_certificate.visible else Color(1.0, 1.0, 1.0, 0.0)
		btn_certificate.scale = Vector2.ONE

	if backdrop_pan:
		backdrop_pan.position = Vector2(0.0, SKY_PAN_START_Y)
		if _tween_intro and _tween_intro.is_running():
			_tween_intro.kill()
		_tween_intro = create_tween()
		_tween_intro.tween_property(backdrop_pan, "position:y", 0.0, 3.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await _tween_intro.finished
		if not is_inside_tree():
			return

	await get_tree().create_timer(0.28).timeout
	if not is_inside_tree():
		return

	_set_elemen_menu_tampil(true, 0.0)
	_tween_intro = create_tween().set_parallel(true)
	for node in [tombol_menu, tittle, start]:
		if node:
			_tween_intro.tween_property(node, "modulate:a", 1.0, 0.60).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _tween_intro.finished
	if not is_inside_tree():
		return

	if punya_arsip:
		await get_tree().create_timer(0.35).timeout
		if not is_inside_tree():
			return

		if btn_certificate:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			btn_certificate.pivot_offset = btn_certificate.size * 0.5
			if sertifikat_diperbarui:
				btn_certificate.visible = true
				btn_certificate.modulate = Color.WHITE
				btn_certificate.scale = Vector2.ONE
				Global.mainkan_ui_sfx("ui_hint", -2.5)
				var tw_glow := create_tween()
				for i in range(2):
					tw_glow.tween_property(btn_certificate, "modulate", Color(2.25, 1.98, 1.18, 1.0), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
					tw_glow.parallel().tween_property(btn_certificate, "scale", Vector2(1.13, 1.13), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					tw_glow.tween_property(btn_certificate, "modulate", Color.WHITE, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
					tw_glow.parallel().tween_property(btn_certificate, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				await tw_glow.finished
				if not is_inside_tree():
					return
			else:
				btn_certificate.visible = true
				btn_certificate.modulate = Color(1.0, 1.0, 1.0, 0.0)
				btn_certificate.scale = Vector2(0.65, 0.65)
				Global.mainkan_ui_sfx("ui_hint", -2.5)
				var tw_cert := create_tween().set_parallel(true)
				tw_cert.tween_property(btn_certificate, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw_cert.tween_property(btn_certificate, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				await tw_cert.finished
				if not is_inside_tree():
					return

		await get_tree().create_timer(0.22).timeout
		if not is_inside_tree():
			return

		Global.mulai_sesi_dialog_bisa_skip()
		if sertifikat_diperbarui:
			await Global.jalankan_percakapan([
				["MC", "Sip! Sertifikat hasil ujian terbaruku sudah diperbarui di tombol pojok kiri atas."],
				["MC", "Kalau mau melihat nilai terbaruku, tinggal klik tombol Sertifikat bergambar kertas itu kapan saja!"],
			], null, false, "")
		else:
			await Global.jalankan_percakapan([
				["MC", "Eh, lihat di pojok kiri atas sebelah tombol Info! Ada tombol Sertifikat baru yang muncul."],
				["MC", "Tombol bergambar kertas itu buat melihat kembali Sertifikat Computational Thinking punyaku kapan saja langsung dari menu utama."],
			], null, false, "")
		Global.akhiri_sesi_dialog_bisa_skip()
		if not is_inside_tree():
			return

	_sedang_intro = false
	_atur_ui_interaktif(true)
	if rooftop_ambient and rooftop_ambient.has_method("mulai_ambient"):
		rooftop_ambient.mulai_ambient()
	if start:
		start.grab_focus()

func _input(event: InputEvent) -> void:
	if _sedang_startup_intro:
		if Time.get_ticks_msec() - _startup_start_ms < STARTUP_SKIP_GRACE_MS:
			return
		var tekan_skip := false
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			tekan_skip = true
		elif event is InputEventScreenTouch and event.pressed:
			tekan_skip = true
		elif event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
				tekan_skip = true
		if tekan_skip:
			get_viewport().set_input_as_handled()
			_lewati_startup_intro()
		return
	if _sedang_intro or Global.apakah_dialog_aktif():
		return
	if _popup_aktif == popup_pengaturan and popup_pengaturan and popup_pengaturan.has_method("sedang_menunggu_tombol") and popup_pengaturan.sedang_menunggu_tombol():
		return
	if _popup_aktif and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_tutup_popup()

func _boleh_aksi_menu() -> bool:
	return not _sedang_intro and _popup_aktif == null and not _sertifikat_terbuka and not Global.apakah_dialog_aktif()

func _on_start_pressed() -> void:
	if not _boleh_aksi_menu():
		return
	if _punya_sertifikat_tersimpan() and popup_konfirmasi_timpa:
		_focus_kembali = start
		_buka_popup(popup_konfirmasi_timpa)
		return
	_mulai_permainan_baru()

func _on_konfirmasi_timpa_ya() -> void:
	if _popup_aktif != popup_konfirmasi_timpa:
		return
	_popup_aktif = null
	popup_konfirmasi_timpa.visible = false
	_mulai_permainan_baru()

func _mulai_permainan_baru() -> void:
	Global.mainkan_ui_sfx("ui_click", 0.0)
	_atur_ui_interaktif(false)
	print("Memulai Prolog...")
	if Global.has_method("reset_progres_baru"):
		Global.reset_progres_baru()
	elif Global.has_method("reset_lantai_1"):
		Global.reset_lantai_1()
	if Global.has_method("hentikan_bgm"):
		Global.hentikan_bgm()
	if Global.has_method("transisi_ke_scene"):
		Global.transisi_ke_scene("res://scenes/levels/prolog/prolog_scene.tscn", "", 0.45)
	else:
		get_tree().change_scene_to_file("res://scenes/levels/prolog/prolog_scene.tscn")

func _on_btn_exit_pressed() -> void:
	if not _boleh_aksi_menu():
		return
	_focus_kembali = btn_exit
	_buka_popup(popup_keluar)

func _on_btn_setting_pressed() -> void:
	if not _boleh_aksi_menu():
		return
	_focus_kembali = btn_setting
	_buka_popup(popup_pengaturan)

func _on_btn_about_pressed() -> void:
	if not _boleh_aksi_menu():
		return
	_focus_kembali = btn_about
	_buka_popup(popup_tentang)

func _on_btn_certificate_pressed() -> void:
	if not _boleh_aksi_menu() or not _punya_sertifikat_tersimpan():
		return
	_focus_kembali = btn_certificate
	if certificate_ui and certificate_ui.has_method("tampilkan_sertifikat"):
		_sertifikat_terbuka = true
		_atur_ui_interaktif(false)
		certificate_ui.tampilkan_sertifikat(true)

func _on_certificate_closed() -> void:
	_sertifikat_terbuka = false
	_atur_ui_interaktif(true)
	if is_instance_valid(_focus_kembali) and _focus_kembali.visible:
		_focus_kembali.grab_focus()
	elif start:
		start.grab_focus()

func _on_btn_kembali_pressed() -> void:
	_tutup_popup()

func _on_btn_keluar_pressed() -> void:
	print("Keluar game...")
	get_tree().quit()

func _buka_popup(popup: Control) -> void:
	if not _boleh_aksi_menu() or popup == null:
		return
	Global.mainkan_ui_sfx("ui_open", -2.0)
	_popup_aktif = popup
	_atur_ui_interaktif(false)
	var isi: Control = popup.get_node("Center")
	isi.pivot_offset = get_viewport_rect().size / 2.0
	popup.visible = true
	popup.modulate.a = 0.0
	isi.scale = Vector2(0.85, 0.85)

	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()
	for p in [popup_keluar, popup_pengaturan, popup_tentang, popup_konfirmasi_timpa]:
		if p and p != popup:
			p.visible = false
	_tween_popup = create_tween().set_parallel(true)
	_tween_popup.tween_property(popup, "modulate:a", 1.0, 0.15)
	_tween_popup.tween_property(isi, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var btn_focus := popup.find_child("BtnTutup", true, false) as Control
	if btn_focus == null:
		btn_focus = popup.find_child("BtnKembali", true, false) as Control
	if btn_focus:
		btn_focus.focus_mode = Control.FOCUS_ALL
		btn_focus.grab_focus()

func _tutup_popup() -> void:
	if _popup_aktif == null:
		return
	Global.mainkan_ui_sfx("ui_close", -2.0)
	var popup := _popup_aktif
	_popup_aktif = null
	if popup == popup_pengaturan:
		Global.simpan_pengaturan()
	var isi: Control = popup.get_node("Center")

	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()
	_tween_popup = create_tween().set_parallel(true)
	_tween_popup.tween_property(popup, "modulate:a", 0.0, 0.12)
	_tween_popup.tween_property(isi, "scale", Vector2(0.9, 0.9), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_popup.chain().tween_callback(func() -> void:
		popup.visible = false
		_atur_ui_interaktif(true)
		if is_instance_valid(_focus_kembali) and _focus_kembali.visible:
			_focus_kembali.grab_focus()
		elif start:
			start.grab_focus()
	)
