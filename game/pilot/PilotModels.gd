extends RefCounted

var palette: Dictionary = {}

func mat(hex: String, metal: float = 0.0, rough: float = 0.65, glow: float = 0.0) -> StandardMaterial3D:
	var key := hex + str(metal) + str(rough) + str(glow)
	if palette.has(key):
		return palette[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.metallic = metal
	m.roughness = rough
	if glow > 0:
		m.emission_enabled = true
		m.emission = Color(hex)
		m.emission_energy_multiplier = glow
	palette[key] = m
	return m

func joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	return n

func piece(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = material
	parent.add_child(n)
	n.position = pos
	return n

func box(p: Node3D, pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return piece(p,mesh,pos,m)

func oval(p: Node3D, pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 8
	var n := piece(p,mesh,pos,m)
	n.scale = size
	return n

func rod(p: Node3D, a: Vector3, b: Vector3, r: float, m: Material, top_radius: float = -1) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 1
	mesh.bottom_radius = r
	mesh.top_radius = top_radius if top_radius >= 0 else r
	mesh.height = a.distance_to(b)
	var n := piece(p,mesh,(a+b)*.5,m)
	n.quaternion = Quaternion(Vector3.UP, (b-a).normalized())
	return n

# Rings describe longitudinal coachwork sections (z, half width, lower y, upper y).
func coachwork(p: Node3D, sections: Array, m: Material, shoulder: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for row in sections:
		var z: float = row[0]
		var w: float = row[1]
		var b: float = row[2]
		var t: float = row[3]
		rings.append([Vector3(-w*.92,b,z),Vector3(-w,b+.1,z),Vector3(-w,t-.07,z),Vector3(-w*shoulder,t,z),Vector3(w*shoulder,t,z),Vector3(w,t-.07,z),Vector3(w,b+.1,z),Vector3(w*.92,b,z)])
	for i in range(rings.size()-1):
		for j in 8:
			var k := (j+1)%8
			quad(st,rings[i][j],rings[i+1][j],rings[i+1][k],rings[i][k])
	for j in range(1,7):
		tri(st,rings[0][0],rings[0][j],rings[0][j+1])
		var end: Array = rings.back()
		tri(st,end[0],end[j+1],end[j])
	return piece(p,st.commit(),Vector3.ZERO,m)

func tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	var norm := (b-a).cross(c-a).normalized()
	for pos in [a,c,b]:
		st.set_normal(norm)
		st.add_vertex(pos)

func quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	tri(st,a,b,c)
	tri(st,a,c,d)

func car(parent: Node3D) -> Dictionary:
	var body := joint(parent,Vector3.ZERO)
	var paint := mat("226060",.65,.23)
	var deep := mat("152328",.5,.26)
	var tire := mat("202126",0,.92)
	var chrome := mat("bcc6bd",.83,.24)
	var glass := mat("688b95",.25,.17)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = .48
	var seats := mat("93664a",0,.78)
	var lamp := mat("ffe3a0",.2,.2,1.65)
	var tail := mat("ca3429",.1,.2,1.4)
	var brake_lenses: Array = []
	var doors: Array = []
	coachwork(body,[[-2.28,.78,.46,.71],[-2.13,.90,.36,.83],[-1.34,.94,.39,.93],[-.8,.94,.4,1.0],[.6,.95,.39,.98],[1.45,.93,.40,.94],[2.18,.86,.45,.91],[2.24,.77,.49,.85]],paint,.88)
	coachwork(body,[[-.93,.83,.93,.99],[-.38,.75,.96,1.43],[-.13,.73,.96,1.51],[.58,.74,.95,1.50],[1.25,.84,.93,1.02]],glass,.86)
	coachwork(body,[[-.38,.64,1.40,1.48],[-.13,.67,1.45,1.54],[.58,.66,1.44,1.53],[.74,.63,1.37,1.45]],paint,.91)
	for side in [-1,1]:
		var s := float(side)
		rod(body,Vector3(s*.83,.98,-.93),Vector3(s*.67,1.46,-.34),.034,chrome)
		rod(body,Vector3(s*.89,.97,1.23),Vector3(s*.68,1.48,.57),.047,paint)
		rod(body,Vector3(s*.86,.99,.22),Vector3(s*.73,1.49,.18),.036,deep)
		rod(body,Vector3(s*.91,.96,-.98),Vector3(s*.91,.96,1.25),.016,chrome)
		box(body,Vector3(s*.948,.50,.1),Vector3(.027,.045,1.65),deep)
		var door := joint(body,Vector3(s*.942,0,-.78))
		doors.append(door)
		box(door,Vector3(0,.73,.628),Vector3(.035,.385,1.25),paint)
		box(door,Vector3(s*.025,.86,1.04),Vector3(.036,.035,.16),chrome)
		rod(door,Vector3(0,.945,.015),Vector3(0,.945,1.245),.014,chrome)
		rod(door,Vector3(0,.54,1.25),Vector3(0,.922,1.25),.007,deep)
		oval(body,Vector3(s*1.0,1.02,-.57),Vector3(.23,.12,.22),paint)
		box(body,Vector3(s*.65,.727,-2.237),Vector3(.38,.105,.095),lamp)
		brake_lenses.append(box(body,Vector3(s*.625,.77,2.20),Vector3(.44,.11,.085),tail))
		box(body,Vector3(s*.50,.37,2.13),Vector3(.15,.08,.24),chrome)
		box(body,Vector3(s*.37,.93,.34),Vector3(.42,.50,.15),seats)
		oval(body,Vector3(s*.37,1.19,.36),Vector3(.24,.18,.14),seats)
		box(body,Vector3(s*.37,.65,.10),Vector3(.42,.14,.47),seats)
	box(body,Vector3(0,.99,-.68),Vector3(1.44,.14,.29),deep)
	var rim := TorusMesh.new()
	rim.inner_radius = .13
	rim.outer_radius = .151
	rim.rings = 16
	rim.ring_segments = 8
	var steering := piece(body,rim,Vector3(-.37,1.02,-.40),deep)
	steering.rotation.x = PI*.38
	box(body,Vector3(0,.55,-2.24),Vector3(.93,.14,.095),deep)
	for i in 14:
		box(body,Vector3((i-6.5)*.062,.55,-2.292),Vector3(.014,.102,.016),chrome)
	box(body,Vector3(0,.54,2.245),Vector3(.37,.13,.022),mat("d9c5a1"))
	var wheels: Array = []
	for z in [-1.41,1.38]:
		for side in [-1,1]:
			var hub := joint(parent,Vector3(side*.90,.37,z))
			wheels.append(hub)
			rod(hub,Vector3(-.125,0,0),Vector3(.125,0,0),.355,tire)
			var x: float = side*.134
			rod(hub,Vector3(x*.92,0,0),Vector3(x,0,0),.243,chrome)
			rod(hub,Vector3(x,0,0),Vector3(x*1.04,0,0),.21,deep)
			for i in 6:
				var spoke := box(hub,Vector3(x*1.06,0,0),Vector3(.012,.43,.036),chrome)
				spoke.rotation.x = i*PI/6
			rod(hub,Vector3(x*1.05,0,0),Vector3(x*1.14,0,0),.069,paint)
	var lights: Array = []
	for s in [-1,1]:
		var light := SpotLight3D.new()
		body.add_child(light)
		light.position = Vector3(s*.65,.74,-2.27)
		light.rotation.x = -.09
		light.light_color = Color("ffdb9e")
		light.light_energy = 2.0
		light.spot_range = 21
		light.spot_angle = 25
		lights.append(light)
	return {"body":body,"wheels":wheels,"lights":lights,"doors":doors,"brakes":brake_lenses,"lens_dim":tail,"lens_bright":mat("ff251d",.1,.15,3.2)}

func human(p: Node3D, jacket: String = "b36a46", complexion: String = "aa6d50") -> Dictionary:
	var skin := mat(complexion,0,.74)
	var hair := mat("211b19")
	var coat := mat(jacket,0,.89)
	var rib := mat("74432f")
	var pants := mat("283745",0,.86)
	var shoe := mat("353337")
	var ivory := mat("e9d9b9")
	var hips := joint(p,Vector3(0,.91,0))
	oval(hips,Vector3(0,.02,0),Vector3(.38,.29,.25),pants)
	var chest := joint(hips,Vector3(0,.10,0))
	oval(chest,Vector3(0,.19,0),Vector3(.47,.52,.32),coat)
	oval(chest,Vector3(0,.014,.004),Vector3(.38,.13,.28),rib)
	rod(chest,Vector3(0,.04,-.140),Vector3(0,.37,-.132),.009,mat("c2a177",.55))
	oval(chest,Vector3(0,.421,0),Vector3(.21,.14,.20),rib)
	rod(chest,Vector3(0,.40,0),Vector3(0,.53,0),.072,skin)
	var head := joint(chest,Vector3(0,.59,0))
	oval(head,Vector3.ZERO,Vector3(.211,.285,.219),skin)
	oval(head,Vector3(0,.076,.011),Vector3(.221,.158,.225),hair)
	oval(head,Vector3(0,.014,.078),Vector3(.20,.159,.105),hair)
	oval(head,Vector3(0,.002,.125),Vector3(.105,.129,.12),hair)
	oval(head,Vector3(0,-.098,.127),Vector3(.079,.145,.084),hair)
	rod(head,Vector3(0,-.037,.132),Vector3(0,-.047,.132),.045,rib)
	oval(head,Vector3(0,-.008,-.106),Vector3(.045,.058,.051),skin)
	for side in [-1,1]:
		oval(head,Vector3(side*.105,-.004,.01),Vector3(.033,.062,.040),skin)
		oval(head,Vector3(side*.047,.022,-.096),Vector3(.035,.011,.014),hair)
	var legs: Array = []
	var shins: Array = []
	var arms: Array = []
	var elbows: Array = []
	for side in [-1,1]:
		var thigh := joint(hips,Vector3(side*.109,-.015,0))
		legs.append(thigh)
		rod(thigh,Vector3(0,-.005,0),Vector3(0,-.405,0),.102,pants,.074)
		var shin := joint(thigh,Vector3(0,-.403,0))
		shins.append(shin)
		oval(shin,Vector3.ZERO,Vector3(.153,.15,.15),pants)
		rod(shin,Vector3.ZERO,Vector3(0,-.387,.005),.076,pants,.054)
		oval(shin,Vector3(0,-.407,-.052),Vector3(.148,.132,.267),shoe)
		oval(shin,Vector3(0,-.444,-.053),Vector3(.15,.056,.267),ivory)
		var shoulder := joint(chest,Vector3(side*.193,.331,0))
		arms.append(shoulder)
		oval(shoulder,Vector3(side*.018,-.028,0),Vector3(.18,.195,.21),coat)
		rod(shoulder,Vector3(side*.013,-.03,0),Vector3(side*.045,-.269,.01),.08,coat,.061)
		var elbow := joint(shoulder,Vector3(side*.045,-.263,0))
		elbows.append(elbow)
		oval(elbow,Vector3.ZERO,Vector3(.128,.12,.14),coat)
		rod(elbow,Vector3.ZERO,Vector3(side*.015,-.202,-.038),.064,coat,.05)
		rod(elbow,Vector3(side*.015,-.188,-.036),Vector3(side*.015,-.223,-.044),.054,rib,.05)
		if side==1:
			box(elbow,Vector3(.060,-.181,-.038),Vector3(.04,.093,.079),mat("284750",.56,.28))
			box(elbow,Vector3(.083,-.180,-.04),Vector3(.006,.055,.049),mat("7cffe4",.18,.29,1.3))
		oval(elbow,Vector3(side*.018,-.261,-.055),Vector3(.082,.134,.09),skin)
	return {"hips":hips,"chest":chest,"legs":legs,"shins":shins,"arms":arms,"elbows":elbows}

