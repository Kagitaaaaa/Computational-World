extends InteractableObject

signal interacted(obj: Node)

func _on_interact() -> void:
	interacted.emit(self)

