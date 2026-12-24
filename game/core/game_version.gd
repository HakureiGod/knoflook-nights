class_name GameVersion
extends RefCounted
## The version every build shows, so you always know which one you are playing.


## GitHub fills in the build number; it stays 0 when you run the game from the editor.
static func text() -> String:
	var version: String = "v%s" % ProjectSettings.get_setting("application/config/version", "?")
	var build: int = ProjectSettings.get_setting("application/config/build", 0)
	return version if build == 0 else "%s · build %d" % [version, build]
