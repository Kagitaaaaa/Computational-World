extends Control

@onready var btn_exit = $TombolMenu/HBoxContainer/BtnExit
@onready var btn_setting = $TombolMenu/HBoxContainer/BtnSetting
@onready var btn_about = $TombolMenu/HBoxContainer/BtnAbout
@onready var start = $Start

func _ready():
	pass
func _on_start_pressed():
	print("Membuka Lantai 1...")
	get_tree().change_scene_to_file("res://scenes/levels/lantai_1_dekomposisi/main_room_easy.tscn")

func _on_btn_exit_pressed():
	print("Keluar game...")
	get_tree().quit()

func _on_btn_setting_pressed():
	print("Buka pengaturan...")

func _on_btn_about_pressed():
	print("Buka info...")
