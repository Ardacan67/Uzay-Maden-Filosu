extends RefCounted

# A Git pull can add source textures before the editor builds the import cache.
static func texture_for(path: String) -> Texture2D:
	if OS.has_feature("editor") and FileAccess.file_exists(path):
		var config := ConfigFile.new()
		var cached := ""
		if config.load(path + ".import") == OK:
			cached = config.get_value("remap","path","")
		if cached.is_empty() or not FileAccess.file_exists(cached):
			var image := Image.new()
			var bytes := FileAccess.get_file_as_bytes(path)
			var result := FAILED
			match path.get_extension():
				"png": result = image.load_png_from_buffer(bytes)
				"jpg": result = image.load_jpg_from_buffer(bytes)
				"svg": result = image.load_svg_from_buffer(bytes)
			if result == OK:
				return ImageTexture.create_from_image(image)
	return load(path) as Texture2D
