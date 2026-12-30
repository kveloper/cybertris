extends SceneTree


func _initialize() -> void:
	var file := FileAccess.open("res://build/Godot-Notices.txt", FileAccess.WRITE)
	file.store_line("Godot Engine")
	file.store_line(Engine.get_license_text())
	file.store_line("\nThird-party components of the engine\n")
	for component in Engine.get_copyright_info():
		file.store_line(component.name)
		for part in component.parts:
			for credit in part.copyright:
				file.store_line("  " + credit)
			file.store_line("  " + part.license)
		file.store_line("")
	var licenses := Engine.get_license_info()
	for id in licenses:
		file.store_line("\n" + id + "\n")
		file.store_line(licenses[id])
	file.close()
	quit()
