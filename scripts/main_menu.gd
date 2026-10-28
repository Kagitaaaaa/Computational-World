extends Control

@onready var btn_exit = $TombolMenu/HBoxContainer/BtnExit
@onready var btn_setting = $TombolMenu/HBoxContainer/BtnSetting
@onready var btn_about = $TombolMenu/HBoxContainer/BtnAbout
@onready var start = $Start

@onready var popup_keluar: Control = $Popups/PopupKeluar
@onready var popup_pengaturan: Control = $Popups/PopupPengaturan
@onready var popup_tentang: Control = $Popups/PopupTentang

var _popup_aktif: Control = null
var _tween_popup: Tween

func _ready():
	for p in [popup_keluar, popup_pengaturan, popup_tentang]:
		p.visible = false
	popup_keluar.get_node("Center/Susun/Tombol/BtnKembali").pressed.connect(_on_btn_kembali_pressed)
	popup_keluar.get_node("Center/Susun/Tombol/BtnKeluar").pressed.connect(_on_btn_keluar_pressed)
	popup_pengaturan.get_node("Center/Susun/BtnTutup").pressed.connect(_on_btn_kembali_pressed)
	popup_tentang.get_node("Center/Susun/BtnTutup").pressed.connect(_on_btn_kembali_pressed)

func _input(event: InputEvent) -> void:
	# ESC menutup popup yang sedang terbuka.
	if _popup_aktif and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_tutup_popup()

func _on_start_pressed():
	print("Membuka Lantai 1...")
	if Global.has_method("reset_lantai_1"):
		Global.reset_lantai_1()
	if Global.has_method("transisi_ke_scene"):
		Global.transisi_ke_scene("res://scenes/levels/lantai_1_dekomposisi/lantai_1_easy.tscn", "", 0.4)
	else:
		get_tree().change_scene_to_file("res://scenes/levels/lantai_1_dekomposisi/lantai_1_easy.tscn")

func _on_btn_exit_pressed():
	_buka_popup(popup_keluar)

func _on_btn_setting_pressed():
	_buka_popup(popup_pengaturan)

func _on_btn_about_pressed():
	_buka_popup(popup_tentang)

func _on_btn_kembali_pressed():
	_tutup_popup()

func _on_btn_keluar_pressed():
	print("Keluar game...")
	get_tree().quit()

func _buka_popup(popup: Control) -> void:
	if _popup_aktif:
		return
	_popup_aktif = popup
	var isi: Control = popup.get_node("Center")
	isi.pivot_offset = get_viewport_rect().size / 2.0
	popup.visible = true
	popup.modulate.a = 0.0
	isi.scale = Vector2(0.85, 0.85)

	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()
	# Pastikan popup lain yang masih beranimasi tutup langsung tersembunyi.
	for p in [popup_keluar, popup_pengaturan, popup_tentang]:
		if p != popup:
			p.visible = false
	_tween_popup = create_tween().set_parallel(true)
	_tween_popup.tween_property(popup, "modulate:a", 1.0, 0.15)
	_tween_popup.tween_property(isi, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _tutup_popup() -> void:
	if _popup_aktif == null:
		return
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
	_tween_popup.chain().tween_callback(func(): popup.visible = false)
