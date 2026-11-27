extends Node3D
## Tidemark district. Batched streets and architecture, plus licensed commercial landmarks.
const ACTOR = preload("res://world_art/AmbientActor.gd")
const ROOT_ART := "res://world_art/"
const AVENUES := [-120,-60,0,60,120]
const KENNEY := ["building-a","building-c","building-e","building-skyscraper-a","building-skyscraper-c"]
var hour: float = 16.75
var weather_name: String = "Clear"
var pedestrians: Array[Node3D] = []
var traffic: Array[Node3D] = []
var quality := 2
var material_lib := {}
var batch := {}
var geom := {}
var rng := RandomNumberGenerator.new()
var statics := StaticBody3D.new()
var env := Environment.new()
var sky_mat := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var signal_clock := 0.0
var weather_timer := 0.0
var env_timer := 0.0
var weather_index := 0
var weather_blend := 0.0
var signal_mats := []
var rain := GPUParticles3D.new()
var landmarks := []
var step_count := 0

func _ready() -> void:
	rng.seed=19770121
	add_child(statics)
	make_materials()
	make_sky()
	make_streets()
	make_airfield()
	make_district()
	make_coast()
	make_people()
	for key in batch:
		var data: Dictionary=batch[key]
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=data.mesh
		multi.instance_count=data.instances.size()
		for i in range(multi.instance_count):
			multi.set_instance_transform(i,data.instances[i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=multi
		node.material_override=data.mat
		add_child(node)
	batch.clear()
	set_quality(quality)
	update_sky()

func pigment(key:String, color:String, metallic:float=0, rough:float=.75) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.metallic=metallic
	m.roughness=rough
	material_lib[key]=m
	return m

func photo(key:String, color:String, scale_uv:float) -> void:
	var m:=pigment(key,color)
	m.albedo_texture=load(ROOT_ART+key+"_color.jpg")
	m.normal_enabled=true
	m.normal_texture=load(ROOT_ART+key+"_normal.jpg")
	m.normal_scale=.7
	m.uv1_triplanar=true
	m.uv1_world_triplanar=true
	m.uv1_scale=Vector3.ONE*scale_uv
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

func make_materials() -> void:
	geom["box"]=BoxMesh.new()
	var cylinder:=CylinderMesh.new()
	cylinder.top_radius=.5
	cylinder.bottom_radius=.5
	cylinder.height=1
	cylinder.radial_segments=12
	geom["round"]=cylinder
	photo("asphalt","878580",.23)
	photo("plaster","ece0c9",.21)
	photo("pavement","ded4bc",.27)
	photo("sand","edcfaa",.13)
	for pair in [["stone","b9b0a0"],["ivory","e3d8bf"],["cream","dfc69d"],["rose","b57c6b"],["teal","426d6d"],["aqua","73a9a0"],["rust","a44d37"],["wood","8e6747"],["bark","816849"],["trunk","786046"],["frond","3b653a"],["leaf","588044"],["yellow","d8ab53"],["dull","424e50"],["slate","34414a"],["roadwhite","ded7be"],["grass","7a8758"],["lime","91955f"],["navy","263c45"],["waterline","b2cfc2"]]:
		pigment(pair[0],pair[1])
	pigment("metal","819095",.65,.39)
	pigment("glass","496774",.55,.24)
	pigment("glass2","617a83",.48,.28)
	pigment("warmglass","c7a57d",.35,.3)
	var glow:=pigment("light","ffe6b4")
	glow.emission_enabled=true
	glow.emission=Color("ffd598")
	glow.emission_energy_multiplier=1.4
	for i in range(4):
		var fac:=pigment("fac"+str(i),"ffffff",.09,.52)
		fac.albedo_texture=load(ROOT_ART+"facade"+str(i)+".jpg")
		fac.uv1_triplanar=true
		fac.uv1_world_triplanar=true
		fac.uv1_scale=Vector3(1.0/13.0,1.0/12.0,1.0/13.0)
		fac.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for i in range(4):
		var m:=pigment("signal"+str(i),"172122")
		m.emission_enabled=true
		signal_mats.append(m)
	geom["palm"]=palm_fronds()

func put(key:String, pos:Vector3, size:Vector3, mat:String, rotation_rad:Vector3=Vector3.ZERO) -> void:
	var tag := key+"/"+mat
	if not batch.has(tag):
		batch[tag]={"instances":[],"mesh":geom[key],"mat":material_lib[mat]}
	var tr:=Transform3D(Basis.from_euler(rotation_rad)*Basis.from_scale(size),pos)
	batch[tag].instances.append(tr)

func box(pos:Vector3,size:Vector3,mat:String) -> void:
	put("box",pos,size,mat)

func collider(pos:Vector3,size:Vector3) -> void:
	var node:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	node.shape=shape
	node.position=pos
	statics.add_child(node)

func make_sky() -> void:
	var we:=WorldEnvironment.new()
	var sky:=Sky.new()
	sky_mat.shader=load(ROOT_ART+"HarborSky.gdshader")
	sky_mat.set_shader_parameter("panorama",load(ROOT_ART+"harbor_sky.hdr"))
	sky.sky_material=sky_mat
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy=.87
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.fog_enabled=true
	env.fog_density=.0014
	we.environment=env
	add_child(we)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=105
	add_child(sun)
	var particle:=ParticleProcessMaterial.new()
	particle.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particle.emission_box_extents=Vector3(12,7,12)
	particle.direction=Vector3(-.14,-1,0)
	particle.spread=4
	particle.initial_velocity_min=12
	particle.initial_velocity_max=18
	particle.gravity=Vector3(0,-5,0)
	rain.process_material=particle
	var streak:=BoxMesh.new()
	streak.size=Vector3(.011,.29,.009)
	var wet:=pigment("rain","adc3c8")
	wet.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.albedo_color.a=.53
	streak.material=wet
	rain.draw_pass_1=streak
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.amount=700
	rain.lifetime=1.0
	rain.visibility_aabb=AABB(Vector3(-16,-17,-16),Vector3(32,34,32))
	rain.emitting=false
	add_child(rain)

func make_streets() -> void:
	box(Vector3(0,-.26,0),Vector3(298,.5,289),"asphalt")
	collider(Vector3(0,-.26,0),Vector3(300,.5,289))
	for u in AVENUES:
		for v in AVENUES:
			for offset in [-4,-3,-2,-1,0,1,2,3,4]:
				for sign_side in [-1,1]:
					box(Vector3(u+offset*1.23,.016,v+7.0*sign_side),Vector3(.57,.018,1.95),"roadwhite")
					box(Vector3(u+7.0*sign_side,.019,v+offset*1.23),Vector3(1.95,.018,.57),"roadwhite")
			if abs(u)<=60 and abs(v)<=60:
				traffic_signal(Vector3(u+7.4,0,v-7.4),false)
				traffic_signal(Vector3(u-7.4,0,v+7.4),true)
		for n in range(-138,139,4):
			if absf(n-roundf(n/60.0)*60.0)<9:
				continue
			for stripe in [-.14,.14]:
				box(Vector3(u+stripe,.021,n),Vector3(.10,.014,3.96),"yellow")
				box(Vector3(n,.022,u+stripe),Vector3(3.96,.014,.10),"yellow")
	for ix in range(-2,2):
		for iz in range(-2,2):
			var x:=ix*60.0+30
			var z:=iz*60.0+30
			box(Vector3(x,.025,z),Vector3(47,.07,47),"pavement")
			for side in [-1,1]:
				box(Vector3(x,.06,z+side*23.5),Vector3(47,.13,.19),"stone")
				box(Vector3(x+side*23.5,.06,z),Vector3(.19,.13,47),"stone")
				palm(Vector3(x-14,0,z+side*21.7),5.0+rng.randf()*1.8)
				streetlight(Vector3(x+11,0,z+side*22.4),side)
				bench(Vector3(x+4,0,z+side*20.5))
	for x in [-148]:
		collider(Vector3(x,1.0,5),Vector3(.55,3,283))
		box(Vector3(x,.39,5),Vector3(.55,.8,283),"stone")
	collider(Vector3(148,1,-9),Vector3(.55,3,252))
	box(Vector3(148,.39,-9),Vector3(.55,.8,252),"stone")
	collider(Vector3(0,1,144),Vector3(296,3,.5))
	box(Vector3(0,.4,144),Vector3(296,.8,.5),"stone")

func make_airfield() -> void:
	box(Vector3(235,-.28,0),Vector3(174,.5,326),"grass")
	collider(Vector3(235,-.25,0),Vector3(174,.5,326))
	box(Vector3(192,.011,120),Vector3(94,.04,15),"asphalt")
	box(Vector3(236,.01,0),Vector3(24,.04,302),"asphalt")
	box(Vector3(205,.01,97),Vector3(40,.04,32),"pavement")
	for z in range(-143,144,11):
		box(Vector3(236,.046,z),Vector3(.30,.015,5.8),"roadwhite")
		for x in [224,248]:
			box(Vector3(x,.06,z),Vector3(.21,.12,.45),"light")
	for z in [-143,143]:
		for x in range(227,246,2):
			box(Vector3(x,.046,z),Vector3(.52,.015,4),"roadwhite")
	building(Vector3(196,0,86),Vector2(21,14),5,0,"TIDEGLASS AIRFIELD",1)
	wayfinding(Vector3(216,0,112),"AIRFIELD")
	box(Vector3(266,4.1,70),Vector3(2,8.2,2),"metal")
	box(Vector3(266,8.8,70),Vector3(5,2,5),"glass")
	box(Vector3(266,9.9,70),Vector3(5.4,.3,5.4),"slate")

func traffic_signal(p:Vector3,axis_x:bool) -> void:
	put("round",p+Vector3(0,2,0),Vector3(.12,4,.12),"metal")
	box(p+Vector3(0,3.8,0),Vector3(.45,.94,.38),"slate")
	for i in range(2):
		var id:=i+(0 if axis_x else 2)
		box(p+Vector3(0,4.0-i*.42,0),Vector3(.34,.26,.397),"signal"+str(id))

func streetlight(p:Vector3,side:int) -> void:
	put("round",p+Vector3(0,2.85,0),Vector3(.135,5.7,.135),"metal")
	box(p+Vector3(0,5.67,side*.73),Vector3(.12,.12,1.5),"metal")
	box(p+Vector3(0,5.64,side*1.51),Vector3(.43,.12,.71),"slate")
	box(p+Vector3(0,5.56,side*1.51),Vector3(.36,.045,.6),"light")

func bench(p:Vector3) -> void:
	for i in [-1,1]:
		box(p+Vector3(i*.75,.22,0),Vector3(.16,.45,.5),"slate")
	for i in [-1,0,1]:
		box(p+Vector3(0,.48,i*.16),Vector3(1.94,.07,.135),"wood")
	box(p+Vector3(0,.74,.25),Vector3(1.94,.24,.09),"wood")

func make_district() -> void:
	var names=["PORT AUTHORITY","MARÉ CAFÉ","TIDE & TIN","SALT HOUSE","VISTA HOTEL","PALMA ARCADE","NORTH POINT","CORDON RECORDS","HARBOUR BANK","PASEO CLUB","CIVIC HALL","ORCHID SQUARE"]
	var n:=0
	for ix in range(-2,2):
		for iz in range(-2,2):
			var x:=ix*60.0+30
			var z:=iz*60.0+30
			if ix==-1 and iz==-1:
				park(Vector3(x,0,z))
				continue
			var h:=rng.randi_range(3,8)*3.0
			if ix==0 and iz==0:
				building(Vector3(x,0,z),Vector2(34,29),15,0,"PORT AUTHORITY",-1)
			elif ix==1 and iz==0:
				building(Vector3(x,0,z),Vector2(34,28),9,1,"ESTUARY MARKET",-1)
			elif ix==-2 and iz==0:
				fuel_stop(Vector3(x+10,0,z-9))
				building(Vector3(x-8,0,z+9),Vector2(23,12),6,1,"PUMP 09",-1)
			elif ix==0 and iz==1:
				building(Vector3(x,0,z),Vector2(34,30),18,1,"TIDEMARK CLINIC",-1)
			elif (ix+iz)%3==0:
				kenney_building(Vector3(x,0,z),n%5,18.0)
			else:
				building(Vector3(x-8,0,z),Vector2(20,33),h,n%4,names[n%names.size()],1 if iz<0 else -1)
				building(Vector3(x+13,0,z),Vector2(15,29),maxf(6,h-6), (n+1)%4,names[(n+3)%names.size()],1 if iz<0 else -1)
			n+=1
	# Outer skyline counterbalances the open northern sea.
	for i in range(18):
		var side:int=1 if i%2==0 else -1
		var border := 335 if side>0 else 168
		var p:=Vector3(side*(border+rng.randf_range(0,28)),0,-110+(i/2)*29)
		kenney_building(p,3+i%2,rng.randf_range(14,23))
	for i in range(9):
		kenney_building(Vector3(-146+i*36,0,168+rng.randf_range(0,16)),i%5,rng.randf_range(15,22))
	for pair in [[Vector3(10,0,10),"DISPATCH"],[Vector3(63,0,10),"MARKET"],[Vector3(-62,0,10),"FUEL"],[Vector3(10,0,-63),"PIER 04"],[Vector3(10,0,63),"CLINIC"]]:
		wayfinding(pair[0],pair[1])

func kenney_building(p:Vector3,index:int,scale_m:float) -> void:
	var scene:PackedScene=load(ROOT_ART+"kenney/"+KENNEY[index]+".glb")
	var node:=scene.instantiate() as Node3D
	add_child(node)
	node.position=p
	node.scale=Vector3.ONE*scale_m
	if absf(p.x)<140 and absf(p.z)<140:
		var dims: Vector3=[Vector3(.89,1.28,.94),Vector3(.89,.89,1.08),Vector3(1.64,.89,1.0),Vector3(1.36,2.88,1.36),Vector3(1.28,4.08,1.39)][index]*scale_m
		collider(p+Vector3.UP*dims.y*.5,dims)

func building(p:Vector3,foot:Vector2,h:float,style:int,title:String,front:int) -> void:
	var w:=foot.x
	var d:=foot.y
	box(p+Vector3(0,1.75,0),Vector3(w,3.5,d),"plaster")
	box(p+Vector3(0,(h+3.5)*.5,0),Vector3(w,h-3.5,d),"fac"+str(style))
	collider(p+Vector3(0,h/2,0),Vector3(w,h,d))
	box(p+Vector3(0,h+.14,0),Vector3(w+.48,.30,d+.48),"ivory")
	box(p+Vector3(0,h+.33,0),Vector3(w-.45,.13,d-.45),"dull")
	for level in range(1,int(h/6)+1):
		var y:=float(level)*6
		if y<h-.4:
			box(p+Vector3(0,y,0),Vector3(w+.41,.19,d+.41),"stone")
	var inset:float=min(w/4,4)
	for side in [-1,1]:
		for j in range(int(w/3.0)):
			var cx:float=-w/2+1.55+j*3.0
			box(p+Vector3(cx,1.48,side*(d*.5+.055)),Vector3(2.74,2.52,.10),"glass2" if j%4==0 else "glass")
			box(p+Vector3(cx,2.51,side*(d*.5+.12)),Vector3(2.74,.07,.06),"metal")
			box(p+Vector3(cx,1.48,side*(d*.5+.12)),Vector3(.053,2.5,.07),"metal")
		for j in range(int(d/3.0)):
			box(p+Vector3(side*(w/2+.055),1.45,-d/2+1.5+j*3),Vector3(.1,2.5,2.63),"glass")
	var accent:String=["teal","navy","rust","teal"][style]
	box(p+Vector3(0,3.32,front*(d/2+.17)),Vector3(w+.3,1.04,.38),accent)
	label3(p+Vector3(0,3.34,front*(d/2+.382)),title,.53,PI if front<0 else 0)
	for j in range(int(w/6.0)):
		var cx:float=-w/2+3+j*6
		put("box",p+Vector3(cx,2.72,front*(d/2+.75)),Vector3(5.62,.15,1.48),accent,Vector3(-front*.10,0,0))
		box(p+Vector3(cx,2.54,front*(d/2+1.46)),Vector3(5.62,.22,.09),accent)
	for j in range(2):
		var hvac:=p+Vector3(-inset+j*(inset+1),h+1,1.6*j)
		box(hvac,Vector3(3.2,1.35,2),"stone")
		for k in range(5):
			box(hvac+Vector3(0,-.43+k*.18,1.02),Vector3(2.81,.056,.055),"slate")
	if style%2==0:
		for j in range(3):
			box(p+Vector3(-w*.5+.64+j*.43,h*.52,front*(d*.5+.12)),Vector3(.18,h*.95,.25),"ivory")

func label3(p:Vector3,title:String,height:float,yaw:float) -> void:
	var l:=Label3D.new()
	l.text=title
	l.font_size=64
	l.pixel_size=height/48.0
	l.modulate=Color("fff1d4")
	l.outline_size=0
	l.position=p
	l.rotation.y=yaw
	l.visibility_range_end=94
	l.visibility_range_end_margin=12
	add_child(l)

func wayfinding(p:Vector3,title:String) -> void:
	box(p+Vector3(0,1.0,0),Vector3(.1,2,.10),"metal")
	box(p+Vector3(0,1.9,0),Vector3(2.05,.54,.11),"teal")
	label3(p+Vector3(0,1.90,.067),title,.20,0)
	label3(p+Vector3(0,1.90,-.067),title,.20,PI)

func fuel_stop(p:Vector3) -> void:
	box(p+Vector3(0,4.1,0),Vector3(16,.54,10),"ivory")
	box(p+Vector3(0,4.27,0),Vector3(16.12,.19,10.14),"rust")
	for x in [-5,5]:
		put("round",p+Vector3(x,2.05,0),Vector3(.32,4.1,.32),"slate")
		box(p+Vector3(x,.54,-1),Vector3(1.25,1.1,.73),"rust")
		box(p+Vector3(x,1.40,-1),Vector3(1.35,.88,.69),"ivory")
		box(p+Vector3(x,1.5,-1.36),Vector3(.81,.32,.035),"slate")

func park(p:Vector3) -> void:
	for sx in [-1,1]:
		for sz in [-1,1]:
			box(p+Vector3(sx*10.5,.09,sz*10.5),Vector3(17.5,.09,17.5),"grass")
			for k in range(3):
				palm(p+Vector3(sx*(6+k*4),0,sz*(7+rng.randf()*8)),5+rng.randf()*2)
	var scene:PackedScene=load(ROOT_ART+"kenney/detail-parasol-a.glb")
	for k in range(4):
		var n:=scene.instantiate() as Node3D
		n.position=p+Vector3(k*4-6,0,0)
		n.scale=Vector3.ONE*5.9
		add_child(n)
		put("round",n.position+Vector3(0,.74,0),Vector3(1.15,.065,1.15),"wood")
		bench(n.position+Vector3(0,0,1.25))
func palm_fronds() -> ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(12):
		var angle:=i*2.39996
		var dir:=Vector3(cos(angle),0,sin(angle))
		var side:=Vector3(-dir.z,0,dir.x)
		var length:=2.3+.5*sin(i*1.711)
		for j in range(13):
			var a:=float(j)/13.0
			var b:=float(j+1)/13.0
			var ca:=dir*(length*a)+Vector3.UP*(sin(a*PI)*.85-a*.44)
			var cb:=dir*(length*b)+Vector3.UP*(sin(b*PI)*.85-b*.44)
			for s in [-1,1]:
				var ext:float=(.12+sin(a*PI)*.50)*(1.0-.27*a)
				var tip:Vector3=ca+side*ext*s+dir*.30-Vector3.UP*(.23+.11*a)
				for point in [ca,tip,cb,cb,tip,ca]:
					tool.add_vertex(point)
				var spine:Vector3=ca+side*.034*s
				for point in [ca,spine,cb,cb,spine,ca]:
					tool.add_vertex(point)
	tool.generate_normals()
	return tool.commit()

func palm(p:Vector3,height:float) -> void:
	var sway:=rng.randf_range(-.10,.10)
	put("round",p+Vector3(sway*height*.5,height*.5,0),Vector3(.30,height,.33),"bark",Vector3(0,0,-sway))
	for j in range(4):
		var f:=float(j+1)/5.0
		put("round",p+Vector3(sway*height*f,height*f,0),Vector3(.316,.075,.343),"trunk",Vector3(0,0,-sway))
	put("palm",p+Vector3(sway*height,height-.1,0),Vector3.ONE*rng.randf_range(1.08,1.44),"frond",Vector3(0,rng.randf()*TAU,0))
	put("palm",p+Vector3(sway*height,height+.03,0),Vector3(.9,1.25,.9),"leaf",Vector3(0,rng.randf()*TAU,0))

func make_coast() -> void:
	box(Vector3(0,-.09,-139),Vector3(296,.22,10),"pavement")
	box(Vector3(0,-.30,-149),Vector3(296,.42,10),"sand")
	collider(Vector3(0,-.3,-149),Vector3(296,.42,10))
	for i in range(-12,13):
		palm(Vector3(i*11.7,0,-137),6+rng.randf()*1.5)
		bench(Vector3(i*11.7+3.6,0,-140))
	var ocean:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1800,650)
	plane.subdivide_width=105
	plane.subdivide_depth=58
	ocean.mesh=plane
	ocean.position=Vector3(0,-.58,-474)
	var ocean_mat:=ShaderMaterial.new()
	ocean_mat.shader=load(ROOT_ART+"Ocean.gdshader")
	ocean.material_override=ocean_mat
	add_child(ocean)
	for x in [-62,7,67]:
		box(Vector3(x,-.02,-164),Vector3(4.5,.45,41),"wood")
		collider(Vector3(x,-.02,-164),Vector3(4.5,.45,41))
		for j in range(14):
			box(Vector3(x,.22,-145-j*3),Vector3(4.48,.013,.055),"trunk")
		for j in range(6):
			for s in [-1,1]:
				put("round",Vector3(x+s*2.1,-.42,-148-j*7),Vector3(.31,2.3,.31),"trunk")
		for j in [0,1]:
			var p:=Vector3(x+4.3,-.07,-157-j*16)
			box(p,Vector3(2.45,.72,6.2),"ivory")
			box(p+Vector3(0,.45,.08),Vector3(2.22,.2,4.95),"wood")
			box(p+Vector3(0,.79,.3),Vector3(1.8,.70,2.42),"teal")
			box(p+Vector3(0,1.17,.3),Vector3(2.02,.10,2.61),"ivory")
			put("round",p+Vector3(0,3.21,.58),Vector3(.055,4.65,.055),"metal")
	collider(Vector3(0,.9,-185),Vector3(296,3,.5))
	# Sloped seabed contains the playable shallows.
	collider(Vector3(0,-1.15,-169),Vector3(302,.5,36))
	for j in range(4):
		var p:=Vector3(83+j*12,0,-128)
		box(p+Vector3(0,1.25,0),Vector3(9.4,2.5,3.1),"teal" if j%2==0 else "rust")
		for k in range(25):
			box(p+Vector3(k*.36-4.32,1.27,1.57),Vector3(.1,2.25,.10),"slate" if j%2==0 else "rose")
	for x in [-72,-34]:
		box(Vector3(x,8,-132),Vector3(1.55,16,1.6),"yellow")
		box(Vector3(x,16.2,-134),Vector3(2.75,2.3,3.0),"slate")
		box(Vector3(x,18.0,-141),Vector3(.73,.73,22),"yellow")
		put("box",Vector3(x,15.3,-141),Vector3(.34,.34,14.5),"yellow",Vector3(-.34,0,0))
		put("round",Vector3(x,12.0,-150),Vector3(.055,11.5,.055),"slate")

func make_people() -> void:
	for i in range(12):
		var unit:=ACTOR.new()
		unit.sedan(i)
		var gx:float=-120+(i%4)*60
		var gz:float=-120+((i/4+i%3)%4)*60
		var lane:=3.15
		unit.route=PackedVector3Array([Vector3(gx-lane,.02,gz+lane),Vector3(gx+60-lane,.02,gz+lane),Vector3(gx+60-lane,.02,gz+60-lane),Vector3(gx+lane,.02,gz+60-lane),Vector3(gx+lane,.02,gz+lane)])
		unit.waypoint=(i%3)+1
		unit.position=unit.route[unit.waypoint-1].lerp(unit.route[unit.waypoint],.29+(i%4)*.11)
		add_child(unit)
		traffic.append(unit)
	for i in range(80):
		var unit:=ACTOR.new()
		unit.pedestrian(i)
		var ix:int=i%4
		var iz:int=(i/4+i%2)%4
		var cx:float=-90.0+ix*60
		var cz:float=-90.0+iz*60
		var r:=19.45 + (i%3)*.63
		unit.route=PackedVector3Array([Vector3(cx-r,.10,cz-r),Vector3(cx+r,.10,cz-r),Vector3(cx+r,.10,cz+r),Vector3(cx-r,.10,cz+r)])
		if i>=25:
			var festival_center := Vector3(30 if i%3 else -30,.10,30 if i%2 else -30)
			var sidewalk := 20.2+(i%4)*.7
			unit.route=PackedVector3Array([festival_center+Vector3(-sidewalk,0,-sidewalk),festival_center+Vector3(sidewalk,0,-sidewalk),festival_center+Vector3(sidewalk,0,sidewalk),festival_center+Vector3(-sidewalk,0,sidewalk)])
		if i%2:
			unit.route.reverse()
		unit.waypoint=(i+1)%4
		unit.position=unit.route[i%4].lerp(unit.route[unit.waypoint],.08+fposmod(i*.618, .84))
		add_child(unit)
		pedestrians.append(unit)

func set_quality(index:int) -> void:
	quality=clampi(index,0,4)
	if not is_node_ready() and not sun.is_inside_tree():
		return
	sun.shadow_enabled=quality>0
	sun.directional_shadow_max_distance=[50,64,95,130,155][quality]
	for i in range(traffic.size()):
		traffic[i].visible=i<[5,8,10,12,12][quality]
		traffic[i].hitbox.collision_layer = 1 if traffic[i].visible else 0
		traffic[i].process_mode=Node.PROCESS_MODE_INHERIT if traffic[i].visible else Node.PROCESS_MODE_DISABLED
	for i in range(pedestrians.size()):
		pedestrians[i].visible=i<[18,33,56,80,80][quality]
		pedestrians[i].hitbox.collision_layer = 8 if pedestrians[i].visible else 0

func update_sky() -> void:
	var elevation:=sin((hour-6.0)*TAU/24.0)
	var daylight:=clampf((elevation+.16)*2.2,.025,1.0)
	sun.rotation_degrees=Vector3(-maxf(6.5,elevation*68.0),90+(hour-12)*13.0,0)
	sun.light_color=Color("ffca97").lerp(Color("ffefd2"),clampf(elevation,0,1))
	sun.light_energy=lerpf(.12,1.6,daylight)*(1.0-weather_blend*.58)
	env.ambient_light_energy=lerpf(.55,.92,daylight)
	env.fog_light_color=Color("40556b").lerp(Color("c8c4b8"),daylight)
	env.fog_density=lerpf(.0012,.0100,weather_blend)
	var sm:=env.sky.sky_material as ShaderMaterial
	sm.set_shader_parameter("daylight",daylight*.89)
	sm.set_shader_parameter("cloud",weather_blend)
	material_lib.asphalt.roughness=lerpf(.9,.27,weather_blend)
	material_lib.asphalt.metallic=weather_blend*.22
	var first_green:=fmod(signal_clock,20.0)>=10.0
	for i in range(4):
		var green:=i%2==1
		var lit:=green==(first_green if i<2 else not first_green)
		var color:=Color("73ddb9") if green else Color("e65843")
		signal_mats[i].albedo_color=color if lit else Color("283334")
		signal_mats[i].emission=color if lit else Color.BLACK

func _physics_process(delta:float) -> void:
	var cam:=get_viewport().get_camera_3d()
	var observer:=cam.global_position if cam else Vector3.ZERO
	rain.position=observer+Vector3.UP*4
	signal_clock+=delta
	hour=fmod(hour+delta/80.0,24.0)
	weather_timer+=delta
	if weather_timer>95.0:
		weather_timer=0.0
		weather_index=(weather_index+1)%4
		weather_name=["Clear","Overcast","Rain","Sea mist"][weather_index]
	var level:float=[0,.42,1,.64][weather_index]
	weather_blend=move_toward(weather_blend,level,delta*.055)
	rain.emitting=weather_index==2 and weather_blend>.62
	env_timer-=delta
	if env_timer<=0:
		env_timer=.4
		update_sky()
	step_count+=1
	for actor in pedestrians:
		if actor.visible:
			var far:=actor.position.distance_squared_to(observer)>4900
			if not far or step_count%6==0:
				actor.advance(delta*(6 if far else 1),signal_clock,observer,traffic)
	for actor in traffic:
		if actor.visible:
			actor.advance(delta,signal_clock,observer,traffic)

