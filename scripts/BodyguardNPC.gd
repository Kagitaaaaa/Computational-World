extends InteractableObject

const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")

@export var anim_fps: float = 2.6

@onready var sprite_bg: Sprite2D = get_node_or_null("Sprite2D")
@onready var blocker_col: CollisionShape2D = get_node_or_null("StaticBody2D/CollisionShape2D")

var _anim_timer: float = 0.0
var _frame_seq: Array[int] = [0, 1, 2, 1, 3, 0]
var _seq_idx: int = 0
var _sudah_minggir: bool = false
var _dialog_label: Label = null
var _tween_dialog: Tween = null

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

	_buat_label_dialog()

func _buat_label_dialog() -> void:
	_dialog_label = Label.new()
	_dialog_label.name = "BodyguardSpeech"
	_dialog_label.text = "Selesaikan mesin Arcade dulu!"
	_dialog_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialog_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dialog_label.position = Vector2(-130, -108)
	_dialog_label.size = Vector2(260, 28)
	_dialog_label.z_index = 30
	_dialog_label.visible = false
	_dialog_label.add_theme_font_override("font", FONT_PIXEL)
	_dialog_label.add_theme_font_size_override("font_size", 22)
	_dialog_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.45, 1.0))
	_dialog_label.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.08, 1.0))
	_dialog_label.add_theme_constant_override("outline_size", 4)
	add_child(_dialog_label)

func _process(delta: float) -> void:
	super._process(delta)
	if sprite_bg and anim_fps > 0.0:
		_anim_timer += delta * anim_fps
		if _anim_timer >= 1.0:
			_anim_timer -= 1.0
			_seq_idx = (_seq_idx + 1) % _frame_seq.size()
			sprite_bg.frame = _frame_seq[_seq_idx]

func _on_interact() -> void:
	if _sudah_minggir:
		return
	tampilkan_pesan_singkat("Selesaikan mesin Arcade dulu!")

func tampilkan_pesan_singkat(teks: String) -> void:
	if _dialog_label == null:
		return
	_dialog_label.text = teks
	_dialog_label.visible = true
	_dialog_label.modulate.a = 1.0
	if _tween_dialog and _tween_dialog.is_running():
		_tween_dialog.kill()
	_tween_dialog = create_tween()
	_tween_dialog.tween_interval(1.6)
	_tween_dialog.tween_property(_dialog_label, "modulate:a", 0.0, 0.35)
	_tween_dialog.tween_callback(func(): _dialog_label.visible = false)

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
	if _dialog_label:
		if _tween_dialog and _tween_dialog.is_running():
			_tween_dialog.kill()
		_dialog_label.visible = false

	if is_inside_tree():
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

