extends Node2D

signal door_entered

@export_file("*.tscn") var custom_target_scene: String = ""
@export var custom_target_door: String = "Spawn_Masuk"

@onready var sprite_pintu: Sprite2D = get_node_or_null("Sprite2D")
@onready var collider: CollisionShape2D = get_node_or_null("StaticBody2D/CollisionShape2D")
@onready var exit_area: Area2D = get_node_or_null("ExitArea")

var is_open: bool = false
var _sedang_transisi: bool = false
var _player_di_dekat: CharacterBody2D = null
var _prompt_holder: InteractPrompt = null
var _anchor_pos: Vector2 = Vector2(0, -98)

func _ready() -> void:
	if sprite_pintu:
		sprite_pintu.hframes = 2
		sprite_pintu.vframes = 1
		sprite_pintu.frame = 0
	if collider:
		collider.disabled = false
	_buat_prompt_ui()
	if exit_area:
		if not exit_area.body_entered.is_connected(_on_exit_body_entered):
			exit_area.body_entered.connect(_on_exit_body_entered)
		if not exit_area.body_exited.is_connected(_on_exit_body_exited):
			exit_area.body_exited.connect(_on_exit_body_exited)

func _buat_prompt_ui() -> void:
	_prompt_holder = InteractPrompt.new()
	_prompt_holder.name = "PromptPintuKayu"
	_prompt_holder.anchor_offset = _anchor_pos
	_prompt_holder.prompt_template = "[Tekan F]"
	_prompt_holder.visible = false
	add_child(_prompt_holder)

func set_unlocked(terbuka: bool, mainkan_animasi: bool = true) -> void:
	var baru_terbuka := terbuka and not is_open
	is_open = terbuka
	if baru_terbuka and mainkan_animasi:
		Global.mainkan_sfx_id("door_open", -1.0)
	if sprite_pintu:
		sprite_pintu.frame = 1 if terbuka else 0
	if collider:
		collider.set_deferred("disabled", terbuka)
	if _prompt_holder:
		_prompt_holder.visible = terbuka and (_player_di_dekat != null) and not _sedang_transisi

func _on_exit_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.name == "Player":
		_player_di_dekat = body as CharacterBody2D
		if _prompt_holder:
			_prompt_holder.visible = is_open and not _sedang_transisi

func _on_exit_body_exited(body: Node2D) -> void:
	if body == _player_di_dekat:
		_player_di_dekat = null
		if _prompt_holder:
			_prompt_holder.visible = false

func _process(_delta: float) -> void:
	if not is_open or _sedang_transisi or _player_di_dekat == null or not Global.boleh_interaksi():
		return

	if Global.apakah_aksi_ditekan_dunia():
		_masuk_pintu()

func _masuk_pintu() -> void:
	if _sedang_transisi:
		return
	_sedang_transisi = true
	Global.mainkan_sfx_id("door_open", -1.0)
	if _prompt_holder:
		_prompt_holder.visible = false
	var p: CharacterBody2D = _player_di_dekat
	if p:
		p.velocity = Vector2.ZERO
		p.set_physics_process(false)
		var p_col := p.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if p_col:
			p_col.disabled = true
		p.arah_terakhir = "up"
		var anim_spr := p.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if anim_spr:
			anim_spr.speed_scale = 1.0
			anim_spr.play("move_up")
		var tw_walk := create_tween()
		tw_walk.tween_property(p, "global_position", global_position + Vector2(0.0, 24.0), 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw_walk.finished
	door_entered.emit()
	if custom_target_scene != "":
		Global.target_door_name = custom_target_door
		Global.transisi_ke_scene(custom_target_scene, custom_target_door, 0.38)

