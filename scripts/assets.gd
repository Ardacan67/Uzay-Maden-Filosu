extends RefCounted

# A Git pull can add source textures before the editor builds the import cache.
static func needs_source(path: String) -> bool:
	if not OS.has_feature("editor") or not FileAccess.file_exists(path):
		return false
	var config := ConfigFile.new()
	if config.load(path + ".import") != OK:
		return true
	var cached: String = config.get_value("remap","path","")
	return cached.is_empty() or not FileAccess.file_exists(cached)

static func font_for(path: String) -> Font:
	if needs_source(path):
		var font := FontFile.new()
		font.data = FileAccess.get_file_as_bytes(path)
		return font
	return load(path) as Font

static func texture_for(path: String) -> Texture2D:
	if needs_source(path):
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
