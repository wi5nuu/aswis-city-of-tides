extends Control

const BACK := Color("#152a2e")
const BLOCK := Color("#253b3b")
const PARK := Color("#35514a")
const SEA := Color("#1e4750")
const ROAD := Color("#80928a")
const GOLD := Color("#f2ae62")
const PAPER := Color("#f1ecdb")
const SITES := {
	"Apartment": Vector2(8,34),
	"Sparring": Vector2(-30,-42),
	"Airfield": Vector2(236, 102),
	"Dispatch": Vector2(8, 8),
	"Market": Vector2(60, 8),
	"Fuel": Vector2(-60, 8),
	"Radio": Vector2(8, 20),
	"Pier": Vector2(8, -60),
	"Clinic": Vector2(8, 60)
}

var expanded := false
var data := {}

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var scale_factor := minf(size.x, size.y) / (640.0 if expanded else 120.0)
	var pos: Vector3 = data.get("pos", Vector3.ZERO)
	var origin := size * 0.5
	if expanded:
		origin -= Vector2(62,0)*scale_factor
	else:
		origin -= Vector2(pos.x, pos.z) * scale_factor
	var sea_y := origin.y - 151.0 * scale_factor
	draw_rect(Rect2(0, 0, size.x, maxf(sea_y, 0)), SEA)
	for x in range(-2, 2):
		for z in range(-2, 2):
			var block_origin := origin + Vector2(x * 60 + 5, z * 60 + 5) * scale_factor
			var rect := Rect2(block_origin, Vector2(50,50) * scale_factor)
			draw_rect(rect, PARK if x == -1 and z == -1 else BLOCK)
			for i in range(3):
				var a := block_origin + Vector2(2, 3 + 15*i) * scale_factor
				draw_rect(Rect2(a, Vector2(44, 12) * scale_factor), BACK.lightened(0.075))
	for i in range(-2,3):
		var c := origin + Vector2(i,i) * 60.0 * scale_factor
		draw_line(Vector2(c.x,sea_y), Vector2(c.x,size.y), ROAD, maxf(2, 3.4 * scale_factor))
		if i >= -2:
			draw_line(Vector2(0,c.y),Vector2(size.x,c.y),ROAD,maxf(2,3.4*scale_factor))
	draw_rect(Rect2(origin + Vector2(224,-151)*scale_factor,Vector2(24,302)*scale_factor),ROAD)
	var font := ThemeDB.fallback_font
	for site_name in SITES:
		var point: Vector2 = origin + SITES[site_name] * scale_factor
		draw_circle(point, 4.5 if expanded else 2.5, PAPER)
		if expanded:
			draw_string(font, point + Vector2(8,-7),site_name,HORIZONTAL_ALIGNMENT_LEFT,-1,16,PAPER)
	var target: Vector3 = data.get("target", Vector3.ZERO)
	if target.is_finite() and target.length_squared() < 100000000.0:
		var dest := origin + Vector2(target.x,target.z)*scale_factor
		if not expanded:
			dest = dest.clamp(Vector2(7,7), size-Vector2(7,7))
		draw_arc(dest, 8 if expanded else 5, 0, TAU, 24, GOLD, 2, true)
	var player := origin + Vector2(pos.x,pos.z)*scale_factor
	var heading := -float(data.get("heading",0.0))
	var pts := PackedVector2Array()
	for point: Vector2 in [Vector2(0,-9),Vector2(6,7),Vector2(0,4),Vector2(-6,7)]:
		pts.append(player+point.rotated(heading))
	draw_colored_polygon(pts,Color("#a6ffd3"))
	draw_string(font,Vector2(9,17),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,13,PAPER)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#75928b"),false,1)
