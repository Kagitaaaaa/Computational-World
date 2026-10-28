extends "res://scripts/ui/AnimatedButton.gd"
## Tombol pixel retro bergradasi (hijau/merah) dengan animasi hover & klik.

const RetroStyle = preload("res://scripts/ui/RetroStyle.gd")

@export_enum("hijau", "merah") var warna: String = "hijau"


func _ready() -> void:
	super()
	add_theme_stylebox_override("normal", RetroStyle.tombol(warna, "normal"))
	add_theme_stylebox_override("hover", RetroStyle.tombol(warna, "hover"))
	add_theme_stylebox_override("pressed", RetroStyle.tombol(warna, "pressed"))
	add_theme_stylebox_override("hover_pressed", RetroStyle.tombol(warna, "pressed"))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
