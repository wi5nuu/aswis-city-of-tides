extends Control

# Original screen-printed waterfront artwork for the title sequence.
const SKY_TOP := Color("#23283c")
const SKY_LOW := Color("#c58377")
const INK := Color("#152632")
var elapsed := 0.0
var reduced := false

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0 or h <= 0:
		return
	var horizon := h * 0.62
	for row in range(64):
		var top := h * row / 64.0
		draw_rect(Rect2(0,top,w,h/64.0+1),SKY_TOP.lerp(SKY_LOW,minf(1,float(row)/45)))
	var sun := Vector2(w*0.77,h*0.36)
	var radius := h*0.145
	draw_circle(sun,radius,Color("#ffd19a"),true,-1,true)
	for i in range(7):
		var y := sun.y + radius * (0.24 + i*0.11)
		var half := sqrt(maxf(0, radius*radius - pow(y-sun.y,2)))
		draw_line(Vector2(sun.x-half,y),Vector2(sun.x+half,y),Color("#c98d85"),1.5+i*0.4)
	# Layered terraced facades and narrow hotel towers.
	for layer in range(2):
		var x := -w * 0.12
		var i := 0
		while x < w:
			var bw := (0.016 + fmod(absf(sin(i*6.73+layer*3.0)),1.0)*0.04)*w
			var bh := (0.02+pow(absf(sin(i*4.32+layer)*cos(i*0.74)),1.6)*0.23)*h
			var base := horizon+layer*h*0.06
			var tone := Color("#645766") if layer==0 else Color("#394150")
			draw_rect(Rect2(x,base-bh,bw,bh),tone)
			draw_rect(Rect2(x+bw*.15,base-bh-h*.012,bw*.72,h*.014),tone)
			if layer==1:
				for j in range(1,int(bh/10)):
					if (j+i)%5 != 0:
						draw_line(Vector2(x+bw*.17,base-j*10),Vector2(x+bw*.73,base-j*10),Color("#997f76"),1)
			x+=bw+w*.006
			i+=1
	var water := horizon+h*.06
	draw_rect(Rect2(0,water,w,h-water),Color("#374753"))
	for i in range(135):
		var f := fmod(i*.618034,1.0)
		var x := fmod(i*.38273 + elapsed * .002 * (1+f),1.0)*w
		var y := water+f*(h-water)
		var c := Color("#ad8676") if absf(x/w-.77)<.11+f*.14 else Color("#687780")
		draw_line(Vector2(x,y),Vector2(x+(3+16*f)*w/1280.0,y),c,1+f)
	# Promenade railing in silhouette.
	for i in range(12):
		var x := w*i/10.0
		draw_line(Vector2(x,h*.89),Vector2(x,h),INK,5)
	draw_line(Vector2(0,h*.89),Vector2(w,h*.89),INK,5)
	draw_line(Vector2(0,h*.925),Vector2(w,h*.925),INK,2)
	for i in range(2):
		var foot := Vector2(w*(.92+i*.13), h*(1.05+i*.025))
		var crown := foot+Vector2(-w*(.026+i*.01),-h*(.69-i*.2))
		draw_colored_polygon(PackedVector2Array([foot-Vector2(11,0),crown-Vector2(3,0),crown+Vector2(3,0),foot+Vector2(10,0)]),INK)
		for frond in range(11):
			var a := TAU * frond / 11.0 + sin(elapsed*.65+frond)*.025
			var end := crown+Vector2(cos(a)*w*.105,sin(a)*h*.068+h*.035)
			var bend := crown.lerp(end,.49) + Vector2(0,-h*.057)
			for k in range(12):
				var t := k/12.0
				var p := crown.bezier_interpolate(bend,bend,end,t)
				var q := crown.bezier_interpolate(bend,bend,end,(k+1)/12.0)
				draw_line(p,q,INK,3,true)
				draw_colored_polygon(PackedVector2Array([p,q,p+Vector2((end.x-crown.x)*.10,(.022+.018*sin(t*PI))*h)]),INK)
