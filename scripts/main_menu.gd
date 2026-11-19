extends Control

const SKY_PAN_START_Y: float = 1296.0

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

var _popup_aktif: Control = null
var _sertifikat_terbuka: bool = false
var _sedang_intro: bool = false
var _focus_kembali: Control = null
var _tween_popup: Tween = null
var _tween_intro: Tween = null

func _ready() -> void:
	for p in [popup_keluar, popup_pengaturan, popup_tentang, popup_konfirmasi_timpa]:
		if p:
			p.visible = false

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

	if start:
		start.mouse_entered.connect(func() -> void: Global.mainkan_ui_sfx("ui_hover", -4.0, 0.03))

	var punya_arsip: bool = _punya_sertifikat_tersimpan()
	if Global.main_menu_intro_dari_credits:
		Global.main_menu_intro_dari_credits = false
		_sedang_intro = true
		_atur_ui_interaktif(false)
		_set_elemen_menu_tampil(false, 0.0)
		if btn_certificate:
			btn_certificate.visible = false
			btn_certificate.modulate.a = 0.0
		if backdrop_pan:
			backdrop_pan.position = Vector2(0.0, SKY_PAN_START_Y)
		call_deferred("_mainkan_intro_dari_credits")
	else:
		if backdrop_pan:
			backdrop_pan.position = Vector2.ZERO
		if btn_certificate:
			btn_certificate.visible = punya_arsip
			btn_certificate.modulate.a = 1.0
		_set_elemen_menu_tampil(true, 1.0)
		_atur_ui_interaktif(true)
		if start:
			start.grab_focus()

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

func _mainkan_intro_dari_credits() -> void:
	if not is_inside_tree():
		return
	_sedang_intro = true
	_atur_ui_interaktif(false)
	_set_elemen_menu_tampil(false, 0.0)
	if btn_certificate:
		btn_certificate.visible = false
		btn_certificate.modulate.a = 0.0

	# 1. Turun perlahan dari langit malam ke pemandangan rooftop BG Menu
	if backdrop_pan:
		backdrop_pan.position = Vector2(0.0, SKY_PAN_START_Y)
		if _tween_intro and _tween_intro.is_running():
			_tween_intro.kill()
		_tween_intro = create_tween()
		_tween_intro.tween_property(backdrop_pan, "position:y", 0.0, 2.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await _tween_intro.finished
		if not is_inside_tree():
			return

	await get_tree().create_timer(0.28).timeout
	if not is_inside_tree():
		return

	# 2. Tombol-tombol awal Main Menu kembali muncul terlebih dahulu (tanpa tombol sertifikat dulu)
	_set_elemen_menu_tampil(true, 0.0)
	_tween_intro = create_tween().set_parallel(true)
	for node in [tombol_menu, tittle, start]:
		if node:
			_tween_intro.tween_property(node, "modulate:a", 1.0, 0.60).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _tween_intro.finished
	if not is_inside_tree():
		return

	# 3. Setelah selesai sampai Room Hasil, baru tombol Sertifikat fade-in lalu MC menjelaskan fungsinya
	if _punya_sertifikat_tersimpan():
		await get_tree().create_timer(0.35).timeout
		if not is_inside_tree():
			return

		if btn_certificate:
			btn_certificate.visible = true
			btn_certificate.modulate.a = 0.0
			await get_tree().process_frame
			if not is_inside_tree():
				return
			btn_certificate.pivot_offset = btn_certificate.size * 0.5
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

		await Global.jalankan_percakapan([
			["MC", "Eh, lihat di pojok kiri atas sebelah tombol Info! Ada tombol Sertifikat baru yang muncul."],
			["MC", "Tombol bergambar kertas itu buat melihat kembali Sertifikat Computational Thinking punyaku kapan saja langsung dari menu utama."],
		], null, false, "")
		if not is_inside_tree():
			return

	_sedang_intro = false
	_atur_ui_interaktif(true)
	if start:
		start.grab_focus()

func _input(event: InputEvent) -> void:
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
