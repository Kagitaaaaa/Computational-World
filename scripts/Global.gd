extends Node

const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")
const SCENE_PAUSE_MENU: PackedScene = preload("res://scenes/ui/pause_menu.tscn")
const PATH_PENGATURAN := "user://pengaturan.cfg"
const BUS_BGM := "BGM"
const BUS_SFX := "SFX"

var target_door_name: String = ""
var soal_aktif_lantai_2: Dictionary = {}
var kesulitan_aktif_lantai_2: String = ""
var camera_zoom: Vector2 = Vector2(0.85, 0.85)

var lantai1_kesulitan_aktif: String = ""
var lantai1_power_fixed: bool = false
var lantai1_gear_fixed: bool = false
var lantai1_has_keycard: bool = false
var lantai1_card_scanned: bool = false
var lantai1_lift_opened: bool = false

var _transition_layer: CanvasLayer = null
var _banner_layer: CanvasLayer = null
var _banner_center: Control = null
var _pause_menu_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _banner_panel: Control = null
var _label_title: Label = null
var _label_subtitle: Label = null
var _tween_fade: Tween = null
var _tween_banner: Tween = null
var _last_scene_id: int = 0
var _sedang_transisi_manual: bool = false
var _volume: Dictionary = {BUS_BGM: 80.0, BUS_SFX: 80.0}

func _ready() -> void:
	_siapkan_audio_bus()
	_muat_pengaturan()
	_bangun_transition_ui()
	_bangun_pause_ui()

func _siapkan_audio_bus() -> void:
	for nama in [BUS_BGM, BUS_SFX]:
		if AudioServer.get_bus_index(nama) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, nama)
			AudioServer.set_bus_send(idx, &"Master")

func ambil_volume(bus_name: String) -> float:
	return _volume.get(bus_name, 80.0)

func atur_volume(bus_name: String, persen: float) -> void:
	persen = clampf(persen, 0.0, 100.0)
	_volume[bus_name] = persen
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, persen <= 0.0)
	if persen > 0.0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(persen / 100.0))

func simpan_pengaturan() -> void:
	var cfg := ConfigFile.new()
	for nama in _volume:
		cfg.set_value("audio", nama, _volume[nama])
	cfg.save(PATH_PENGATURAN)

func _muat_pengaturan() -> void:
	var cfg := ConfigFile.new()
	var ok := cfg.load(PATH_PENGATURAN) == OK
	for nama in _volume.keys():
		atur_volume(nama, cfg.get_value("audio", nama, _volume[nama]) if ok else _volume[nama])

func _bangun_pause_ui() -> void:
	if _pause_menu_layer == null:
		_pause_menu_layer = SCENE_PAUSE_MENU.instantiate()
		add_child(_pause_menu_layer)

func _process(_delta: float) -> void:
	var cur := get_tree().current_scene
	if cur == null:
		return
	var cur_id := cur.get_instance_id()
	if cur_id != _last_scene_id:
		_last_scene_id = cur_id
		var sp := cur.scene_file_path
		if _pause_menu_layer and _pause_menu_layer.has_method("perbarui_visibilitas_scene"):
			_pause_menu_layer.perbarui_visibilitas_scene(sp)
		if not _sedang_transisi_manual and sp != "" and not sp.ends_with("main_menu.tscn"):
			_mainkan_fade_masuk_dan_judul(sp)

func reset_lantai_1(kesulitan_baru: String = "") -> void:
	lantai1_kesulitan_aktif = kesulitan_baru
	lantai1_power_fixed = false
	lantai1_gear_fixed = false
	lantai1_has_keycard = false
	lantai1_card_scanned = false
	lantai1_lift_opened = false

func _bangun_transition_ui() -> void:
	if _transition_layer != null:
		return
	_transition_layer = CanvasLayer.new()
	_transition_layer.name = "GlobalTransitionLayer"
	_transition_layer.layer = 100
	add_child(_transition_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_layer.add_child(_fade_rect)

	_banner_layer = CanvasLayer.new()
	_banner_layer.name = "GlobalBannerLayer"
	_banner_layer.layer = 5
	add_child(_banner_layer)

	var center_box := CenterContainer.new()
	center_box.name = "BannerCenter"
	center_box.anchor_left = 0.0
	center_box.anchor_right = 1.0
	center_box.anchor_top = 0.34
	center_box.anchor_bottom = 0.54
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_layer.add_child(center_box)
	_banner_center = center_box

	var vbox := VBoxContainer.new()
	vbox.name = "BannerPanel"
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 4)
	vbox.modulate.a = 0.0
	vbox.visible = false
	center_box.add_child(vbox)
	_banner_panel = vbox

	_label_title = Label.new()
	_label_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_title.add_theme_font_override("font", FONT_PIXEL)
	_label_title.add_theme_font_size_override("font_size", 64)
	_label_title.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	_label_title.add_theme_color_override("font_shadow_color", Color(0.16, 0.19, 0.25, 0.92))
	_label_title.add_theme_constant_override("shadow_offset_x", 3)
	_label_title.add_theme_constant_override("shadow_offset_y", 3)
	vbox.add_child(_label_title)

	_label_subtitle = Label.new()
	_label_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_subtitle.add_theme_font_override("font", FONT_PIXEL)
	_label_subtitle.add_theme_font_size_override("font_size", 36)
	_label_subtitle.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	_label_subtitle.add_theme_color_override("font_shadow_color", Color(0.16, 0.19, 0.25, 0.92))
	_label_subtitle.add_theme_constant_override("shadow_offset_x", 2)
	_label_subtitle.add_theme_constant_override("shadow_offset_y", 2)
	vbox.add_child(_label_subtitle)

