extends Node2D

enum LobbyStage {
	INTRO,
	NEED_REGISTER,
	CAN_SIT,
	CALLED_BY_PROF,
	READY_FOR_EXAM,
}

const SFX_CHIME: AudioStream = preload("res://assets/audio/sfx/speaker_chime.wav")

@onready var player: CharacterBody2D = $Player
@onready var spawn_masuk: Marker2D = $Spawn_Masuk
@onready var meja_resepsionis: StaticBody2D = $MejaResepsionis
@onready var resepsionis_npc: Node2D = $ResepsionisNPC
@onready var resepsionis_anim: AnimatedSprite2D = $ResepsionisNPC/AnimatedSprite2D
@onready var resepsionis_interact: Area2D = $ResepsionisInteract
@onready var sofa_tunggu: StaticBody2D = $SofaTunggu
@onready var meja_tunggu: StaticBody2D = $MejaTunggu
@onready var tanaman_kiri_atas: StaticBody2D = $TanamanKiriAtas
@onready var tanaman_kanan_atas: StaticBody2D = $TanamanKananAtas
@onready var tanaman_kiri_bawah: StaticBody2D = $TanamanKiriBawah
@onready var tanaman_kanan_bawah: StaticBody2D = $TanamanKananBawah
@onready var npc_wanita: Area2D = $NPCPesertaWanita
@onready var npc_wanita_anim: AnimatedSprite2D = $NPCPesertaWanita/AnimatedSprite2D
@onready var npc_pria: Area2D = $NPCPesertaPria
@onready var npc_pria_anim: AnimatedSprite2D = $NPCPesertaPria/AnimatedSprite2D
@onready var mc_sitting_sprite: Sprite2D = $MCSittingSprite
@onready var kursi_tunggu: Area2D = $KursiTunggu
@onready var pintu_ujian: Area2D = $PintuUjian
@onready var pintu_ujian_sprite: Sprite2D = $PintuUjian/Sprite2D
@onready var reg_form_ui: CanvasLayer = $RegistrationFormUI
@onready var controls_guide_ui: CanvasLayer = get_node_or_null("ControlsGuideUI")
@onready var time_skip_rect: ColorRect = $TimeSkipLayer/FadeBlack

var _stage: LobbyStage = LobbyStage.INTRO
var _pintu_terbuka: bool = false
var _sedang_transisi_keluar: bool = false
var _sit_anim_time: float = 0.0

func _ready() -> void:
	Global.mainkan_bgm()
	Global.sedang_cutscene = true
	ScoreManager.set_jeda_cutscene(true)

	if player:
		player.z_index = 2

	if resepsionis_anim:
		resepsionis_anim.play("idle")
	if npc_wanita_anim:
		npc_wanita_anim.play("idle")
	if npc_pria_anim:
		npc_pria_anim.play("idle")

	if mc_sitting_sprite:
		mc_sitting_sprite.visible = false

	if kursi_tunggu:
		kursi_tunggu.set("interaction_enabled", false)

	if pintu_ujian:
		pintu_ujian.set("interaction_enabled", false)
	if pintu_ujian_sprite:
		pintu_ujian_sprite.frame = 0

	if time_skip_rect:
		time_skip_rect.visible = false
		time_skip_rect.color = Color(0.0, 0.0, 0.0, 0.0)

	_perbarui_y_sort_objek()
	_hubungkan_sinyal()
	_mulai_intro_lobby()

func _process(delta: float) -> void:
	_perbarui_y_sort_objek()
	if mc_sitting_sprite and mc_sitting_sprite.visible and mc_sitting_sprite.hframes > 1:
		_sit_anim_time += delta * 4.5
		mc_sitting_sprite.frame = int(_sit_anim_time) % mc_sitting_sprite.hframes

