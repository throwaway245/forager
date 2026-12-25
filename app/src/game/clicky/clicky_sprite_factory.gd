class_name ClickySpriteFactory
extends RefCounted
## Generates crisp cached pixel-art ImageTextures matching the h4rd3r palette
## for Clicky Islands buildings, resource nodes, ship, villagers, and golems.

static var _cache: Dictionary[String, ImageTexture] = {}


static func get_node_texture(kind: StringName) -> ImageTexture:
	var key: String = "node_" + String(kind)
	if _cache.has(key):
		return _cache[key]
	if kind == &"chest":
		var chest_tex: ImageTexture = _get_chest_frame_texture(0)
		_cache[key] = chest_tex
		return chest_tex
	var tex: ImageTexture
	match kind:
		&"wood":
			tex = _make_driftwood()
		&"berries":
			tex = _make_berry_bush()
		&"honey":
			tex = _make_beehive()
		&"wheat":
			tex = _make_wheat_patch()
		&"fish":
			tex = _make_fish_spot()
		&"iron_ore":
			tex = _make_iron_vein()
		&"amber":
			tex = _make_amber_deposit()
		&"pearls":
			tex = _make_pearl_oyster()
		&"ruin":
			tex = _make_ancient_ruin()
		_:
			tex = _make_berry_bush()
	tex = _add_outline(tex)
	_cache[key] = tex
	return tex


static func get_chest_texture(frame_index: int = 0) -> ImageTexture:
	var key: String = "chest_%d" % frame_index
	if _cache.has(key):
		return _cache[key]
	var tex: ImageTexture = _get_chest_frame_texture(frame_index)
	_cache[key] = tex
	return tex


static func _get_chest_frame_texture(frame_index: int) -> ImageTexture:
	var sheet: Texture2D = WorldChest.get_sheet()
	if sheet == null:
		return ImageTexture.create_from_image(
			Image.create(WorldChest.FRAME_SIZE.x, WorldChest.FRAME_SIZE.y, false, Image.FORMAT_RGBA8)
		)
	var src: Image = sheet.get_image()
	var clamped_frame: int = clampi(frame_index, 0, WorldChest.FRAME_COUNT - 1)
	var region := Rect2i(
		Vector2i(clamped_frame * WorldChest.FRAME_SIZE.x, 0),
		WorldChest.FRAME_SIZE
	)
	var frame_img: Image = src.get_region(region)
	return ImageTexture.create_from_image(frame_img)


static func get_building_texture(kind: StringName) -> ImageTexture:
	var key: String = "bld_" + String(kind)
	if _cache.has(key):
		return _cache[key]
	var tex: ImageTexture
	match kind:
		&"hut":
			tex = _make_house(Color("#8a5b34"), Color("#c9924c"), false)
		&"cottage":
			tex = _make_house(Color("#d8d0c0"), Color("#b84b44"), true)
		&"lumber_mill":
			tex = _make_workshop(Color("#8a5b34"), Color("#c38332"), Color("#6d4623"))
		&"masonry":
			tex = _make_workshop(Color("#7a736b"), Color("#535f69"), Color("#b6b0a4"))
		&"farm":
			tex = _make_farm_plot()
		&"bakery":
			tex = _make_workshop(Color("#d49c6a"), Color("#b85240"), Color("#f2d184"))
		&"brewery":
			tex = _make_workshop(Color("#85522f"), Color("#d99834"), Color("#e8c068"))
		&"smeltery":
			tex = _make_workshop(Color("#4a525c"), Color("#e06834"), Color("#8e99a6"))
		&"jeweler":
			tex = _make_workshop(Color("#b6b0a4"), Color("#42a5c9"), Color("#f2c84b"))
		&"market":
			tex = _make_market()
		&"cauldron":
			tex = _make_cauldron()
		&"watchtower":
			tex = _make_watchtower()
		&"apiary":
			tex = _make_apiary()
		&"meadery":
			tex = _make_workshop(Color("#8a5b24"), Color("#d98a2c"), Color("#f2b63c"))
		&"windmill":
			tex = _make_windmill()
		&"smokehouse":
			tex = _make_smokehouse()
		&"fishing_pier":
			tex = _make_pier()
		&"oyster_farm":
			tex = _make_oyster_farm()
		&"flower_bed":
			tex = _make_flower_bed()
		&"park_bench":
			tex = _make_bench()
		&"lantern_post":
			tex = _make_lantern_post()
		&"banner_pole":
			tex = _make_banner_pole()
		&"fountain":
			tex = _make_fountain()
		&"stone_statue":
			tex = _make_statue()
		_:
			tex = _make_house(Color("#8a5b34"), Color("#c9924c"), false)
	tex = _add_outline(tex)
	_cache[key] = tex
	return tex


