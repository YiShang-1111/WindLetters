extends RefCounted
static func obtain(game:Node)->Texture2D:
	if not game.has_meta("vellum14"):
		var raw:=FileAccess.get_file_as_bytes("res://pigment14.bin")
		assert(raw.size()==512*512*4)
		var paper:=Image.create_from_data(512,512,false,Image.FORMAT_RGBA8,raw)
		paper.generate_mipmaps()
		game.set_meta("vellum14",ImageTexture.create_from_image(paper))
	return game.get_meta("vellum14") as Texture2D
