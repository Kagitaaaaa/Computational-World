extends InteractableObject

signal algorithm_solved
signal algorithm_failed

@export var anim_fps: float = 3.2

@onready var sprite_arcade: Sprite2D = get_node_or_null("Sprite2D")
@onready var popup_ui: CanvasLayer = get_node_or_null("ArcadeUI")

var _anim_timer: float = 0.0
var _frame_seq: Array[int] = [0, 1, 2, 3, 2, 1]
var _seq_idx: int = 0
var _puzzle_selesai_antri: bool = false

func _ready_custom() -> void:
	prompt_text = "[Tekan F]"
	prompt_offset = Vector2(0, -118)
	auto_y_sort = true
	y_sort_baseline_offset = 5.0

	if sprite_arcade:
		sprite_arcade.hframes = 4
		sprite_arcade.vframes = 1
		sprite_arcade.frame = 1

	if popup_ui:
		popup_ui.visible = false
		if not popup_ui.ui_closed.is_connected(_on_popup_closed):
			popup_ui.ui_closed.connect(_on_popup_closed)
		if popup_ui.has_signal("algorithm_solved") and not popup_ui.algorithm_solved.is_connected(_on_algo_solved):
			popup_ui.algorithm_solved.connect(_on_algo_solved)
		if popup_ui.has_signal("algorithm_failed") and not popup_ui.algorithm_failed.is_connected(_on_algo_failed):
			popup_ui.algorithm_failed.connect(_on_algo_failed)

func konfigurasi_puzzle(data: Dictionary) -> void:
	if popup_ui and popup_ui.has_method("konfigurasi_puzzle"):
		popup_ui.konfigurasi_puzzle(data)

func _process(delta: float) -> void:
	super._process(delta)
	if sprite_arcade and anim_fps > 0.0:
		_anim_timer += delta * anim_fps
		if _anim_timer >= 1.0:
			_anim_timer -= 1.0
			_seq_idx = (_seq_idx + 1) % _frame_seq.size()
			sprite_arcade.frame = _frame_seq[_seq_idx]

func _on_interact() -> void:
	if popup_ui == null:
		return
	set_player_frozen(true)
	popup_ui.open_ui()

func _tutup_popup_aktif() -> void:
	if popup_ui:
		popup_ui.close_ui()
	else:
		_on_popup_closed()

func _on_popup_closed() -> void:
	if _puzzle_selesai_antri:
		_puzzle_selesai_antri = false
		interaction_enabled = false
		# Player tetap dibekukan untuk animasi cutscene bodyguard menghilang
		algorithm_solved.emit()
	else:
		set_player_frozen(false)

func _on_algo_solved() -> void:
	_puzzle_selesai_antri = true

func _on_algo_failed() -> void:
	algorithm_failed.emit()

