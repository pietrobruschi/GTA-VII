extends RefCounted
## Supplied likenesses are sampled directly from unchanged local photographs.
## Hand-traced UV polygons keep the photograph's background out of the game.

const ROCCO: Texture2D = preload("res://assets/content/m04/rocco.jpg")
const FERRARINI: Texture2D = preload("res://assets/content/m04/ferrarini.jpg")
const MADRE: Texture2D = preload("res://assets/content/m04/madre.jpg")
const INK := Color("25343d")

static func draw_person(canvas: CanvasItem, base: Vector2, scale: float, role: String) -> void:
	if role == "madre":
		_mother(canvas, base, scale)
	else:
		_professor(canvas, base, scale, role == "relatore")

static func _professor(canvas: CanvasItem, base: Vector2, scale: float, rocco: bool) -> void:
	var suit := Color("424a55") if rocco else Color("34495d")
	var shadow := Color("29333f") if rocco else Color("23394c")
	var light := Color("646d78") if rocco else Color("546e87")
	var skin := Color("cdaa8f") if rocco else Color("dfad98")
	# Tapered trousers, separate shoes, seam and restrained fabric highlights.
	_poly(canvas, base, scale, [Vector2(-13,-37), Vector2(-1,-36), Vector2(-3,-5), Vector2(-14,-5)], suit)
	_poly(canvas, base, scale, [Vector2(1,-36), Vector2(13,-37), Vector2(15,-5), Vector2(4,-5)], shadow)
	_line(canvas, base, scale, Vector2(-7,-31), Vector2(-8,-8), light, 1.1)
	_line(canvas, base, scale, Vector2(8,-31), Vector2(9,-9), suit.lightened(0.13), 1.0)
	_poly(canvas, base, scale, [Vector2(-14,-7), Vector2(-3,-7), Vector2(-2,-2), Vector2(-19,-2), Vector2(-19,-4)], INK)
	_poly(canvas, base, scale, [Vector2(4,-7), Vector2(14,-7), Vector2(20,-4), Vector2(20,-2), Vector2(4,-2)], INK)
	_line(canvas, base, scale, Vector2(-17,-3), Vector2(-3,-3), Color("7a7772"), 0.9)
	_line(canvas, base, scale, Vector2(5,-3), Vector2(18,-3), Color("7a7772"), 0.9)
	# Shirt/neck and jacket are layered so lapels and tie remain visible.
	_poly(canvas, base, scale, [Vector2(-7,-81), Vector2(7,-81), Vector2(7,-71), Vector2(-7,-71)], skin)
	_poly(canvas, base, scale, [Vector2(-17,-76), Vector2(-7,-79), Vector2(7,-79), Vector2(17,-75), Vector2(15,-34), Vector2(-15,-34)], suit)
	_poly(canvas, base, scale, [Vector2(-7,-78), Vector2(7,-78), Vector2(4,-47), Vector2(-4,-47)], Color("e8edf2"))
	_poly(canvas, base, scale, [Vector2(-8,-78), Vector2(0,-73), Vector2(-4,-65), Vector2(-10,-73)], Color("f9faf8"))
	_poly(canvas, base, scale, [Vector2(8,-78), Vector2(0,-73), Vector2(4,-65), Vector2(10,-73)], Color("d2dce7"))
	if rocco:
		_poly(canvas, base, scale, [Vector2(-2,-73), Vector2(2,-73), Vector2(3,-69), Vector2(0,-65), Vector2(-3,-69)], Color("243447"))
		_poly(canvas, base, scale, [Vector2(0,-67), Vector2(3,-46), Vector2(0,-42), Vector2(-3,-46)], Color("283a50"))
	else:
		_line(canvas, base, scale, Vector2(0,-70), Vector2(0,-46), Color("bdccdc"), 0.9)
	_poly(canvas, base, scale, [Vector2(-8,-78), Vector2(-4,-61), Vector2(-1,-45), Vector2(-12,-63), Vector2(-8,-66), Vector2(-13,-73)], light)
	_poly(canvas, base, scale, [Vector2(8,-78), Vector2(4,-61), Vector2(0,-44), Vector2(13,-63), Vector2(9,-66), Vector2(13,-72)], shadow.lightened(0.12))
	_line(canvas, base, scale, Vector2(0,-45), Vector2(0,-35), shadow, 1.0)
	canvas.draw_circle(base + Vector2(1,-42) * scale, 0.9 * scale, Color("afb1af"))
	_line(canvas, base, scale, Vector2(-13,-48), Vector2(-6,-48), light, 0.9)
	_line(canvas, base, scale, Vector2(7,-49), Vector2(13,-49), light, 0.9)
	# Arms hang naturally beside the torso, with shirt cuff and open hand.
	for side: float in [-1.0, 1.0]:
		_poly(canvas, base, scale, [Vector2(side*16,-75), Vector2(side*21,-71), Vector2(side*24,-45), Vector2(side*17,-44)], shadow if side > 0 else suit)
		_line(canvas, base, scale, Vector2(side*19,-68), Vector2(side*21,-48), light, 0.8)
		_poly(canvas, base, scale, [Vector2(side*17,-45), Vector2(side*24,-45), Vector2(side*24,-42), Vector2(side*17,-42)], Color("e5e9ec"))
		_poly(canvas, base, scale, [Vector2(side*18,-42), Vector2(side*23,-42), Vector2(side*24,-35), Vector2(side*22,-32), Vector2(side*18,-34)], skin)
		_line(canvas, base, scale, Vector2(side*21,-39), Vector2(side*22,-35), skin.darkened(0.16), 0.7)
	if rocco:
		_photo(canvas, base, scale, ROCCO, Rect2(33,8,143,173), Rect2(-17,-117,34,41), [Vector2(72,14),Vector2(102,8),Vector2(131,15),Vector2(153,28),Vector2(168,50),Vector2(171,77),Vector2(166,97),Vector2(170,111),Vector2(162,132),Vector2(150,143),Vector2(139,165),Vector2(115,179),Vector2(92,176),Vector2(73,166),Vector2(60,150),Vector2(53,135),Vector2(44,125),Vector2(41,106),Vector2(36,89),Vector2(40,64),Vector2(44,42),Vector2(55,24)])
	else:
		_photo(canvas, base, scale, FERRARINI, Rect2(30,13,166,247), Rect2(-16,-118,32,43), [Vector2(58,21),Vector2(94,13),Vector2(138,15),Vector2(168,26),Vector2(187,49),Vector2(194,85),Vector2(190,122),Vector2(197,143),Vector2(191,169),Vector2(182,185),Vector2(178,215),Vector2(159,242),Vector2(127,258),Vector2(98,253),Vector2(73,237),Vector2(58,213),Vector2(48,182),Vector2(38,169),Vector2(34,140),Vector2(38,112),Vector2(35,81),Vector2(40,48)])