func _perbarui_y_sort_objek() -> void:
	if not player:
		return
	var y_kaki: float = player.global_position.y + (105.0 * player.scale.y)

	# Render objek di depan player (z=4) saat kaki player di belakang garis alasnya.
	if meja_resepsionis:
		meja_resepsionis.z_index = 4 if y_kaki < 304.0 else 1
	if resepsionis_npc:
		resepsionis_npc.z_index = 3 if y_kaki < 240.0 else 0
	if meja_tunggu:
		meja_tunggu.z_index = 4 if y_kaki < 416.0 else 1
	if sofa_tunggu:
		sofa_tunggu.z_index = 3 if y_kaki < 248.0 else 0
	if npc_wanita:
		npc_wanita.z_index = 4 if y_kaki < 324.0 else 1
	if npc_pria:
		npc_pria.z_index = 4 if y_kaki < 436.0 else 1
	if tanaman_kiri_atas:
		tanaman_kiri_atas.z_index = 4 if y_kaki < 211.0 else 1
	if tanaman_kanan_atas:
		tanaman_kanan_atas.z_index = 4 if y_kaki < 215.0 else 1
	if tanaman_kiri_bawah:
		tanaman_kiri_bawah.z_index = 4 if y_kaki < 591.0 else 1
	if tanaman_kanan_bawah:
		tanaman_kanan_bawah.z_index = 4 if y_kaki < 593.0 else 1

func _exit_tree() -> void:
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)

func _hubungkan_sinyal() -> void:
	if resepsionis_interact and resepsionis_interact.has_signal("interacted"):
		resepsionis_interact.interacted.connect(_on_resepsionis_interacted)
	if npc_pria and npc_pria.has_signal("interacted"):
		npc_pria.interacted.connect(_on_npc_pria_interacted)
	if npc_wanita and npc_wanita.has_signal("interacted"):
		npc_wanita.interacted.connect(_on_npc_wanita_interacted)
	if kursi_tunggu and kursi_tunggu.has_signal("interacted"):
		kursi_tunggu.interacted.connect(_on_kursi_tunggu_interacted)
	if pintu_ujian and pintu_ujian.has_signal("interacted"):
		pintu_ujian.interacted.connect(_on_pintu_ujian_interacted)

func _set_player_visual_visible(vis: bool) -> void:
	if not player:
		return
	var anim_node := player.get_node_or_null("AnimatedSprite2D") as CanvasItem
	if anim_node:
		anim_node.visible = vis
	var shadow_node := player.get_node_or_null("PixelShadow") as CanvasItem
	if shadow_node:
		shadow_node.visible = vis

func _mulai_intro_lobby() -> void:
	if player:
		var pos_akhir: Vector2 = spawn_masuk.global_position if spawn_masuk else Vector2(512.0, 588.0)
		var pos_awal: Vector2 = pos_akhir + Vector2(0.0, 62.0)
		await Global.mainkan_animasi_masuk_player(player, pos_awal, pos_akhir, "up", 0.6)
		if not is_inside_tree():
			return
		Global.bekukan_player_node(player, true)

	await get_tree().create_timer(0.25).timeout
	if not is_inside_tree():
		return

	Global.mulai_sesi_dialog_bisa_skip()
	await Global.jalankan_dialog_baris("MC", "Huf... huf... huf... Akhirnya sampai juga tepat waktu.")
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.jalankan_dialog_baris("MC", "Gedungnya besar banget... Terus sekarang aku harus ke mana ya?")
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	await Global.kamera_pan_zoom(player, Vector2(512.0, 240.0), Vector2(1.18, 1.18), 0.75)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.tunggu_cutscene(0.35)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.kamera_kembali_ke_player(player, 0.65)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	await Global.jalankan_dialog_baris("MC", "Coba tanya Kakak Resepsionis di meja depan itu dulu deh.")
	Global.akhiri_sesi_dialog_bisa_skip()
	if not is_inside_tree():
		return

	if controls_guide_ui and controls_guide_ui.has_method("tampilkan_panduan_async"):
		await controls_guide_ui.tampilkan_panduan_async()
		if not is_inside_tree():
			return

	_stage = LobbyStage.NEED_REGISTER
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)
	Global.bekukan_player_node(player, false)

