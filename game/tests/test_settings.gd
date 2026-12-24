extends TestCase
## What the player likes, kept on the phone.

const TRY := "user://test_settings.cfg"


func test_kept_and_found_again() -> void:
	var before := [Settings.music, Settings.sounds, Settings.vibration, Settings.shake, Settings.flashes]
	Settings.file = TRY
	Settings.music = 3
	Settings.sounds = 0
	Settings.vibration = false
	Settings.shake = false
	Settings.save_all()
	Settings.music = 9
	Settings.sounds = 9
	Settings.vibration = true
	Settings.shake = true
	Settings.load_all()
	check_equal([Settings.music, Settings.sounds, Settings.vibration, Settings.shake], [3, 0, false, false], "the same again")
	check_equal(Settings.shake_part(), 0.0, "nothing shakes")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(Settings.SOUND_BUS)), "0 is silence")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index(Settings.MUSIC_BUS)), "3 is not")
	DirAccess.remove_absolute(TRY)
	Settings.file = Settings.FILE
	Settings.music = before[0]
	Settings.sounds = before[1]
	Settings.vibration = before[2]
	Settings.shake = before[3]
	Settings.flashes = before[4]
	Settings.use_volumes()


func test_volume_bar() -> void:
	check_equal(VolumeBar.volume_at(0.0, 400.0), 0, "the left edge is silence")
	check_equal(VolumeBar.volume_at(30.0, 400.0), 1, "the first block")
	check_equal(VolumeBar.volume_at(400.0, 400.0), Settings.MOST, "the last block")
	check_equal(VolumeBar.volume_at(900.0, 400.0), Settings.MOST, "past the end")
