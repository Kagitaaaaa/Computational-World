extends Node2D

enum HasilStage {
	INTRO_CUTSCENE,
	FREE_ROAM,
	ENTERING_LIFT,
}

@onready var player: CharacterBody2D = $Player
@onready var spawn_masuk: Marker2D = $Spawn_Masuk
@onready var prof_reza_npc: Node2D = $ProfRezaNPC
@onready var prof_reza_anim: AnimatedSprite2D = $ProfRezaNPC/AnimatedSprite2D
@onready var meja_direktur: StaticBody2D = $MejaDirektur
@onready var prof_interact: Area2D = $ProfInteract
@onready var lemari_piala_kiri: StaticBody2D = $LemariPialaKiri
@onready var lemari_piala_kanan: StaticBody2D = $LemariPialaKanan
@onready var tanaman_kiri_atas: StaticBody2D = $TanamanKiriAtas
@onready var tanaman_kanan_atas: StaticBody2D = $TanamanKananAtas
@onready var tanaman_kiri_bawah: StaticBody2D = $TanamanKiriBawah
@onready var sofa_horizontal: StaticBody2D = $SofaHorizontal
@onready var sofa_vertikal: StaticBody2D = $SofaVertikal
@onready var meja_kopi: StaticBody2D = $MejaKopi

@onready var lift_interior: Sprite2D = $LiftArea/LiftInterior
@onready var lift_door_left: Sprite2D = $LiftArea/LiftDoorLeft
@onready var lift_door_right: Sprite2D = $LiftArea/LiftDoorRight
@onready var lift_frame_overlay: Sprite2D = $LiftArea/LiftFrameOverlay
@onready var lift_interact: Area2D = $LiftInteract
@onready var wall_lift_door: CollisionShape2D = $Wall_LiftBack/CollisionShape2D

@onready var flying_cert: Node2D = $FlyingCert
@onready var cert_shadow: Polygon2D = $FlyingCert/CertShadow
@onready var cert_sprite: Sprite2D = $FlyingCert/CertSprite
@onready var certificate_ui: CanvasLayer = $CertificateUI

var _stage: HasilStage = HasilStage.INTRO_CUTSCENE
var _lift_unlocked: bool = false
var _sedang_buka_sertifikat: bool = false
var _mc_base_sprite_pos: Vector2 = Vector2.ZERO
var _mc_base_sprite_scale: Vector2 = Vector2.ONE
var _tween_mc_reaksi: Tween = null

func _ready() -> void:
	Global.mainkan_bgm(Global.BGM_LANTAI_HASIL, -3.0, 1.0)
	Global.mainkan_ambience(Global.AMB_LOBBY_ROOM, -7.0, 1.0)
	Global.sedang_cutscene = true
	ScoreManager.set_jeda_cutscene(true)

	if player:
		player.z_index = 2
		var p_spr := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if p_spr:
			_mc_base_sprite_pos = p_spr.position
			_mc_base_sprite_scale = p_spr.scale

	if lift_door_left:
		lift_door_left.z_index = 0
	if lift_door_right:
		lift_door_right.z_index = 0
	if lift_frame_overlay:
		lift_frame_overlay.z_index = 1

	if prof_reza_anim:
		prof_reza_anim.play("idle")

	if flying_cert:
		flying_cert.visible = false

	if prof_interact:
		prof_interact.set("interaction_enabled", false)
	if lift_interact:
		lift_interact.set("interaction_enabled", false)

	_perbarui_y_sort_objek()
	_hubungkan_sinyal()
	call_deferred("_mulai_sekuens_pengumuman")

func _exit_tree() -> void:
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)

func _process(_delta: float) -> void:
	if _stage != HasilStage.ENTERING_LIFT:
		_perbarui_y_sort_objek()

