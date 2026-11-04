extends Node2D

signal door_entered

const TEX_LAMP_RED: Texture2D = preload("res://assets/puzzle/puzzle_lantai_3/world/door_lamp_red.png")
const TEX_LAMP_GREEN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_3/world/door_lamp_green.png")

@onready var door_left: Sprite2D = get_node_or_null("DoorLeft")
@onready var door_right: Sprite2D = get_node_or_null("DoorRight")
@onready var lamp: Sprite2D = get_node_or_null("IndicatorLamp")
@onready var collider: CollisionShape2D = get_node_or_null("StaticBody2D/CollisionShape2D")
@onready var exit_area: Area2D = get_node_or_null("ExitArea")

var is_open: bool = false
var _sedang_transisi: bool = false

func _ready() -> void:
	if lamp:
		lamp.texture = TEX_LAMP_RED
	if collider:
		collider.disabled = false
	if exit_area and not exit_area.body_entered.is_connected(_on_exit_body_entered):
		exit_area.body_entered.connect(_on_exit_body_entered)

func open_door() -> void:
	if is_open:
		return
	is_open = true
	
	if lamp:
		lamp.texture = TEX_LAMP_GREEN
	if collider:
		collider.set_deferred("disabled", true)
	
	if door_left and door_right:
		var tw := create_tween().set_parallel(true)
		# Slide left panel further left
		tw.tween_property(door_left, "position:x", -52.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(door_left, "scale:x", 0.15, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		# Slide right panel further right
		tw.tween_property(door_right, "position:x", 52.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(door_right, "scale:x", 0.15, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func _on_exit_body_entered(body: Node2D) -> void:
	if not is_open or _sedang_transisi:
		return
	if body is CharacterBody2D and body.name == "Player":
		_sedang_transisi = true
		door_entered.emit()