static func get_ship_texture() -> ImageTexture:
	var key: String = "ship"
	if _cache.has(key):
		return _cache[key]
	var img: Image = Image.create(36, 28, false, Image.FORMAT_RGBA8)
	var hull: Color = Color("#6e4326")
	var hull_dark: Color = Color("#422616")
	var deck: Color = Color("#a8703f")
	var sail: Color = Color("#efe9dc")
	var sail_sh: Color = Color("#ccc2ad")
	var mast: Color = Color("#543520")
	var flag: Color = Color("#d94c4c")
	var outline: Color = Color("#241918")
	# Mast & flag
	_rect(img, 17, 3, 2, 16, mast)
	_rect(img, 19, 3, 5, 3, flag)
	# Billowing sail
	for y: int in range(6, 17):
		var w: int = 8 + (2 if y > 8 and y < 15 else 0)
		var sx: int = 19
		_rect(img, sx, y, w, 1, sail_sh if y > 13 else sail)
		img.set_pixel(sx + w, y, outline)
	# Hull
	for y: int in range(18, 25):
		var pad: int = maxi(0, y - 20)
		_rect(img, 3 + pad, y, 30 - pad * 2, 1, deck if y == 18 else (hull if y < 22 else hull_dark))
		img.set_pixel(2 + pad, y, outline)
		img.set_pixel(33 - pad, y, outline)
	_rect(img, 7, 25, 22, 1, Color("#e8f7f7")) # water foam!
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_worker_texture(is_golem: bool) -> ImageTexture:
	var key: String = "golem" if is_golem else "villager"
	if _cache.has(key):
		return _cache[key]
	var img: Image = Image.create(12, 14, false, Image.FORMAT_RGBA8)
	var out: Color = Color("#241918")
	if is_golem:
		_rect(img, 2, 2, 8, 9, Color("#6b7885"))
		_rect(img, 3, 3, 6, 7, Color("#8c9aa8"))
		_rect(img, 4, 4, 4, 2, Color("#4ef2d2"))
		_rect(img, 1, 4, 1, 5, Color("#56626e"))
		_rect(img, 10, 4, 1, 5, Color("#56626e"))
		_rect(img, 3, 11, 2, 2, out)
		_rect(img, 7, 11, 2, 2, out)
		_rect(img, 5, 7, 2, 2, Color("#f2c84b"))
	else:
		# Straw hat / hair
		_rect(img, 3, 1, 6, 2, Color("#d6a34a"))
		_rect(img, 2, 2, 8, 1, Color("#b88342"))
		# Face
		_rect(img, 3, 3, 6, 4, Color("#f0caa0"))
		img.set_pixel(4, 4, out)
		img.set_pixel(7, 4, out)
		# Tunic
		_rect(img, 3, 7, 6, 4, Color("#3f7ea8"))
		_rect(img, 2, 7, 1, 3, Color("#306385"))
		_rect(img, 9, 7, 1, 3, Color("#306385"))
		# Boots
		_rect(img, 3, 11, 2, 2, Color("#543520"))
		_rect(img, 7, 11, 2, 2, Color("#543520"))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _make_berry_bush() -> ImageTexture:
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_blob(img, 8, 9, 6, 5, Color("#2f5c3a"))
	_blob(img, 8, 8, 5, 4, Color("#498249"))
	_blob(img, 6, 7, 3, 2, Color("#68a856"))
	for pt: Vector2i in [Vector2i(5, 7), Vector2i(10, 6), Vector2i(8, 10), Vector2i(11, 9)]:
		_rect(img, pt.x, pt.y, 2, 2, Color("#d94158"))
		img.set_pixel(pt.x, pt.y, Color("#ff8fa0"))
	return ImageTexture.create_from_image(img)