func _perbarui_y_sort_objek() -> void:
	if not player:
		return
	var y_kaki: float = player.global_position.y + (105.0 * player.scale.y)

	# Render objek di depan player (z=4) saat kaki player di belakang garis alasnya.
	if meja_direktur:
		meja_direktur.z_index = 4 if y_kaki < 498.0 else 1
	if prof_reza_npc:
		prof_reza_npc.z_index = 3 if y_kaki < 384.0 else 0
	if lemari_piala_kiri:
		lemari_piala_kiri.z_index = 4 if y_kaki < 354.0 else 1
	if lemari_piala_kanan:
		lemari_piala_kanan.z_index = 4 if y_kaki < 354.0 else 1
	if tanaman_kiri_atas:
		tanaman_kiri_atas.z_index = 4 if y_kaki < 336.0 else 1
	if tanaman_kanan_atas:
		tanaman_kanan_atas.z_index = 4 if y_kaki < 336.0 else 1
	if sofa_horizontal:
		sofa_horizontal.z_index = 4 if y_kaki < 549.0 else 1
	if sofa_vertikal:
		sofa_vertikal.z_index = 4 if y_kaki < 744.0 else 1
	if meja_kopi:
		meja_kopi.z_index = 4 if y_kaki < 687.0 else 1
	if tanaman_kiri_bawah:
		tanaman_kiri_bawah.z_index = 4 if y_kaki < 873.0 else 1

func _hubungkan_sinyal() -> void:
	if prof_interact and prof_interact.has_signal("interacted"):
		prof_interact.interacted.connect(_on_prof_interacted)
	if lift_interact and lift_interact.has_signal("interacted"):
		lift_interact.interacted.connect(_on_lift_interacted)

