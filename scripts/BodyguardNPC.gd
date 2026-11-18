extends InteractableObject

signal bodyguard_departed

@export var anim_fps: float = 2.6

@onready var sprite_bg: Sprite2D = get_node_or_null("Sprite2D")
@onready var blocker_col: CollisionShape2D = get_node_or_null("StaticBody2D/CollisionShape2D")

var _anim_timer: float = 0.0
var _frame_seq: Array[int] = [0, 1, 2, 1, 3, 0]
var _seq_idx: int = 0
var _task_selesai: bool = false
var _sudah_minggir: bool = false
var _sedang_interaksi: bool = false

func _ready_custom() -> void:
	prompt_text = "[Tekan F]"
	prompt_offset = Vector2(0, -76)
	auto_y_sort = true
	y_sort_baseline_offset = 44.0
	modulate = Color(1.0, 1.0, 1.0, 1.0)
	visible = true

	if sprite_bg:
		sprite_bg.hframes = 4
		sprite_bg.vframes = 1
		sprite_bg.frame = 0

func _process(delta: float) -> void:
	super._process(delta)
	if sprite_bg and anim_fps > 0.0:
		_anim_timer += delta * anim_fps
		if _anim_timer >= 1.0:
			_anim_timer -= 1.0
			_seq_idx = (_seq_idx + 1) % _frame_seq.size()
			sprite_bg.frame = _frame_seq[_seq_idx]

func tandai_task_selesai() -> void:
	_task_selesai = true

func _dapatkan_player() -> CharacterBody2D:
	if player_di_dekat != null:
		return player_di_dekat
	if get_parent():
		return get_parent().get_node_or_null("Player") as CharacterBody2D
	return null

func _on_interact() -> void:
	if _sudah_minggir or _sedang_interaksi or not Global.boleh_interaksi():
		return
	_sedang_interaksi = true
	var p := _dapatkan_player()

	if not _task_selesai:
		Global.mainkan_sfx_id("interact", -2.0)
		await Global.jalankan_percakapan([
			["Bodyguard", "Pintu masih ditutup, Lu harus nyelesain game disebelah dulu"]
		], p, true)
		_sedang_interaksi = false
		return

	# Task sudah selesai: ucapkan dialog perpisahan -> animasi menghilang -> buka pintu
	Global.sedang_cutscene = true
	ScoreManager.set_jeda_cutscene(true)
	interaction_enabled = false
	Global.bekukan_player_node(p, true)

	await Global.jalankan_percakapan([
		["Bodyguard", "Giliranku pulang sudah tiba, Adios"]
	], p, false)
	if not is_inside_tree():
		Global.sedang_cutscene = false
		ScoreManager.set_jeda_cutscene(false)
		_sedang_interaksi = false
		return

	await hilang_secara_perlahan()
	if not is_inside_tree():
		Global.sedang_cutscene = false
		ScoreManager.set_jeda_cutscene(false)
		_sedang_interaksi = false
		return

	bodyguard_departed.emit()
	Global.mainkan_sfx_id("door_unlock", -1.0)
	Global.sedang_cutscene = false
	ScoreManager.set_jeda_cutscene(false)
	Global.bekukan_player_node(p, false)
	_sedang_interaksi = false

func hilang_secara_perlahan() -> void:
	if _sudah_minggir:
		return
	_sudah_minggir = true
	interaction_enabled = false

	if blocker_col:
		blocker_col.set_deferred("disabled", true)
	if has_node("CollisionShape2D"):
		var col_interact := get_node_or_null("CollisionShape2D") as CollisionShape2D
		if col_interact:
			col_interact.set_deferred("disabled", true)
	if _prompt_root:
		_prompt_root.visible = false

	if is_inside_tree():
		Global.mainkan_sfx_id("bodyguard_vanish", -1.0)
		var tw := create_tween().set_parallel(true)
		# Menghilang secara perlahan (smooth fade out modulate alpha)
		tw.tween_property(self, "modulate:a", 0.0, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		# Sedikit melayang ke atas 6px seolah larut/dissolve ke udara
		tw.tween_property(self, "position:y", position.y - 6.0, 1.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await tw.finished
	else:
		modulate.a = 0.0

	visible = false

func minggir_buka_jalan(pakai_animasi: bool = true) -> void:
	if pakai_animasi:
		await hilang_secara_perlahan()
	else:
		_sudah_minggir = true
		interaction_enabled = false
		if blocker_col:
			blocker_col.set_deferred("disabled", true)
		visible = false
