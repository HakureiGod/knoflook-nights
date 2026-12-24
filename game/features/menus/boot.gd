class_name BootScreen
extends Control
## The start screen. For now it only proves that the game runs, and which version it is.

const FIELD_SCENE := "res://features/world/test_field.tscn"

var _sounds := Sounds.new()
var _settings_screen := SettingsScreen.new(_sounds)

@onready var _version: Label = %Version
@onready var _field_button: Button = %FieldButton
@onready var _details: Label = %Details


func _ready() -> void:
	_version.text = version_text()
	_field_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(FIELD_SCENE))
	add_child(_sounds)
	add_child(_settings_screen)
	%SettingsButton.pressed.connect(_settings_screen.begin)
	_show_details()
	get_viewport().size_changed.connect(_show_details)


## The phone's back button.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if _settings_screen.visible:
		_settings_screen.close()
	else:
		get_tree().quit()


## The version every build shows, so you always know which one you are playing.
## GitHub fills in the build number; it stays 0 when you run the game from the editor.
static func version_text() -> String:
	var version: String = "v%s" % ProjectSettings.get_setting("application/config/version", "?")
	var build: int = ProjectSettings.get_setting("application/config/build", 0)
	return version if build == 0 else "%s · build %d" % [version, build]


func _show_details() -> void:
	var window_size := DisplayServer.window_get_size()
	_details.text = "Godot %s\nScreen %d x %d" % [
		Engine.get_version_info().string, window_size.x, window_size.y]
