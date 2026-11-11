extends CanvasLayer

@onready var hud_root: Control = $HUD
@onready var btn_pause: Button = $HUD/TombolPauseContainer/BtnPause

@onready var dialog_pause: Control = $DialogPause
@onready var label_judul_lantai: Label = $DialogPause/Center/Panel/VBox/JudulLantai
@onready var btn_lanjut: Button = $DialogPause/Center/Panel/VBox/BarisTombol/BtnLanjut
@onready var btn_setting: Button = $DialogPause/Center/Panel/VBox/BarisTombol/BtnSetting
@onready var btn_keluar: Button = $DialogPause/Center/Panel/VBox/BarisTombol/BtnKeluar

@onready var popup_pengaturan: Control = $PopupPengaturan
@onready var popup_keluar: Control = $PopupKeluar
@onready var btn_tidak: Button = $PopupKeluar/Center/Susun/Tombol/BtnTidak
@onready var btn_ya: Button = $PopupKeluar/Center/Susun/Tombol/BtnYa

const LAYER_HUD_BELAKANG: int = 8
const LAYER_SAAT_PAUSE: int = 95

var _sedang_pause: bool = false
var _sub_popup_aktif: Control = null
var _tween_popup: Tween = null
var _hud_aktif: bool = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = LAYER_HUD_BELAKANG
	dialog_pause.visible = false
	popup_pengaturan.visible = false
	popup_keluar.visible = false

	btn_pause.pressed.connect(_on_btn_pause_pressed)
	btn_lanjut.pressed.connect(_on_btn_lanjut_pressed)
	btn_setting.pressed.connect(_on_btn_setting_pressed)
	btn_keluar.pressed.connect(_on_btn_keluar_pressed)

	var btn_tutup_setting := popup_pengaturan.get_node_or_null("Center/Susun/BtnTutup") as Button
	if btn_tutup_setting:
		btn_tutup_setting.pressed.connect(_on_tutup_sub_popup)

	btn_tidak.pressed.connect(_on_tutup_sub_popup)
	btn_ya.pressed.connect(_on_konfirmasi_keluar_ya)

	perbarui_visibilitas_scene()

func _apakah_ada_ui_interaksi_terbuka() -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	for node in tree.get_nodes_in_group("ui_popup_interaksi"):
		if is_instance_valid(node) and "visible" in node and node.visible:
			return true
	var cs := tree.current_scene
	if cs:
		for nama_ui in [
			"FuseboxUI", "KatrolUI", "DecompositionTreeUI",
			"hologram_detail", "BukuUI", "KomputerUI", "KeypadUI", "WhiteboardUI", "ArcadeUI"
		]:
			var found := cs.find_child(nama_ui, true, false)
			if found and "visible" in found and found.visible:
				return true
	return false

func _process(_delta: float) -> void:
	if _sedang_pause:
		if layer != LAYER_SAAT_PAUSE:
			layer = LAYER_SAAT_PAUSE
		return
	if layer != LAYER_HUD_BELAKANG:
		layer = LAYER_HUD_BELAKANG
	if btn_pause:
		var ui_terbuka := _apakah_ada_ui_interaksi_terbuka()
		btn_pause.disabled = ui_terbuka
		btn_pause.mouse_filter = Control.MOUSE_FILTER_IGNORE if ui_terbuka else Control.MOUSE_FILTER_STOP

func atur_hud_aktif(aktif: bool) -> void:
	_hud_aktif = aktif
	if not aktif and _sedang_pause:
		_tutup_pause_segera()
	if hud_root:
		hud_root.visible = aktif and not _sedang_pause

func perbarui_visibilitas_scene(scene_path: String = "") -> void:
	var sp := scene_path
	if sp == "" and get_tree().current_scene:
		sp = get_tree().current_scene.scene_file_path
	var di_main_menu := sp == "" or sp.to_lower().ends_with("main_menu.tscn")
	atur_hud_aktif(not di_main_menu)

