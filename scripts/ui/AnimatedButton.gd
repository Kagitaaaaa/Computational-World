extends Button
## Tombol dengan animasi hover (membesar) dan klik (mengecil).

@export var skala_hover: float = 1.08
@export var skala_tekan: float = 0.92
@export var durasi: float = 0.12

var _tween: Tween


func _ready() -> void:
	_atur_pivot()
	resized.connect(_atur_pivot)
	mouse_entered.connect(func(): _animasi(skala_hover))
	mouse_exited.connect(func(): _animasi(1.0))
	button_down.connect(func(): _animasi(skala_tekan))
	button_up.connect(func(): _animasi(skala_hover if is_hovered() else 1.0))
	visibility_changed.connect(func(): if not is_visible_in_tree(): scale = Vector2.ONE)


func _atur_pivot() -> void:
	pivot_offset = size / 2.0


func _animasi(target: float) -> void:
	if _tween and _tween.is_running():
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE * target, durasi)