static func _make_wheat_patch() -> ImageTexture:
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_rect(img, 1, 10, 14, 5, Color("#7d522d"))
	for sx: int in [3, 6, 9, 12]:
		_rect(img, sx, 4, 1, 9, Color("#c7952c"))
		_rect(img, sx - 1, 3, 2, 3, Color("#f2d04b"))
		img.set_pixel(sx, 2, Color("#fff2a6"))
	return ImageTexture.create_from_image(img)


static func _make_fish_spot() -> ImageTexture:
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_blob(img, 8, 9, 6, 4, Color("#56a5c4"))
	_rect(img, 3, 7, 10, 1, Color("#d8f6f7"))
	_rect(img, 5, 11, 6, 1, Color("#d8f6f7"))
	# Leaping fish
	_rect(img, 6, 6, 5, 3, Color("#e87f3a"))
	_rect(img, 11, 7, 2, 1, Color("#e87f3a"))
	img.set_pixel(7, 7, Color("#1f1b1d"))
	return ImageTexture.create_from_image(img)


static func _make_iron_vein() -> ImageTexture:
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_blob(img, 8, 10, 6, 5, Color("#3e495a"))
	_blob(img, 8, 9, 5, 4, Color("#5e6a7a"))
	_rect(img, 5, 7, 3, 2, Color("#b6c6d9"))
	_rect(img, 9, 9, 3, 2, Color("#9eb2c7"))
	img.set_pixel(6, 7, Color("#eef5fc"))
	return ImageTexture.create_from_image(img)


static func _make_amber_deposit() -> ImageTexture:
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_blob(img, 8, 10, 6, 5, Color("#5a3b29"))
	_rect(img, 6, 4, 4, 7, Color("#d97e24"))
	_rect(img, 5, 6, 6, 4, Color("#f2a638"))
	_rect(img, 7, 5, 2, 3, Color("#ffe38a"))
	return ImageTexture.create_from_image(img)


static func _make_pearl_oyster() -> ImageTexture:
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_blob(img, 8, 10, 6, 4, Color("#60677a"))
	_blob(img, 8, 9, 5, 3, Color("#8b94ab"))
	_blob(img, 8, 8, 2, 2, Color("#f7fbff"))
	img.set_pixel(7, 7, Color("#ffffff"))
	return ImageTexture.create_from_image(img)


static func _make_ancient_ruin() -> ImageTexture:
	var img: Image = Image.create(18, 18, false, Image.FORMAT_RGBA8)
	_rect(img, 2, 12, 14, 5, Color("#535f69"))
	_rect(img, 3, 4, 3, 9, Color("#91887c"))
	_rect(img, 12, 6, 3, 7, Color("#91887c"))
	_rect(img, 2, 3, 14, 2, Color("#b6b0a4"))
	# Glowing rune
	_rect(img, 8, 8, 2, 3, Color("#6cf2dc"))
	img.set_pixel(8, 7, Color("#d4fff7"))
	return ImageTexture.create_from_image(img)


static func _make_beehive() -> ImageTexture:
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	# Log stump with a golden skep hive and busy bees.
	_rect(img, 3, 11, 10, 4, Color("#7a5228"))
	_rect(img, 5, 5, 6, 6, Color("#e8a83c"))
	_rect(img, 6, 3, 4, 2, Color("#f2b63c"))
	_rect(img, 5, 7, 6, 1, Color("#c47f24"))
	_rect(img, 5, 9, 6, 1, Color("#c47f24"))
	img.set_pixel(7, 8, Color("#8a5a14"))
	for pt: Vector2i in [Vector2i(1, 4), Vector2i(13, 3), Vector2i(12, 6), Vector2i(2, 6)]:
		img.set_pixel(pt.x, pt.y, Color("#1b1519"))
		img.set_pixel(pt.x + 1, pt.y, Color("#f5e6a8"))
	return ImageTexture.create_from_image(img)


