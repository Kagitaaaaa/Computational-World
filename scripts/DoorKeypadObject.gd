extends InteractableObject

signal pin_unlocked
signal pin_failed

@onready var popup_ui: CanvasLayer = get_node_or_null("KeypadUI")
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")

var is_unlocked: bool = false

func _ready_custom() -> void:
	prompt_text = "[Tekan F]"
	prompt_offset = Vector2(0, -52)
	if popup_ui:
		popup_ui.visible = false
		if not popup_ui.ui_closed.is_connected(_on_popup_closed):
			popup_ui.ui_closed.connect(_on_popup_closed)
		if not popup_ui.pin_correct.is_connected(_on_pin_correct):
			popup_ui.pin_correct.connect(_on_pin_correct)
		if not popup_ui.pin_incorrect.is_connected(_on_pin_incorrect):
			popup_ui.pin_incorrect.connect(_on_pin_incorrect)

func atur_pin(pin: String) -> void:
	if popup_ui and popup_ui.has_method("atur_pin"):
		popup_ui.atur_pin(pin)

func _on_interact() -> void:
	if is_unlocked:
		return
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
	set_player_frozen(false)

func _on_pin_correct() -> void:
	is_unlocked = true
	interaction_enabled = false
	pin_unlocked.emit()

func _on_pin_incorrect() -> void:
	pin_failed.emit()

func _on_pin_failed() -> void:
	pin_failed.emit()
