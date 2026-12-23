extends SceneTree


func _init() -> void:
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)

	if not file:
		quit(1)

		return

	file.store_line("Godot Engine\nhttps://godotengine.org/license/\n")
	file.store_line(Engine.get_license_text())

	for component in Engine.get_copyright_info():
		file.store_line("\n" + component.name)

		for part in component.parts:
			for owner in part.copyright:
				file.store_line("Copyright (c) " + owner)

			file.store_line(part.license)
			file.store_line("\n".join(part.files))

	var licences := Engine.get_license_info()

	for id in licences:
		file.store_line("\n" + id + "\n")
		file.store_line(licences[id])

	file.close()
	quit()