func _on_resepsionis_interacted(_obj: Node) -> void:
	if not Global.boleh_interaksi():
		return
	Global.mainkan_sfx_id("interact", -3.0)
	if _stage == LobbyStage.NEED_REGISTER:
		await _jalankan_pendaftaran()
	elif _stage == LobbyStage.CAN_SIT:
		await Global.jalankan_percakapan([
			["Resepsionis (Intan)", "Silakan duduk dulu di kursi tunggu sebelah sana ya, Kak {nama_mc}. Nanti namamu akan dipanggil."]
		], player, true)
	elif _stage == LobbyStage.CALLED_BY_PROF:
		await _jalankan_perkenalan_profesor()
	elif _stage == LobbyStage.READY_FOR_EXAM:
		await Global.jalankan_percakapan([
			["Resepsionis (Intan)", "Kalau sudah siap, silakan masuk lewat pintu di samping meja resepsionis itu untuk memulai tahap pertama."]
		], player, true)

func _jalankan_pendaftaran() -> void:
	Global.sedang_cutscene = true
	Global.bekukan_player_node(player, true)

	Global.mulai_sesi_dialog_bisa_skip()
	await Global.jalankan_dialog_baris("MC", "Permisi, Kak. Kalau mau ikut tes hari ini harus daftar di mana ya?", "intan")
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.jalankan_dialog_baris("Resepsionis (Intan)", "Halo, selamat pagi! Untuk peserta tes baru, silakan isi Formulir Pendaftaran ini terlebih dahulu ya.")
	Global.akhiri_sesi_dialog_bisa_skip()
	if not is_inside_tree():
		return

	if reg_form_ui and reg_form_ui.has_method("open_form"):
		reg_form_ui.open_form()
		await reg_form_ui.form_submitted
	if not is_inside_tree():
		return

	Global.mulai_sesi_dialog_bisa_skip()
	await Global.jalankan_dialog_baris("MC", "Ini Kak formulirnya, sudah saya isi.", "intan")
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.jalankan_dialog_baris("Resepsionis (Intan)", "Baik, terima kasih Kak {nama_mc}! Data kamu sudah masuk sistem.")
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	await Global.kamera_pan_zoom(player, Vector2(115.0, 465.0), Vector2(1.18, 1.18), 0.72)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.jalankan_dialog_baris("Resepsionis (Intan)", "Silakan duduk dulu di kursi tunggu sebelah sana ya. Nanti kalau giliranmu tiba, namamu akan dipanggil.")
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.kamera_kembali_ke_player(player, 0.65)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	await Global.jalankan_dialog_baris("MC", "Baik, terima kasih Kak.", "intan")
	Global.akhiri_sesi_dialog_bisa_skip()
	if not is_inside_tree():
		return

	_stage = LobbyStage.CAN_SIT
	if kursi_tunggu:
		kursi_tunggu.set("interaction_enabled", true)
	Global.sedang_cutscene = false
	Global.bekukan_player_node(player, false)

func _on_npc_pria_interacted(_obj: Node) -> void:
	if not Global.boleh_interaksi():
		return
	Global.mainkan_sfx_id("interact", -3.0)
	await Global.jalankan_percakapan([
		["MC", "Halo, kamu peserta tes hari ini juga?"],
		["Peserta (Wielino)", "Iya nih! Niatnya sih aku pengen speedrun ngerjain tesnya secepat mungkin, soalnya nanti sore mau nonton live streaming-nya Bang Reza."],
		["MC", "Wah, santai banget... Semangat ya!"]
	], player, true)

