extends PanelContainer
## Panel dengan bingkai pixel retro berwarna emas seperti judul game.

const RetroStyle = preload("res://scripts/ui/RetroStyle.gd")


func _ready() -> void:
	add_theme_stylebox_override("panel", RetroStyle.panel())