func _mulai_sekuens_pengumuman() -> void:
	if not is_inside_tree():
		return

	if player:
		var pos_masuk: Vector2 = spawn_masuk.global_position if spawn_masuk else Vector2(747.0, 876.0)
		var pos_awal: Vector2 = pos_masuk + Vector2(0.0, 84.0)
		await Global.mainkan_animasi_masuk_player(player, pos_awal, pos_masuk, "up", 0.58)
		if not is_inside_tree():
			return
		Global.bekukan_player_node(player, true)

		var pos_depan_meja := Vector2(723.0, 588.0)
		await Global.mainkan_animasi_masuk_player(player, pos_masuk, pos_depan_meja, "up", 1.05)
		if not is_inside_tree():
			return
		Global.bekukan_player_node(player, true)

	await get_tree().create_timer(0.25).timeout
	if not is_inside_tree():
		return

	await Global.kamera_pan_zoom(player, Vector2(723.0, 420.0), Vector2(1.02, 1.02), 0.68)
	if not is_inside_tree():
		return

	Global.mulai_sesi_dialog_bisa_skip()
	if not await _dialog_hasil(
		"Prof. Reza Auditzy",
		"Selamat datang di ruanganku, {nama_mc}! Akhirnya kamu sampai juga di lantai terakhir dalam kondisi masih bernapas.",
		"mc"
	):
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	if not await _dialog_hasil(
		"MC",
		"Huff... hampir saja lututku copot, Prof! Dari lantai satu sampai empat rasanya kayak kerja rodi berkedok tes.",
		"prof"
	):
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	if not await _dialog_hasil(
		"Prof. Reza Auditzy",
		"Haha, maaf ya! Sebenarnya semua rintangan kabel, katrol, hologram, PIN, sampai arcade tadi adalah Tes Computational Thinking rahasia untuk mengukur cara berpikirmu!",
		"mc"
	):
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	if not Global.apakah_skip_dialog_aktif():
		Global.mainkan_sfx_id("comic_shock", -1.5)
		Global.guncang_kamera_aktif(0.24, 7.5)
		_mainkan_animasi_mc_kaget()
	if not await _dialog_hasil(
		"MC",
		"OMAYGAT?! Seriusan, Prof?! Jadi aku panik dikejar waktu sambil benerin kabel dan ngadepin satpam tadi cuma buat tes Computational Thinking?!",
		"prof"
	):
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	if not await _dialog_hasil(
		"Prof. Reza Auditzy",
		"Betul sekali! Dan selamat, hasil evaluasimu dari lantai satu sampai empat sudah resmi terekam di sistem pusat.",
		"mc"
	):
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	await Global.tunggu_cutscene(0.22)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	await Global.kamera_pan_zoom(player, Vector2(723.0, 398.0), Vector2(1.07, 1.07), 0.42)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	if not Global.apakah_skip_dialog_aktif():
		Global.mainkan_sfx_id("dramatic_dun", -1.5)
		Global.guncang_kamera_aktif(0.22, 4.5)
	if not await _dialog_hasil(
		"Prof. Reza Auditzy",
		"Eits, tunggu dulu... Sebelum piagamnya kuserahkan, sebenarnya masih ada SATU ujian rahasia terakhir yang harus kamu lewati.",
		"mc"
	):
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	if not Global.apakah_skip_dialog_aktif():
		Global.mainkan_sfx_id("answer_wrong", -4.5)
		_mainkan_animasi_mc_gemetar()
	if not await _dialog_hasil(
		"MC",
		"HAAAH?! Ujian apa lagi, Prof?! Jangan bilang aku disuruh benerin kabel atau pintu rusak lagi atau ngepel satu gedung ini?!",
		"prof"
	):
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	await Global.kamera_pan_zoom(player, Vector2(723.0, 420.0), Vector2(1.02, 1.02), 0.34)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	if not Global.apakah_skip_dialog_aktif():
		Global.mainkan_sfx_id("comic_prank", -1.0)
	if not await _dialog_hasil(
		"Prof. Reza Auditzy",
		"Haha, bercanda! Muka panikmu barusan kocak banget! Sudah tidak ada ujian lagi kok... kecuali tes refleks. Nih, TANGKAP INI!",
		"mc"
	):
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	var dilewati_pra_sertifikat: bool = Global.apakah_skip_dialog_aktif()
	Global.akhiri_sesi_dialog_bisa_skip()

	if not dilewati_pra_sertifikat:
		await _mainkan_animasi_lempar_sertifikat()
		if not is_inside_tree():
			return

	if certificate_ui and certificate_ui.has_method("tampilkan_sertifikat"):
		var tgl_skrg: String = certificate_ui.format_tanggal_sekarang() if certificate_ui.has_method("format_tanggal_sekarang") else ""
		var ada_skor: bool = ScoreManager.has_method("apakah_ada_skor_tercatat") and ScoreManager.apakah_ada_skor_tercatat()
		var sudah_arsip: bool = ScoreManager.has_method("apakah_punya_sertifikat_tersimpan") and ScoreManager.apakah_punya_sertifikat_tersimpan()
		Global.main_menu_sertifikat_diperbarui = sudah_arsip
		if ada_skor or not sudah_arsip:
			ScoreManager.simpan_sertifikat_terakhir(Global.get_player_name(), tgl_skrg, not ada_skor)
		certificate_ui.tampilkan_sertifikat()
		await certificate_ui.certificate_closed
	if not is_inside_tree():
		return

	if flying_cert:
		var tw_hide := create_tween()
		tw_hide.tween_property(flying_cert, "modulate:a", 0.0, 0.2)
		await tw_hide.finished
		if not is_inside_tree():
			return
		flying_cert.visible = false
		flying_cert.modulate.a = 1.0

	Global.mulai_sesi_dialog_bisa_skip()
	if not await _dialog_hasil(
		"Prof. Reza Auditzy",
		"Nah, piagam itu sudah tercatat resmi di sistem pusat. Kalau mau lihat nilaimu lagi atau mau dipamerin ke cermin, hampiri saja mejaku kapan saja!",
		"mc"
	):
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	await Global.kamera_pan_zoom(player, Vector2(1335.0, 192.0), Vector2(1.08, 1.08), 0.75)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	_lift_unlocked = true
	Global.mainkan_sfx_id("door_unlock", -1.0)
	if lift_frame_overlay and not Global.apakah_skip_dialog_aktif():
		var tw_pulse := create_tween()
		tw_pulse.tween_property(lift_frame_overlay, "modulate", Color(1.35, 1.45, 1.6, 1.0), 0.22)
		tw_pulse.tween_property(lift_frame_overlay, "modulate", Color.WHITE, 0.28)
	await Global.tunggu_cutscene(0.35)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	if not await _dialog_hasil(
		"Prof. Reza Auditzy",
		"Pintu Lift di pojok kanan atas sudah kubuka. Cepat naik sana sebelum aku berubah pikiran ngasih ujian tambahan beneran!",
		"mc"
	):
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	await Global.kamera_kembali_ke_player(player, 0.68)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		return

	if not await _dialog_hasil(
		"MC",
		"Ampun, Prof! Saya langsung meluncur deh... Terima kasih banyak atas kejutan dan bimbingannya, Prof!",
		"prof"
	):
		Global.akhiri_sesi_dialog_bisa_skip()
		return
	Global.akhiri_sesi_dialog_bisa_skip()

	_stage = HasilStage.FREE_ROAM
	if prof_interact:
		prof_interact.set("interaction_enabled", true)
	if lift_interact:
		lift_interact.set("interaction_enabled", true)
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)
	Global.bekukan_player_node(player, false)

