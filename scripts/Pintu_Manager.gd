extends Node2D

## Mengaktifkan dialog penutup tutorial Prof. Reza Auditzy di Ruang Lift Lantai 1.
@export var tampilkan_dialog_prof_lantai_1: bool = false

var _sedang_cutscene_lift: bool = false

func _exit_tree() -> void:
	if _sedang_cutscene_lift:
		_akhiri_cutscene(null)

func _ready() -> void:
	var player := get_node_or_null("Player") as CharacterBody2D
	var door_name: String = Global.target_door_name if Global.target_door_name != "" else "Spawn_Masuk"
	Global.target_door_name = ""

	var perlu_dialog: bool = _perlu_dialog_prof_lantai_1()
	if perlu_dialog:
		Global.tutorial_lift1_done = true
		_sedang_cutscene_lift = true
		Global.sedang_cutscene = true
		ScoreManager.set_jeda_cutscene(true)

	if player:
		var target_marker := find_child(door_name, true, false) as Marker2D
		var pos_akhir: Vector2 = target_marker.global_position if target_marker else player.global_position
		var pos_awal: Vector2 = pos_akhir + Vector2(0.0, 58.0)
		await Global.mainkan_animasi_masuk_player(player, pos_awal, pos_akhir, "up", 0.58)
		if not is_inside_tree():
			if perlu_dialog:
				_akhiri_cutscene(null)
			return

	if perlu_dialog:
		await _jalankan_dialog_prof_lantai_1(player)

func _akhiri_cutscene(player: CharacterBody2D) -> void:
	_sedang_cutscene_lift = false
	if player and is_instance_valid(player):
		Global.bekukan_player_node(player, false)
	ScoreManager.set_jeda_cutscene(false)
	Global.sedang_cutscene = false

func _perlu_dialog_prof_lantai_1() -> bool:
	if Global.tutorial_lift1_done:
		return false
	if tampilkan_dialog_prof_lantai_1:
		return true
	var sp := scene_file_path.to_lower()
	return "lantai_1_tutorial" in sp and "lift_room" in sp

func _jalankan_dialog_prof_lantai_1(player: CharacterBody2D) -> void:
	await get_tree().create_timer(0.28).timeout
	if not is_inside_tree():
		_akhiri_cutscene(null)
		return

	Global.bekukan_player_node(player, true)
	Global.mainkan_sfx_id("speaker_chime", -6.0)
	Global.mulai_sesi_dialog_bisa_skip()

	# Bingkai ruang lift sehingga pintu lift dan karakter tetap terlihat jelas di atas kotak dialog.
	await Global.kamera_pan_zoom(player, Vector2(527.0, 420.0), Vector2(0.92, 0.92), 0.72)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		_akhiri_cutscene(null)
		return

	await Global.jalankan_percakapan([
		{
			"speaker": "Prof. Reza Auditzy",
			"text": "Kerja bagus, {nama_mc}! Seluruh tahap pengenalan sudah kamu tuntaskan. Kamu sudah paham kan cara kerja tesnya?"
		},
		{
			"speaker": "MC",
			"text": "Sudah, Prof! Dari memecah masalah, menemukan keteraturan angka, menyaring petunjuk penting, sampai menyusun urutan langkah."
		},
		{
			"speaker": "Prof. Reza Auditzy",
			"text": "Tepat sekali! Mulai dari stage berikutnya adalah tes yang sesungguhnya, jadi selesaikanlah dengan baik."
		},
		{
			"speaker": "Prof. Reza Auditzy",
			"text": "Di lantai atas aku tidak bisa lagi memandumu satu per satu. Perhatikan waktu, hindari kesalahan, dan gunakan petunjuk seperlunya saja!"
		},
		{
			"speaker": "MC",
			"text": "Siap, Prof! Saya akan lebih teliti."
		},
		{
			"speaker": "Prof. Reza Auditzy",
			"text": "Sekarang silakan masuk ke Lift di depanmu untuk naik ke Lantai 2. Tunjukkan kemampuan terbaikmu, {nama_mc}!"
		},
	], player, false)
	if not is_inside_tree():
		Global.akhiri_sesi_dialog_bisa_skip()
		_akhiri_cutscene(null)
		return

	ScoreManager.set_jeda_cutscene(true)
	await Global.kamera_kembali_ke_player(player, 0.65)
	Global.akhiri_sesi_dialog_bisa_skip()
	_akhiri_cutscene(player if is_inside_tree() else null)
