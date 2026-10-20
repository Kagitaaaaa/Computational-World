extends Area2D

@export_file("*.tscn") var target_scene: String
@export var target_door_name: String = ""

@export var terkunci: bool = false
@export var pesan_terkunci: String = "Pintu terkunci! Selesaikan task lain terlebih dahulu."

var player_di_dekat: CharacterBody2D = null
var sedang_masuk: bool = false

func _ready():
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D):
	if body is CharacterBody2D and body.name == "Player":
		player_di_dekat = body
		print("Di depan pintu. Tekan [F] untuk masuk.")

func _on_body_exited(body: Node2D):
	if body == player_di_dekat:
		player_di_dekat = null
		print("Menjauh dari pintu.")

func _process(_delta):
	if player_di_dekat != null and not sedang_masuk:
		if Input.is_action_just_pressed("action"):
			masuk_pintu()

func masuk_pintu():
	if terkunci:
		print(pesan_terkunci)
		return
	
	if target_scene == "":
		push_warning("Peringatan: target_scene belum diisi pada Inspector pintu: " + name)
		return
	
	sedang_masuk = true
	player_di_dekat.set_physics_process(false)
	
	if player_di_dekat.has_node("AnimatedSprite2D"):
		player_di_dekat.get_node("AnimatedSprite2D").play("action_" + player_di_dekat.arah_terakhir)
	
	# Simpan nama Marker2D tujuan ke Autoload Global
	Global.target_door_name = target_door_name
	
	await get_tree().create_timer(0.5).timeout
	get_tree().change_scene_to_file(target_scene)