static func _make_apiary() -> ImageTexture:
	var img: Image = Image.create(28, 24, false, Image.FORMAT_RGBA8)
	# Three stacked hive boxes on legs, flowers below, bees orbiting.
	_rect(img, 6, 18, 16, 2, Color("#7a5228"))
	_rect(img, 4, 20, 3, 3, Color("#5e3d1e"))
	_rect(img, 21, 20, 3, 3, Color("#5e3d1e"))
	for row: int in range(3):
		var y: int = 6 + row * 4
		var shade: Color = Color("#e8a83c") if row == 1 else Color("#f2c04e")
		_rect(img, 6, y, 16, 4, shade)
		_rect(img, 6, y + 3, 16, 1, Color("#b57e20"))
		img.set_pixel(13, y + 1, Color("#8a5a14"))
	_rect(img, 12, 2, 4, 4, Color("#f5d98a"))
	for pt: Vector2i in [Vector2i(2, 6), Vector2i(24, 8), Vector2i(22, 3), Vector2i(4, 10)]:
		img.set_pixel(pt.x, pt.y, Color("#1b1519"))
		img.set_pixel(pt.x + 1, pt.y, Color("#ffe9a8"))
	for fx: int in [3, 10, 17, 24]:
		img.set_pixel(fx, 22, Color("#d94158"))
		img.set_pixel(fx, 23, Color("#3d6e3b"))
	return ImageTexture.create_from_image(img)


static func _make_windmill() -> ImageTexture:
	var img: Image = Image.create(24, 28, false, Image.FORMAT_RGBA8)
	# Sails (cross) and hub
	_rect(img, 11, 0, 2, 11, Color("#e8d9b0"))
	_rect(img, 2, 5, 20, 2, Color("#e8d9b0"))
	_rect(img, 10, 4, 4, 4, Color("#6d4623"))
	# Tapered stone tower
	_rect(img, 8, 10, 8, 18, Color("#b8ab90"))
	_rect(img, 7, 8, 10, 3, Color("#8a5b34"))
	_rect(img, 11, 22, 3, 6, Color("#4a2f1a"))
	_rect(img, 10, 14, 4, 3, Color("#e8c85a"))
	return ImageTexture.create_from_image(img)


static func _make_smokehouse() -> ImageTexture:
	var img: Image = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	_rect(img, 2, 11, 20, 11, Color("#6d4a30"))
	_rect(img, 1, 8, 22, 4, Color("#4a4238"))
	# Tall smoking chimney
	_rect(img, 17, 1, 4, 8, Color("#535f69"))
	_rect(img, 18, 0, 2, 2, Color("#cfd4d9"))
	_rect(img, 16, 1, 2, 1, Color("#cfd4d9"))
	# Hanging fish rows
	_rect(img, 5, 14, 6, 2, Color("#d8b98a"))
	_rect(img, 13, 15, 6, 2, Color("#d8b98a"))
	_rect(img, 5, 18, 6, 2, Color("#c49a68"))
	_rect(img, 10, 19, 4, 3, Color("#2a1e1a"))
	return ImageTexture.create_from_image(img)


static func _make_pier() -> ImageTexture:
	var img: Image = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	# Water
	_rect(img, 0, 19, 24, 5, Color("#2e6d8a"))
	_rect(img, 0, 19, 24, 1, Color("#4b93b5"))
	# Deck planks and piles
	_rect(img, 2, 12, 20, 3, Color("#9c6b36"))
	_rect(img, 2, 12, 20, 1, Color("#c49a68"))
	_rect(img, 4, 15, 2, 6, Color("#6d4623"))
	_rect(img, 11, 15, 2, 6, Color("#6d4623"))
	_rect(img, 18, 15, 2, 6, Color("#6d4623"))
	# Lantern post
	_rect(img, 19, 6, 2, 7, Color("#6d4623"))
	_rect(img, 18, 3, 4, 3, Color("#ffd54f"))
	# Crate of the catch
	_rect(img, 4, 8, 7, 4, Color("#b88342"))
	_rect(img, 5, 7, 5, 2, Color("#7ec8e3"))
	return ImageTexture.create_from_image(img)


