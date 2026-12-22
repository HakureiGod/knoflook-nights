class_name BootScreen
extends Control
## The start screen. For now it only proves that the game runs, and which version it is.

@onready var _version: Label = %Version
@onready var _details: Label = %Details


func _ready() -> void:
	_version.text = version_text()
	_show_details()
	get_viewport().size_changed.connect(_show_details)


## The version every build shows, so you always know which one you are playing.
static func version_text() -> String:
	return "v%s" % ProjectSettings.get_setting("application/config/version", "?")


func _show_details() -> void:
	var window_size := DisplayServer.window_get_size()
	_details.text = "Godot %s\nScreen %d x %d" % [
		Engine.get_version_info().string, window_size.x, window_size.y]