func transisi_ke_scene(scene_path: String, door_target: String = "", durasi_fade: float = 0.38) -> void:
	if scene_path == "":
		return
	_sedang_transisi_manual = true
	ScoreManager.set_jeda_transisi(true)
	if _pause_menu_layer and _pause_menu_layer.has_method("atur_hud_aktif"):
		_pause_menu_layer.atur_hud_aktif(false)
	if door_target != "":
		target_door_name = door_target

	if _tween_fade and _tween_fade.is_running():
		_tween_fade.kill()
	_fade_rect.color.a = 0.0
	_tween_fade = create_tween()
	_tween_fade.tween_property(_fade_rect, "color:a", 1.0, durasi_fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _tween_fade.finished

	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame
	await get_tree().process_frame

	if get_tree().current_scene:
		_last_scene_id = get_tree().current_scene.get_instance_id()
	_sedang_transisi_manual = false
	ScoreManager.set_jeda_transisi(false)
	if _pause_menu_layer and _pause_menu_layer.has_method("perbarui_visibilitas_scene"):
		_pause_menu_layer.perbarui_visibilitas_scene(scene_path)
	_mainkan_fade_masuk_dan_judul(scene_path, durasi_fade)

func ulang_scene_dengan_transisi(door_target: String = "Spawn_Masuk", durasi_fade: float = 0.38) -> void:
	_sedang_transisi_manual = true
	ScoreManager.set_jeda_transisi(true)
	if _pause_menu_layer and _pause_menu_layer.has_method("atur_hud_aktif"):
		_pause_menu_layer.atur_hud_aktif(false)
	if door_target != "":
		target_door_name = door_target

	var sp: String = get_tree().current_scene.scene_file_path if get_tree().current_scene else ""
	if _tween_fade and _tween_fade.is_running():
		_tween_fade.kill()
	_fade_rect.color.a = 0.0
	_tween_fade = create_tween()
	_tween_fade.tween_property(_fade_rect, "color:a", 1.0, durasi_fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _tween_fade.finished

	get_tree().reload_current_scene()
	await get_tree().process_frame
	await get_tree().process_frame

	if get_tree().current_scene:
		_last_scene_id = get_tree().current_scene.get_instance_id()
		if sp == "":
			sp = get_tree().current_scene.scene_file_path
	_sedang_transisi_manual = false
	ScoreManager.set_jeda_transisi(false)
	if _pause_menu_layer and _pause_menu_layer.has_method("perbarui_visibilitas_scene"):
		_pause_menu_layer.perbarui_visibilitas_scene(sp)
	_mainkan_fade_masuk_dan_judul(sp, durasi_fade)

func mainkan_animasi_masuk_player(player: CharacterBody2D, pos_awal: Vector2, pos_akhir: Vector2, arah: String = "up", durasi: float = 0.55) -> void:
	if player == null or not is_instance_valid(player):
		return
	ScoreManager.set_jeda_transisi(true)
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)
	player.global_position = pos_awal
	if "arah_terakhir" in player:
		player.set("arah_terakhir", arah)

	var p_col := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if p_col:
		p_col.disabled = true

	var anim := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if anim:
		anim.speed_scale = 1.0
		anim.play("move_" + arah)

	var tw := player.create_tween()
	tw.tween_property(player, "global_position", pos_akhir, durasi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished

	ScoreManager.set_jeda_transisi(false)
	if not is_instance_valid(player):
		return
	if anim:
		anim.play("idle_" + arah)
	if p_col:
		p_col.disabled = false
	player.set_physics_process(true)

func _mainkan_fade_masuk_dan_judul(scene_path: String, durasi_fade: float = 0.42) -> void:
	if _fade_rect == null:
		return
	if _tween_fade and _tween_fade.is_running():
		_tween_fade.kill()
	_fade_rect.color.a = 1.0
	_tween_fade = create_tween()
	_tween_fade.tween_property(_fade_rect, "color:a", 0.0, durasi_fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	var info := _dapatkan_info_judul_scene(scene_path)
	var judul: String = info.get("title", "")
	if judul != "":
		tampilkan_judul_ruangan(judul, info.get("subtitle", ""))

func tampilkan_judul_ruangan(judul: String, subjudul: String = "") -> void:
	if _banner_panel == null or _label_title == null:
		return
	_label_title.text = judul.to_upper()
	if _label_subtitle:
		_label_subtitle.text = subjudul
		_label_subtitle.visible = (subjudul != "")

	if _tween_banner and _tween_banner.is_running():
		_tween_banner.kill()

	_banner_panel.visible = true
	_banner_panel.modulate.a = 0.0
	_tween_banner = create_tween()
	_tween_banner.tween_interval(0.12)
	_tween_banner.tween_property(_banner_panel, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween_banner.tween_interval(1.6)
	_tween_banner.tween_property(_banner_panel, "modulate:a", 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_banner.tween_callback(func(): _banner_panel.visible = false)

func atur_banner_tersembunyi_saat_pause(sembunyikan: bool) -> void:
	if _banner_center:
		_banner_center.visible = not sembunyikan

func _dapatkan_info_judul_scene(scene_path: String) -> Dictionary:
	var sp_lower := scene_path.to_lower()
	var fname := sp_lower.get_file()

	if fname == "lantai_1_easy.tscn":
		return {"title": "LANTAI 1 EASY", "subtitle": "Main Room"}
	elif fname == "lantai_1_medium.tscn":
		return {"title": "LANTAI 1 MEDIUM", "subtitle": "Main Room"}
	elif fname == "lantai_1_hard.tscn":
		return {"title": "LANTAI 1 HARD", "subtitle": "Main Room"}
	elif fname == "lift_room.tscn" and "lantai_1" in sp_lower:
		return {"title": "LANTAI 1", "subtitle": "Ruang Lift"}
	elif fname.begins_with("room_1_"):
		var diff_str := fname.replace("room_1_", "").replace(".tscn", "").to_upper()
		return {"title": "LANTAI 1 " + diff_str, "subtitle": "Ruang Pusat Listrik"}
	elif fname.begins_with("room_2_"):
		var diff_str := fname.replace("room_2_", "").replace(".tscn", "").to_upper()
		return {"title": "LANTAI 1 " + diff_str, "subtitle": "Ruang Mesin Katrol"}
	elif fname.begins_with("room_3_"):
		var diff_str := fname.replace("room_3_", "").replace(".tscn", "").to_upper()
		return {"title": "LANTAI 1 " + diff_str, "subtitle": "Ruang Otorisasi Akses"}
	elif fname == "lantai_2_easy.tscn":
		return {"title": "LANTAI 2 EASY", "subtitle": "Ruang Deret Hologram"}
	elif fname == "lantai_2_medium.tscn":
		return {"title": "LANTAI 2 MEDIUM", "subtitle": "Ruang Deret Hologram"}
	elif fname == "lantai_2_hard.tscn":
		return {"title": "LANTAI 2 HARD", "subtitle": "Ruang Deret Hologram"}
	elif fname == "lift_room.tscn" and "lantai_2" in sp_lower:
		return {"title": "LANTAI 2", "subtitle": "Ruang Lift"}
	elif fname == "lantai_3_easy.tscn":
		return {"title": "LANTAI 3 EASY", "subtitle": "Ruang Arsip Data"}
	elif fname == "lantai_3_medium.tscn":
		return {"title": "LANTAI 3 MEDIUM", "subtitle": "Ruang Arsip Data"}
	elif fname == "lantai_3_hard.tscn":
		return {"title": "LANTAI 3 HARD", "subtitle": "Ruang Arsip Data"}
	elif fname == "lift_room.tscn" and "lantai_3" in sp_lower:
		return {"title": "LANTAI 3", "subtitle": "Ruang Lift"}
	elif fname == "lantai_4_easy.tscn" or fname == "grid_room.tscn":
		return {"title": "LANTAI 4 EASY", "subtitle": "Ruang Mesin Arcade"}
	elif fname == "lantai_4_medium.tscn":
		return {"title": "LANTAI 4 MEDIUM", "subtitle": "Ruang Mesin Arcade"}
	elif fname == "lantai_4_hard.tscn":
		return {"title": "LANTAI 4 HARD", "subtitle": "Ruang Mesin Arcade"}
	elif fname == "lift_room.tscn" and "lantai_4" in sp_lower:
		return {"title": "LANTAI 4", "subtitle": "Ruang Lift"}

	return {"title": "", "subtitle": ""}