static func _make_oyster_farm() -> ImageTexture:
	var img: Image = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	# Shallow lagoon
	_rect(img, 0, 8, 24, 16, Color("#2e7d8a"))
	_rect(img, 0, 8, 24, 2, Color("#4ba3b5"))
	# Rack stakes and crossbars
	for sx: int in [4, 9, 14, 19]:
		_rect(img, sx, 6, 2, 14, Color("#6d4623"))
	_rect(img, 2, 10, 20, 2, Color("#9c6b36"))
	_rect(img, 2, 16, 20, 2, Color("#9c6b36"))
	# Pale oysters along the racks
	for oy: int in [10, 16]:
		for ox: int in [4, 8, 12, 16, 20]:
			_rect(img, ox, oy, 2, 2, Color("#eef2f5"))
	return ImageTexture.create_from_image(img)


static func _make_flower_bed() -> ImageTexture:
	var img: Image = Image.create(24, 18, false, Image.FORMAT_RGBA8)
	_rect(img, 2, 12, 20, 4, Color("#6d4c2f"))
	_rect(img, 2, 11, 20, 2, Color("#8a5f3a"))
	for fx: int in [4, 8, 12, 16, 19]:
		_rect(img, fx, 9, 1, 3, Color("#3d6e3b"))
	var cols: Array[Color] = [Color("#e05a8a"), Color("#f2c04e"), Color("#c94f7c"), Color("#f5edd6"), Color("#c4514b")]
	for i: int in range(5):
		var fx2: int = 4 + i * 4
		_rect(img, fx2, 6, 3, 3, cols[i])
		img.set_pixel(fx2 + 1, 7, Color("#fff6d8"))
	return ImageTexture.create_from_image(img)


static func _make_bench() -> ImageTexture:
	var img: Image = Image.create(24, 18, false, Image.FORMAT_RGBA8)
	_rect(img, 3, 7, 18, 2, Color("#9c6b36"))
	_rect(img, 3, 10, 18, 2, Color("#b88342"))
	_rect(img, 3, 13, 3, 3, Color("#6d4623"))
	_rect(img, 18, 13, 3, 3, Color("#6d4623"))
	_rect(img, 3, 4, 3, 3, Color("#8a5f3a"))
	_rect(img, 18, 4, 3, 3, Color("#8a5f3a"))
	_rect(img, 6, 4, 12, 2, Color("#9c6b36"))
	return ImageTexture.create_from_image(img)


static func _make_lantern_post() -> ImageTexture:
	var img: Image = Image.create(16, 24, false, Image.FORMAT_RGBA8)
	_rect(img, 7, 8, 2, 13, Color("#54473a"))
	_rect(img, 4, 21, 8, 2, Color("#3e342a"))
	_rect(img, 4, 10, 8, 1, Color("#54473a"))
	_rect(img, 5, 3, 6, 7, Color("#f5c95c"))
	_rect(img, 6, 4, 4, 5, Color("#ffe9a8"))
	_rect(img, 4, 1, 8, 2, Color("#54473a"))
	img.set_pixel(7, 1, Color("#f5c95c"))
	for pt: Vector2i in [Vector2i(1, 5), Vector2i(13, 6), Vector2i(12, 12)]:
		img.set_pixel(pt.x, pt.y, Color("#ffdf8a"))
	return ImageTexture.create_from_image(img)


static func _make_banner_pole() -> ImageTexture:
	var img: Image = Image.create(20, 26, false, Image.FORMAT_RGBA8)
	_rect(img, 4, 2, 2, 20, Color("#6d4623"))
	_rect(img, 2, 22, 8, 2, Color("#54473a"))
	_rect(img, 6, 3, 11, 8, Color("#c94f4f"))
	_rect(img, 6, 3, 11, 8, Color("#c94f4f"))
	for y: int in range(4, 11):
		img.set_pixel(16 - (1 if y > 8 else 0), y, Color("#a83a3a"))
	img.set_pixel(11, 7, Color("#f5edd6"))
	img.set_pixel(5, 1, Color("#f2c04e"))
	return ImageTexture.create_from_image(img)


