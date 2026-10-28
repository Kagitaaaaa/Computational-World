extends Control

@onready var btn_tutup: Button = get_node_or_null("CenterContainer/Panel/VBox/BtnTutup")
@onready var slider_suara: HSlider = get_node_or_null("CenterContainer/Panel/VBox/HBoxSuara/SliderSuara")
@onready var chk_fullscreen: CheckButton = get_node_or_null("CenterContainer/Panel/VBox/HBoxLayar/ChkFullscreen")


func _ready() -> void:
	if btn_tutup:
		btn_tutup.pressed.connect(func(): visible = false)
	if slider_suara:
		slider_suara.value_changed.connect(func(v: float):
			var db: float = linear_to_db(v / 100.0) if v > 0.0 else -80.0
			AudioServer.set_bus_volume_db(0, db)
		)
	if chk_fullscreen:
		chk_fullscreen.toggled.connect(func(on: bool):
			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED
			)
		)