static func _mother(canvas: CanvasItem, base: Vector2, scale: float) -> void:
	var denim := Color("2e6390")
	var denim_shadow := Color("244f79")
	var jacket := Color("315e7c")
	var jacket_dark := Color("224962")
	var skin := Color("ddc5ad")
	# Jeans and light trainers match the supplied outfit.
	_poly(canvas, base, scale, [Vector2(-13,-36),Vector2(-1,-35),Vector2(-3,-7),Vector2(-14,-7)], denim)
	_poly(canvas, base, scale, [Vector2(1,-35),Vector2(13,-36),Vector2(15,-7),Vector2(4,-7)], denim_shadow)
	_line(canvas, base, scale, Vector2(-11,-28), Vector2(-10,-10), Color("4d81a8"), 1.0)
	_line(canvas, base, scale, Vector2(11,-27), Vector2(11,-9), Color("3b729f"), 0.8)
	_poly(canvas, base, scale, [Vector2(-14,-8),Vector2(-3,-8),Vector2(-3,-3),Vector2(-18,-2),Vector2(-20,-4)], Color("e1e3d8"))
	_poly(canvas, base, scale, [Vector2(4,-8),Vector2(14,-8),Vector2(20,-4),Vector2(19,-2),Vector2(3,-2)], Color("e9e9dc"))
	for side: float in [-1.0, 1.0]:
		_line(canvas, base, scale, Vector2(side*6,-6), Vector2(side*11,-5), Color("b7c2c2"), 0.8)
		_line(canvas, base, scale, Vector2(side*6,-4), Vector2(side*11,-3), Color("b7c2c2"), 0.8)
	_poly(canvas, base, scale, [Vector2(-6,-82),Vector2(6,-82),Vector2(6,-71),Vector2(-6,-71)], skin)
	_poly(canvas, base, scale, [Vector2(-14,-77),Vector2(-6,-79),Vector2(7,-78),Vector2(16,-73),Vector2(15,-39),Vector2(-14,-39)], Color("d76783"))
	_line(canvas, base, scale, Vector2(-3,-70), Vector2(-4,-44), Color("e8899b"), 1.6)
	# Blue open jacket, collar, zipper and seams.
	_poly(canvas, base, scale, [Vector2(-16,-75),Vector2(-8,-79),Vector2(-3,-73),Vector2(-5,-44),Vector2(-17,-41)], jacket)
	_poly(canvas, base, scale, [Vector2(8,-78),Vector2(17,-73),Vector2(18,-42),Vector2(5,-42),Vector2(4,-72)], jacket_dark)
	_poly(canvas, base, scale, [Vector2(-8,-79),Vector2(-3,-74),Vector2(-7,-67),Vector2(-12,-73)], Color("47738b"))
	_poly(canvas, base, scale, [Vector2(8,-78),Vector2(3,-73),Vector2(8,-66),Vector2(12,-72)], Color("3e6c85"))
	_line(canvas, base, scale, Vector2(-5,-67), Vector2(-6,-44), Color("9baeb0"), 0.9)
	_line(canvas, base, scale, Vector2(6,-65), Vector2(7,-45), Color("72929f"), 0.8)
	for side: float in [-1.0,1.0]:
		_poly(canvas, base, scale, [Vector2(side*15,-74),Vector2(side*21,-69),Vector2(side*23,-53),Vector2(side*16,-52)], jacket if side < 0 else jacket_dark)
		_poly(canvas, base, scale, [Vector2(side*16,-54),Vector2(side*23,-54),Vector2(side*24,-50),Vector2(side*17,-50)], Color("47738b"))
		_poly(canvas, base, scale, [Vector2(side*17,-50),Vector2(side*23,-50),Vector2(side*24,-33),Vector2(side*21,-29),Vector2(side*18,-31)], skin)
		_line(canvas, base, scale, Vector2(side*21,-40),Vector2(side*22,-32),Color("b49f8c"),0.7)
	# Pale patterned garment tied at the waist, with two hanging tails.
	_poly(canvas, base, scale, [Vector2(-17,-46),Vector2(17,-46),Vector2(20,-31),Vector2(10,-25),Vector2(-11,-27),Vector2(-20,-33)], Color("dedfd2"))
	for row: int in range(4):
		for column: int in range(5):
			var at := Vector2(-14 + column * 6 + posmod(row,2)*2,-43 + row * 4)
			_line(canvas, base, scale, at, at+Vector2(3,2),Color("8faaa3"),0.8)
			_line(canvas, base, scale, at+Vector2(1,1), at+Vector2(-1,3),Color("b2beb2"),0.7)
	_poly(canvas, base, scale, [Vector2(-3,-42),Vector2(-14,-32),Vector2(-17,-18),Vector2(-9,-20),Vector2(2,-37)], Color("e8e7d8"))
	_poly(canvas, base, scale, [Vector2(2,-42),Vector2(10,-35),Vector2(17,-21),Vector2(9,-23),Vector2(-2,-37)], Color("d2dbcf"))
	_line(canvas, base, scale, Vector2(-9,-29),Vector2(-12,-21),Color("a2b7ae"),1.1)
	_line(canvas, base, scale, Vector2(7,-31),Vector2(11,-25),Color("98ada5"),1.0)
	canvas.draw_circle(base + Vector2(0,-40)*scale,3.8*scale,Color("f1eee0"))
	_line(canvas, base, scale, Vector2(-2,-40),Vector2(2,-38),Color("a8b8b0"),0.9)
	# A manually traced face crop excludes the reference's companions and wall.
	_photo(canvas, base, scale, MADRE, Rect2(312,124,101,128), Rect2(-14,-110,28,36), [Vector2(340,128),Vector2(367,126),Vector2(390,136),Vector2(406,154),Vector2(411,180),Vector2(404,201),Vector2(397,223),Vector2(380,243),Vector2(355,250),Vector2(336,236),Vector2(323,217),Vector2(316,190),Vector2(318,160),Vector2(326,141)])
	# The striped, wide-brimmed hat is drawn separately from the face.
	var hat_base: Vector2 = base - Vector2(0, 6) * scale
	_poly(canvas, hat_base, scale, [Vector2(-14,-108),Vector2(-10,-119),Vector2(1,-122),Vector2(12,-117),Vector2(16,-107)], Color("8a91a1"))
	_line(canvas, hat_base, scale, Vector2(-9,-118),Vector2(10,-116),Color("c3c4cf"),2.1)
	_line(canvas, hat_base, scale, Vector2(-12,-114),Vector2(13,-112),Color("6c718a"),1.8)
	_line(canvas, hat_base, scale, Vector2(-13,-110),Vector2(14,-108),Color("b19aaf"),1.8)
	_poly(canvas, hat_base, scale, [Vector2(-27,-108),Vector2(-17,-111),Vector2(-4,-109),Vector2(13,-106),Vector2(24,-103),Vector2(25,-100),Vector2(15,-100),Vector2(1,-103),Vector2(-17,-105),Vector2(-26,-104)], Color("a9abb8"))
	_line(canvas, hat_base, scale, Vector2(-24,-106),Vector2(17,-102),Color("d4cfdb"),1.6)
	_line(canvas, hat_base, scale, Vector2(-22,-104),Vector2(20,-100),Color("777e97"),1.1)

static func _photo(canvas: CanvasItem, base: Vector2, scale: float, texture: Texture2D, source: Rect2, target: Rect2, outline: Array[Vector2]) -> void:
	var polygon := PackedVector2Array()
	var uvs := PackedVector2Array()
	var texture_size: Vector2 = texture.get_size()
	for point: Vector2 in outline:
		polygon.append(base + (target.position + (point-source.position)/source.size*target.size)*scale)
		uvs.append(point/texture_size)
	canvas.draw_polygon(polygon, PackedColorArray([Color.WHITE]), uvs, texture)

static func _poly(canvas: CanvasItem, base: Vector2, scale: float, outline: Array[Vector2], color: Color) -> void:
	var polygon := PackedVector2Array()
	for point: Vector2 in outline:
		polygon.append(base+point*scale)
	canvas.draw_colored_polygon(polygon,color)

static func _line(canvas: CanvasItem, base: Vector2, scale: float, from: Vector2, to: Vector2, color: Color, width: float) -> void:
	canvas.draw_line(base+from*scale,base+to*scale,color,width*scale,true)
