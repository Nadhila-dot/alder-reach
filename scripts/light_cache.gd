extends RefCounted
# Separate from the reusable tree cache. These probes depend on the graded
# sandbox and must never be reused by the valley or by ungraded worlds.
const Land=preload("res://scripts/land.gd")
const WIDTH:=2*Land.HALF+1
const PATH:="res://baked/rail_light.res"
const VERSION:=1

static func stamp(land:Land,sites:Array)->String:
	var data:=HashingContext.new()
	data.start(HashingContext.HASH_SHA256)
	data.update(var_to_bytes([VERSION,Land.STEP,Land.N,land.railway.COAST,sites]))
	data.update(land.heights.to_byte_array())
	data.update(land.shelter)
	return data.finish().hex_encode()

static func bake(land:Land,sites:Array)->Error:
	if not land.railway or not ClassDB.class_exists(&"AlderLightBake"):return ERR_UNAVAILABLE
	var native=ClassDB.instantiate(&"AlderLightBake")
	var grid:PackedFloat32Array=native.transport(land.heights,land.shelter,Land.N,WIDTH,Land.STEP)
	if grid.size()!=WIDTH*WIDTH*4:return ERR_INVALID_DATA
	var image:=Image.create_from_data(WIDTH,WIDTH,false,Image.FORMAT_RGBAF,grid.to_byte_array())
	image.convert(Image.FORMAT_RGBAH)
	image.set_meta("world",stamp(land,sites))
	return ResourceSaver.save(image,PATH,ResourceSaver.FLAG_COMPRESS)

static func read(land:Land,sites:Array)->Image:
	if not land.railway or not ResourceLoader.exists(PATH):return null
	var image:=ResourceLoader.load(PATH,"Image",ResourceLoader.CACHE_MODE_IGNORE) as Image
	if not image or image.get_size()!=Vector2i(WIDTH,WIDTH) or image.get_format()!=Image.FORMAT_RGBAH:return null
	if image.get_meta("world","")!=stamp(land,sites):return null
	return image
