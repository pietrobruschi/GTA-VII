class_name Interactable
extends Node3D

signal interacted(actor: Node3D)
@export var prompt_text: String = "E / Invio · Interagisci"
@export var interaction_enabled: bool = true
@export var interaction_range: float = 3.2

func _ready() -> void:
	add_to_group("interactables")

func can_interact(actor: Node3D) -> bool:
	return interaction_enabled and is_instance_valid(actor) and global_position.distance_to(actor.global_position) <= interaction_range

func get_prompt() -> String:
	return prompt_text

func interact(actor: Node3D) -> void:
	if can_interact(actor):
		interacted.emit(actor)