func _dialog_hasil(speaker: String, teks: String, partner: String = "") -> bool:
	await Global.jalankan_dialog_baris(speaker, teks, partner, true)
	if not is_inside_tree():
		return false
	# Kunci ulang jeda cutscene karena jalankan_dialog_baris melepasnya saat tutup.
	ScoreManager.set_jeda_cutscene(true)
	return true

func _siapkan_tween_mc_sprite() -> AnimatedSprite2D:
	var p_spr := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D if player else null
	if p_spr == null or not is_instance_valid(p_spr):
		return null
	if _tween_mc_reaksi and _tween_mc_reaksi.is_running():
		_tween_mc_reaksi.kill()
	p_spr.position = _mc_base_sprite_pos
	p_spr.scale = _mc_base_sprite_scale
	_tween_mc_reaksi = create_tween()
	return p_spr

func _mainkan_animasi_mc_kaget() -> void:
	var p_spr := _siapkan_tween_mc_sprite()
	if p_spr == null:
		return
	_tween_mc_reaksi.tween_property(p_spr, "scale", Vector2(_mc_base_sprite_scale.x * 1.12, _mc_base_sprite_scale.y * 0.88), 0.05)
	_tween_mc_reaksi.tween_property(p_spr, "position:y", _mc_base_sprite_pos.y - 22.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_mc_reaksi.parallel().tween_property(p_spr, "scale", Vector2(_mc_base_sprite_scale.x * 0.90, _mc_base_sprite_scale.y * 1.14), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_mc_reaksi.tween_property(p_spr, "position:y", _mc_base_sprite_pos.y, 0.10).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_tween_mc_reaksi.parallel().tween_property(p_spr, "scale", Vector2(_mc_base_sprite_scale.x * 1.06, _mc_base_sprite_scale.y * 0.94), 0.10)
	_tween_mc_reaksi.tween_property(p_spr, "scale", _mc_base_sprite_scale, 0.08)

func _mainkan_animasi_mc_gemetar() -> void:
	var p_spr := _siapkan_tween_mc_sprite()
	if p_spr == null:
		return
	for dx in [-6.0, 6.0, -5.0, 5.0, -3.0, 3.0, 0.0]:
		_tween_mc_reaksi.tween_property(p_spr, "position:x", _mc_base_sprite_pos.x + dx, 0.045)

func _mainkan_animasi_lempar_sertifikat() -> void:
	await get_tree().create_timer(0.14).timeout
	if not is_inside_tree():
		return

	Global.mainkan_sfx_id("cert_throw", -1.0)

	if flying_cert and cert_sprite and cert_shadow:
		var start_pos := Vector2(742.0, 368.0)
		var end_pos := Vector2(723.0, 462.0)
		flying_cert.global_position = start_pos
		flying_cert.modulate.a = 1.0
		flying_cert.visible = true

		cert_sprite.position = Vector2(0.0, -12.0)
		cert_sprite.scale = Vector2(0.68, 0.68)
		cert_sprite.rotation = -0.45
		cert_shadow.position = Vector2(0.0, 9.0)
		cert_shadow.scale = Vector2(0.45, 0.45)

		var dur := 0.62
		var tw := create_tween()
		tw.tween_method(
			func(u: float) -> void:
				var eased := 1.0 - pow(1.0 - u, 2.0)
				flying_cert.global_position = start_pos.lerp(end_pos, eased)
				var arc_h := -78.0 * sin(u * PI)
				cert_sprite.position = Vector2(0.0, arc_h)
				cert_sprite.rotation = lerpf(-0.45, TAU, eased)
				var sc := lerpf(0.72, 1.5, eased)
				cert_sprite.scale = Vector2(sc, sc)
				var sh_sc := lerpf(0.42, 0.95, eased) * (1.0 - 0.25 * sin(u * PI))
				cert_shadow.scale = Vector2(sh_sc, sh_sc),
			0.0,
			1.0,
			dur
		)
		await tw.finished
		if not is_inside_tree():
			return

		Global.mainkan_sfx_id("cert_land", -1.0)
		cert_sprite.rotation = 0.0
		cert_sprite.scale = Vector2(1.86, 1.17)
		var tw_land := create_tween()
		tw_land.tween_property(cert_sprite, "scale", Vector2(1.5, 1.5), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tw_land.finished

	await get_tree().create_timer(0.18).timeout

func _on_prof_interacted(_obj: Node) -> void:
	if _stage != HasilStage.FREE_ROAM or _sedang_buka_sertifikat or not Global.boleh_interaksi():
		return
	_sedang_buka_sertifikat = true
	Global.sedang_cutscene = true
	ScoreManager.set_jeda_cutscene(true)
	Global.bekukan_player_node(player, true)
	Global.mainkan_sfx_id("interact", -2.0)

	await Global.jalankan_dialog_baris(
		"Prof. Reza Auditzy",
		"Mau ngecek skor Computational Thinking kamu lagi ya, {nama_mc}? Tenang, kali ini beneran tidak ada ujian dadakan kok. Ini piagamnya!",
		"mc",
		true
	)
	if not is_inside_tree():
		_sedang_buka_sertifikat = false
		return

	if certificate_ui and certificate_ui.has_method("tampilkan_sertifikat"):
		certificate_ui.tampilkan_sertifikat()
		await certificate_ui.certificate_closed
	if not is_inside_tree():
		_sedang_buka_sertifikat = false
		return

	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)
	Global.bekukan_player_node(player, false)
	_sedang_buka_sertifikat = false

func _on_lift_interacted(_obj: Node) -> void:
	if _stage != HasilStage.FREE_ROAM or not Global.boleh_interaksi():
		return
	if not _lift_unlocked:
		Global.mainkan_sfx_id("scanner_denied", -1.0)
		await Global.jalankan_dialog_baris("Prof. Reza Auditzy", "Eits, mau kabur ke mana? Temui aku di meja dulu buat ambil piagammu ya!")
		return

	_stage = HasilStage.ENTERING_LIFT
	Global.sedang_cutscene = true
	ScoreManager.set_jeda_cutscene(true)
	if lift_interact:
		lift_interact.set("interaction_enabled", false)
	if prof_interact:
		prof_interact.set("interaction_enabled", false)
	Global.bekukan_player_node(player, true)

	if lift_door_left and lift_door_right:
		Global.mainkan_sfx_id("door_sliding", -2.0)
		var tw_open := create_tween().set_parallel(true)
		tw_open.tween_property(lift_door_left, "position:x", 1248.0, 0.82).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_open.tween_property(lift_door_left, "scale:x", 0.20, 0.82).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_open.tween_property(lift_door_right, "position:x", 1422.0, 0.82).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_open.tween_property(lift_door_right, "scale:x", 0.20, 0.82).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await tw_open.finished
		if not is_inside_tree():
			return

	# Kompensasi offset sprite -3.65 agar player tepat di tengah kabin lift (x=1335.0).
	if wall_lift_door:
		wall_lift_door.set_deferred("disabled", true)
	if player:
		var p_col := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if p_col:
			p_col.disabled = true
		if lift_interior:
			lift_interior.z_as_relative = false
			lift_interior.z_index = -1
		player.z_as_relative = false
		player.z_index = 1
		for front_spr in [lift_door_left, lift_door_right, lift_frame_overlay]:
			if front_spr:
				front_spr.z_as_relative = false
				front_spr.z_index = 3

		var anim_spr := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if anim_spr:
			anim_spr.speed_scale = 1.0
			anim_spr.play("move_up")

		var base_scale: Vector2 = player.scale
		var tw_walk := create_tween().set_parallel(true)
		tw_walk.tween_property(player, "global_position", Vector2(1338.65, 148.0), 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw_walk.tween_property(player, "scale", base_scale * 0.88, 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw_walk.finished
		if not is_inside_tree():
			return

		if anim_spr:
			anim_spr.play("idle_down")
		await get_tree().create_timer(0.18).timeout
		if not is_inside_tree():
			return

	if lift_door_left and lift_door_right:
		Global.mainkan_sfx_id("door_sliding", -3.0)
		var tw_close := create_tween().set_parallel(true)
		tw_close.tween_property(lift_door_left, "position:x", 1302.0, 0.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_close.tween_property(lift_door_left, "scale:x", 1.5, 0.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_close.tween_property(lift_door_right, "position:x", 1368.0, 0.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_close.tween_property(lift_door_right, "scale:x", 1.5, 0.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await tw_close.finished
		if not is_inside_tree():
			return
		Global.mainkan_sfx_id("elevator_move", -1.0)
		await get_tree().create_timer(0.25).timeout
		if not is_inside_tree():
			return

	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)
	Global.transisi_ke_scene("res://scenes/ui/credit_scene.tscn", "", 0.65, Color.BLACK)