func _apakah_tombol_pause_ditekan(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel"):
		return true
	if InputMap.has_action("pause") and event.is_action_pressed("pause"):
		return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if not _hud_aktif or _sedang_pause or _apakah_ada_ui_interaksi_terbuka():
		return
	if _apakah_tombol_pause_ditekan(event):
		get_viewport().set_input_as_handled()
		buka_pause()

func _input(event: InputEvent) -> void:
	if not _sedang_pause:
		return
	if _apakah_tombol_pause_ditekan(event):
		get_viewport().set_input_as_handled()
		if _sub_popup_aktif != null:
			_on_tutup_sub_popup()
		else:
			lanjutkan_permainan()

func _on_btn_pause_pressed() -> void:
	if not _sedang_pause and not _apakah_ada_ui_interaksi_terbuka():
		buka_pause()

func buka_pause() -> void:
	if not _hud_aktif or _sedang_pause or _apakah_ada_ui_interaksi_terbuka():
		return
	_sedang_pause = true
	_sub_popup_aktif = null
	layer = LAYER_SAAT_PAUSE
	if Global.has_method("atur_banner_tersembunyi_saat_pause"):
		Global.atur_banner_tersembunyi_saat_pause(true)
	get_tree().paused = true

	_perbarui_teks_info_lantai()

	if hud_root:
		hud_root.visible = false
	popup_pengaturan.visible = false
	popup_keluar.visible = false

	_animasi_buka(dialog_pause)

func lanjutkan_permainan() -> void:
	if not _sedang_pause:
		return
	_sedang_pause = false
	_sub_popup_aktif = null

	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()

	var isi: Control = dialog_pause.get_node("Center")
	_tween_popup = create_tween().set_parallel(true)
	_tween_popup.tween_property(dialog_pause, "modulate:a", 0.0, 0.12)
	_tween_popup.tween_property(isi, "scale", Vector2(0.9, 0.9), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_popup.chain().tween_callback(func():
		dialog_pause.visible = false
		popup_pengaturan.visible = false
		popup_keluar.visible = false
		layer = LAYER_HUD_BELAKANG
		if Global.has_method("atur_banner_tersembunyi_saat_pause"):
			Global.atur_banner_tersembunyi_saat_pause(false)
		if hud_root:
			hud_root.visible = _hud_aktif
		get_tree().paused = false
	)

func _tutup_pause_segera() -> void:
	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()
	_sedang_pause = false
	_sub_popup_aktif = null
	layer = LAYER_HUD_BELAKANG
	if Global.has_method("atur_banner_tersembunyi_saat_pause"):
		Global.atur_banner_tersembunyi_saat_pause(false)
	dialog_pause.visible = false
	popup_pengaturan.visible = false
	popup_keluar.visible = false
	get_tree().paused = false

func _on_btn_lanjut_pressed() -> void:
	lanjutkan_permainan()

func _on_btn_setting_pressed() -> void:
	if _sub_popup_aktif != null:
		return
	_sub_popup_aktif = popup_pengaturan
	dialog_pause.visible = false
	_animasi_buka(popup_pengaturan)

func _on_btn_keluar_pressed() -> void:
	if _sub_popup_aktif != null:
		return
	_sub_popup_aktif = popup_keluar
	dialog_pause.visible = false
	_animasi_buka(popup_keluar)

func _on_tutup_sub_popup() -> void:
	if _sub_popup_aktif == null:
		return
	var popup_lama := _sub_popup_aktif
	_sub_popup_aktif = null
	if popup_lama == popup_pengaturan and Global.has_method("simpan_pengaturan"):
		Global.simpan_pengaturan()

	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()
	var isi_lama: Control = popup_lama.get_node("Center")
	_tween_popup = create_tween().set_parallel(true)
	_tween_popup.tween_property(popup_lama, "modulate:a", 0.0, 0.10)
	_tween_popup.tween_property(isi_lama, "scale", Vector2(0.9, 0.9), 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_popup.chain().tween_callback(func():
		popup_lama.visible = false
		if _sedang_pause:
			_animasi_buka(dialog_pause)
	)

func _on_konfirmasi_keluar_ya() -> void:
	_tutup_pause_segera()
	if ScoreManager.has_method("batalkan_stage"):
		ScoreManager.batalkan_stage()
	else:
		ScoreManager.timer_aktif = false
	if Global.has_method("reset_lantai_1"):
		Global.reset_lantai_1()
	if Global.has_method("transisi_ke_scene"):
		Global.transisi_ke_scene("res://scenes/ui/main_menu.tscn", "", 0.38)
	else:
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _animasi_buka(target_popup: Control) -> void:
	var isi: Control = target_popup.get_node("Center")
	isi.pivot_offset = get_viewport().get_visible_rect().size / 2.0
	target_popup.visible = true
	target_popup.modulate.a = 0.0
	isi.scale = Vector2(0.85, 0.85)

	if _tween_popup and _tween_popup.is_running():
		_tween_popup.kill()
	_tween_popup = create_tween().set_parallel(true)
	_tween_popup.tween_property(target_popup, "modulate:a", 1.0, 0.15)
	_tween_popup.tween_property(isi, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _perbarui_teks_info_lantai() -> void:
	var sp := ""
	if get_tree().current_scene:
		sp = get_tree().current_scene.scene_file_path
	var judul := "LANTAI PERMAINAN"
	if Global.has_method("_dapatkan_info_judul_scene"):
		var info: Dictionary = Global._dapatkan_info_judul_scene(sp)
		var t: String = info.get("title", "")
		if t != "":
			judul = t.to_upper()
	if label_judul_lantai:
		label_judul_lantai.text = judul