static func _make_fountain() -> ImageTexture:
	var img: Image = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	# Basin and shadow
	_rect(img, 2, 20, 20, 2, Color("#3a424a"))
	_rect(img, 3, 15, 18, 5, Color("#8b8fa3"))
	_rect(img, 3, 15, 18, 2, Color("#a6abb3"))
	_rect(img, 5, 17, 14, 1, Color("#7ec8e3"))
	# Pillar and upper tier
	_rect(img, 10, 8, 4, 8, Color("#8b8fa3"))
	_rect(img, 7, 10, 10, 2, Color("#a6abb3"))
	# Spouting water
	_rect(img, 11, 3, 2, 4, Color("#bfe9ff"))
	_rect(img, 8, 5, 2, 2, Color("#bfe9ff"))
	_rect(img, 14, 5, 2, 2, Color("#bfe9ff"))
	return ImageTexture.create_from_image(img)


static func _make_statue() -> ImageTexture:
	var img: Image = Image.create(20, 26, false, Image.FORMAT_RGBA8)
	_rect(img, 4, 20, 12, 4, Color("#7d766c"))
	_rect(img, 6, 17, 8, 3, Color("#91887c"))
	# Winged figure
	_rect(img, 8, 8, 4, 9, Color("#b6b0a4"))
	_rect(img, 9, 5, 3, 3, Color("#c9c3b6"))
	_rect(img, 2, 7, 6, 2, Color("#a8a29e"))
	_rect(img, 12, 6, 6, 2, Color("#a8a29e"))
	img.set_pixel(13, 4, Color("#f2c04e"))
	_rect(img, 3, 23, 14, 1, Color("#91887c"))
	return ImageTexture.create_from_image(img)


static func _make_house(wall: Color, roof: Color, big: bool) -> ImageTexture:
	var size: int = 24 if big else 20
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var out: Color = Color("#2a1e1a")
	var w_x: int = 3
	var w_w: int = size - 6
	var r_top: int = 3 if big else 4
	# Walls
	_rect(img, w_x, size - 10, w_w, 9, wall)
	_rect(img, w_x, size - 2, w_w, 1, out)
	# Door & window
	_rect(img, (size >> 1) - 2, size - 7, 4, 6, Color("#4a2e1b"))
	if big:
		_rect(img, w_x + 2, size - 8, 3, 3, Color("#f2d57c"))
		_rect(img, size - w_x - 5, size - 8, 3, 3, Color("#f2d57c"))
	# Roof triangle
	for y: int in range(r_top, size - 9):
		var span: int = (y - r_top) * 2 + 4
		var sx: int = clampi((size - span) >> 1, 1, size - 2)
		var sw: int = mini(span, size - 2)
		_rect(img, sx, y, sw, 1, roof.darkened(0.18) if y == size - 10 else roof)
	return ImageTexture.create_from_image(img)


static func _make_workshop(wall: Color, roof: Color, accent: Color) -> ImageTexture:
	var img: Image = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	_rect(img, 2, 10, 20, 12, wall)
	_rect(img, 1, 7, 22, 4, roof)
	_rect(img, 2, 21, 20, 1, Color("#2a1e1a"))
	_rect(img, 5, 14, 5, 7, Color("#3e281b"))
	_rect(img, 13, 13, 6, 5, accent)
	# Chimney
	_rect(img, 17, 2, 4, 6, Color("#535f69"))
	_rect(img, 16, 2, 6, 1, Color("#3a424a"))
	return ImageTexture.create_from_image(img)


static func _make_farm_plot() -> ImageTexture:
	var img: Image = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	_rect(img, 2, 4, 20, 18, Color("#704721"))
	for row_y: int in [6, 11, 16]:
		_rect(img, 4, row_y, 16, 3, Color("#573517"))
		for cx: int in range(5, 19, 3):
			_rect(img, cx, row_y - 1, 2, 3, Color("#e8c048"))
	_rect(img, 1, 3, 22, 1, Color("#9e6b35"))
	_rect(img, 1, 21, 22, 1, Color("#9e6b35"))
	return ImageTexture.create_from_image(img)