func _on_npc_wanita_interacted(_obj: Node) -> void:
	if not Global.boleh_interaksi():
		return
	Global.mainkan_sfx_id("interact", -3.0)
	await Global.jalankan_percakapan([
		["MC", "Permisi, kamu peserta tes juga kan?"],
		["Peserta (Reva)", "Iya. Ngomong-ngomong kamu tahu nggak? Katanya rahasia nilai tertinggi di tes ini itu ketelitian - sebisa mungkin jangan melakukan kesalahan sedikit pun dan jangan terlalu sering minta bantuan."],
		["MC", "Oh iya kah? Wah, info penting tuh. Terima kasih ya!"]
	], player, true)

func _on_kursi_tunggu_interacted(_obj: Node) -> void:
	if not Global.boleh_interaksi():
		return
	if _stage != LobbyStage.CAN_SIT:
		return

	Global.sedang_cutscene = true
	if kursi_tunggu:
		kursi_tunggu.set("interaction_enabled", false)
	Global.bekukan_player_node(player, true)

	Global.mainkan_sfx_id("sofa_sit", -2.0)
	if player and player.has_method("mulai_duduk"):
		player.mulai_duduk("right")
	_set_player_visual_visible(false)
	if player:
		player.global_position = Vector2(95.0, 440.0)
	if mc_sitting_sprite:
		_sit_anim_time = 0.0
		mc_sitting_sprite.frame = 0
		mc_sitting_sprite.visible = true

	await get_tree().create_timer(0.65).timeout
	if not is_inside_tree():
		return

	if time_skip_rect:
		time_skip_rect.visible = true
		var tw_fade := create_tween()
		tw_fade.tween_property(time_skip_rect, "color:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
		await tw_fade.finished
		if not is_inside_tree():
			return

	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree():
		return

	if time_skip_rect:
		var tw_in := create_tween()
		tw_in.tween_property(time_skip_rect, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
		await tw_in.finished
		if not is_inside_tree():
			return
		time_skip_rect.visible = false

	Global.mainkan_sfx(SFX_CHIME, 0.0)
	Global.mulai_sesi_dialog_bisa_skip()
	await Global.jalankan_dialog_baris("Resepsionis (Intan)", "Panggilan kepada peserta atas nama {nama_mc}, harap menuju ke Meja Resepsionis sekarang.")
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.jalankan_dialog_baris("MC (Dalam Hati)", "(Akhirnya giliranku tiba!)")
	Global.akhiri_sesi_dialog_bisa_skip()
	if not is_inside_tree():
		return

	Global.mainkan_sfx_id("sofa_sit", -4.0, 0.05)
	if mc_sitting_sprite:
		mc_sitting_sprite.visible = false
	if player:
		player.global_position = Vector2(138.0, 476.0)
		player.z_index = 2
		if player.has_method("berdiri_dari_duduk"):
			player.berdiri_dari_duduk("right")
	_set_player_visual_visible(true)

	_stage = LobbyStage.CALLED_BY_PROF
	Global.sedang_cutscene = false
	Global.bekukan_player_node(player, false)

func _jalankan_perkenalan_profesor() -> void:
	Global.sedang_cutscene = true
	Global.bekukan_player_node(player, true)

	Global.mulai_sesi_dialog_bisa_skip()
	await Global.jalankan_dialog_baris("Resepsionis (Intan)", "Nah, giliran kamu sudah siap Kak {nama_mc}! Selama tes di dalam ruangan ujian nanti, kamu akan dibimbing oleh Prof. Reza Auditzy lewat sistem pengawas ruangan.")
	Global.akhiri_sesi_dialog_bisa_skip()
	if not is_inside_tree():
		return

	var opsi_tutorial: Array[String] = [
		"Ikut sesi latihan dulu (Lantai 1 - Tutorial)",
		"Langsung ujian utama (Lantai 2 - Easy)"
	]
	var pilihan: int = await Global.jalankan_dialog_pilihan(
		"Resepsionis (Intan)",
		"Oh iya, sebelum pintunya aku buka, kamu mau ikut sesi latihan dulu di Lantai 1 biar paham cara mainnya, atau mau langsung ke ujian utama di Lantai 2? Tenang, Lantai 1 tidak memengaruhi nilai akhir kok.",
		opsi_tutorial
	)
	if not is_inside_tree():
		return

	Global.lewati_tutorial = (pilihan == 1)

	Global.mulai_sesi_dialog_bisa_skip()
	if Global.lewati_tutorial:
		await Global.jalankan_dialog_baris("MC", "Langsung ke ujian utama di Lantai 2 saja, Kak! Aku sudah siap.", "intan")
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return
		await Global.jalankan_dialog_baris("Resepsionis (Intan)", "Wah, mantap dan percaya diri sekali! Oke, aku arahkan pintu masuknya langsung ke Lantai 2 ya. Ingat, timer penilaian mulai berjalan begitu kamu membuka panel puzzle pertama di tiap lantai.")
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return
	else:
		await Global.jalankan_dialog_baris("MC", "Ikut sesi latihan di Lantai 1 dulu saja, Kak! Biar lebih paham mekanismenya sebelum ujian.", "intan")
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return
		await Global.jalankan_dialog_baris("Resepsionis (Intan)", "Pilihan tepat! Sesi latihan di Lantai 1 cocok banget buat pemanasan. Aku bukakan akses pintunya sekarang ya.")
		if not is_inside_tree():
			Global.akhiri_sesi_dialog_bisa_skip()
			return

	await Global.kamera_pan_zoom(player, Vector2(888.0, 145.0), Vector2(1.22, 1.22), 0.78)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	_pintu_terbuka = true
	Global.mainkan_sfx_id("door_unlock", -1.0)
	Global.mainkan_sfx_id("door_open", -2.0)
	if pintu_ujian_sprite:
		pintu_ujian_sprite.frame = 1
	await Global.tunggu_cutscene(0.25)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	if Global.lewati_tutorial:
		await Global.jalankan_dialog_baris("Resepsionis (Intan)", "Pintunya sudah terhubung langsung ke Lantai 2. Silakan masuk kalau sudah siap, semoga dapat nilai terbaik ya Kak {nama_mc}!")
	else:
		await Global.jalankan_dialog_baris("Resepsionis (Intan)", "Kalau sudah siap, silakan masuk lewat pintu di samping meja resepsionis itu untuk memulai tahap latihan bersama Prof. Reza.")
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.kamera_kembali_ke_player(player, 0.68)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	await Global.jalankan_dialog_baris("MC", "Baik, Kak! Terima kasih, saya siap!", "intan")
	Global.akhiri_sesi_dialog_bisa_skip()
	if not is_inside_tree():
		return

	_stage = LobbyStage.READY_FOR_EXAM
	if pintu_ujian:
		pintu_ujian.set("interaction_enabled", true)
	Global.sedang_cutscene = false
	Global.bekukan_player_node(player, false)

func _on_pintu_ujian_interacted(_obj: Node) -> void:
	if not Global.boleh_interaksi() or not _pintu_terbuka or _sedang_transisi_keluar:
		return
	Global.mainkan_sfx_id("door_open", -1.0)
	_sedang_transisi_keluar = true
	if pintu_ujian:
		pintu_ujian.set("interaction_enabled", false)
	Global.bekukan_player_node(player, true)
	if player and player.has_node("AnimatedSprite2D"):
		player.get_node("AnimatedSprite2D").play("action_up")
	Global.target_door_name = "Spawn_Masuk"
	var scene_tujuan: String = "res://scenes/levels/lantai_2_easy/dekomposisi/main_room.tscn" if Global.lewati_tutorial else "res://scenes/levels/lantai_1_tutorial/dekomposisi/main_room.tscn"
	await Global.transisi_ke_scene(scene_tujuan, "Spawn_Masuk", 0.42)
