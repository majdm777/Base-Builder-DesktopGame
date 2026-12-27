extends Node3D

@export var sounds: Dictionary[StringName, AudioStreamPlayer3D]

func _ready():
	pass

func play(sound_name: StringName):
	if sounds.has(sound_name):
		sounds[sound_name].play()

func stop(sound_name: StringName):
	if sounds.has(sound_name):
		sounds[sound_name].stop()