static func _make_market() -> ImageTexture:
	var img: Image = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	_rect(img, 2, 12, 20, 10, Color("#8a5b34"))
	_rect(img, 2, 13, 20, 2, Color("#d4a26a"))
	# Striped awning
	for x: int in range(2, 22):
		var col: Color = Color("#e05248") if (floori(float(x) / 3.0) % 2 == 0) else Color("#f2eee4")
		_rect(img, x, 6, 1, 6, col)
	# Coin sign
	_rect(img, 10, 15, 4, 4, Color("#f2c84b"))
	return ImageTexture.create_from_image(img)


static func _make_cauldron() -> ImageTexture:
	var img: Image = Image.create(22, 22, false, Image.FORMAT_RGBA8)
	_blob(img, 11, 14, 7, 6, Color("#2f323b"))
	_blob(img, 11, 10, 6, 3, Color("#3f4452"))
	_blob(img, 11, 10, 4, 2, Color("#a152e8"))
	_rect(img, 9, 6, 2, 3, Color("#c988ff"))
	_rect(img, 13, 5, 1, 2, Color("#e4c4ff"))
	# Glow embers underneath
	_rect(img, 7, 19, 8, 2, Color("#e06834"))
	return ImageTexture.create_from_image(img)


static func _make_watchtower() -> ImageTexture:
	var img: Image = Image.create(22, 26, false, Image.FORMAT_RGBA8)
	_rect(img, 7, 9, 8, 16, Color("#7a736b"))
	_rect(img, 5, 5, 12, 5, Color("#535f69"))
	_rect(img, 4, 3, 14, 3, Color("#3c6e91"))
	_rect(img, 10, 1, 2, 3, Color("#d94c4c"))
	_rect(img, 9, 13, 4, 4, Color("#2a1e1a"))
	return ImageTexture.create_from_image(img)


static func _rect(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for py: int in range(maxi(0, y), mini(img.get_height(), y + h)):
		for px: int in range(maxi(0, x), mini(img.get_width(), x + w)):
			img.set_pixel(px, py, color)


static func _blob(img: Image, cx: int, cy: int, rx: int, ry: int, color: Color) -> void:
	for py: int in range(maxi(0, cy - ry), mini(img.get_height(), cy + ry + 1)):
		for px: int in range(maxi(0, cx - rx), mini(img.get_width(), cx + rx + 1)):
			var dx: float = float(px - cx) / float(maxi(1, rx))
			var dy: float = float(py - cy) / float(maxi(1, ry))
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(px, py, color)


static func _make_driftwood() -> ImageTexture:
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for log_origin: Vector2i in [Vector2i(1, 11), Vector2i(3, 7)]:
		img.fill_rect(Rect2i(log_origin, Vector2i(12, 4)), Color("#8a5b34"))
		img.fill_rect(Rect2i(log_origin, Vector2i(12, 1)), Color("#a9743f"))
		img.fill_rect(Rect2i(log_origin + Vector2i(9, 0), Vector2i(3, 4)), Color("#d8ab6c"))
		img.set_pixelv(log_origin + Vector2i(10, 1), Color("#8a5b34"))
	return ImageTexture.create_from_image(img)


static func _add_outline(tex: ImageTexture) -> ImageTexture:
	var src: Image = tex.get_image()
	var w: int = src.get_width()
	var h: int = src.get_height()
	var dst: Image = src.duplicate()
	var outline := Color("#231919")
	for y: int in h:
		for x: int in w:
			if src.get_pixel(x, y).a > 0.1:
				continue
			var touches: bool = false
			for off: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var nx: int = x + off.x
				var ny: int = y + off.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and src.get_pixel(nx, ny).a > 0.1:
					touches = true
					break
			if touches:
				dst.set_pixel(x, y, outline)
	return ImageTexture.create_from_image(dst)
