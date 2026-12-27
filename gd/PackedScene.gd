
extends Node

var Wide_Corner : PackedScene = ResourceLoader.load("res://Scenes/Walls/Stone_Corner_Wide.tscn")

var NormalPost: PackedScene = ResourceLoader.load("res://Scenes/Defense/NormalPost.tscn")
var PriorityPost : PackedScene = ResourceLoader.load("res://Scenes/Defense/PriorityPost.tscn")
var RangePost : PackedScene = ResourceLoader.load("res://Scenes/Defense/RangePost.tscn")
var Hospital:PackedScene = ResourceLoader.load("res://Scenes/Community/hospital.tscn")
var WaterMill :PackedScene = ResourceLoader.load("res://Scenes/Farms/watermill.tscn")
var Archery :PackedScene = ResourceLoader.load("res://Scenes/Defense/Archery.tscn")
#towers
var Tower :PackedScene = ResourceLoader.load("res://Scenes/Defense/Towers/RawTower.tscn")
var CatapultTower :PackedScene = ResourceLoader.load("res://Scenes/Defense/Towers/CatapultTower.tscn")
var ArcheryTower : PackedScene = ResourceLoader.load("res://Scenes/Defense/Towers/ArcheryTower.tscn")
var CanonTower : PackedScene = ResourceLoader.load("res://Scenes/Defense/Towers/CanonTower.tscn")

func _ready():
	pass
