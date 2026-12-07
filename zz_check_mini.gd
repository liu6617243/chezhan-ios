extends SceneTree

func _initialize() -> void:
	var f := FileAccess.open("res://zz_check_result.txt", FileAccess.WRITE)
	f.store_string("mini script ran\n")
	f.close()
	quit(0)
