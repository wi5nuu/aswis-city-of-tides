extends Node3D

const ADDRESS := Vector3(8,0,34)
const ORIGIN := Vector3(720,0,0)
const ENTRY := ORIGIN+Vector3(0,.04,3)
const BED := ORIGIN+Vector3(4.3,.04,-2.5)
const TABLE := ORIGIN+Vector3(-4,.04,.8)
const PARTNER := ORIGIN+Vector3(-2.5,.04,-2.75)
const FAMILY_MORNINGS := 3
const Models = preload("res://pilot/PilotModels.gd")

var inside := false
var family_status := 0
var mornings := 0
var crib := Node3D.new()
var models := Models.new()

func _ready() -> void:
	var building := models.joint(self,ORIGIN)
	var marker := models.joint(self,ADDRESS)
	_label(marker,Vector3(0,2.1,0),"ANCHOR LOFTS  /  12B")
	_solid(building,Vector3(0,-.15,0),Vector3(13,.30,9),"8b604b")
	_solid(building,Vector3(0,1.55,-4.5),Vector3(13,3.1,.24),"7c8c84")
	_solid(building,Vector3(0,1.55,4.5),Vector3(13,3.1,.24),"9a9990")
	for x in [-6.5,6.5]:
		_solid(building,Vector3(x,1.55,0),Vector3(.24,3.1,9),"8a938b")
	for x in [-4.4,0,4.4]:
		models.box(building,Vector3(x,1.98,-4.34),Vector3(3.25,1.54,.06),models.mat("294d5a",.3,.34))
		for rail in [-.76,.76]:
			models.box(building,Vector3(x,1.98+rail,-4.27),Vector3(3.28,.06,.08),models.mat("dec499"))
		models.box(building,Vector3(x,1.98,-4.27),Vector3(.055,1.54,.08),models.mat("dec499"))
		var light := OmniLight3D.new()
		building.add_child(light)
		light.position = Vector3(x,2.7,-.5)
		light.light_color = Color("#ffe0ba")
		light.light_energy = 1.45
		light.omni_range = 8
	for x in range(-6,7):
		models.box(building,Vector3(x,.006,0),Vector3(.018,.008,9),models.mat("665042"))
	models.box(building,Vector3(0,1.15,4.33),Vector3(1.45,2.29,.12),models.mat("243e46"))
	_label(building,Vector3(0,2.5,4.02),"EXIT")
	_solid(building,Vector3(4.1,.29,-2.9),Vector3(2.8,.58,2.9),"513f32")
	models.box(building,Vector3(4.1,.68,-2.9),Vector3(2.75,.22,2.9),models.mat("dfd2bc"))
	models.box(building,Vector3(4.1,.82,-2.56),Vector3(2.78,.09,2.09),models.mat("3d8582"))
	for x in [3.44,4.76]:
		models.oval(building,Vector3(x,.83,-3.96),Vector3(.96,.21,.59),models.mat("e4d9c1"))
	_label(building,Vector3(4.3,1.27,-2.2),"BED")
	_solid(building,Vector3(-4,.43,.8),Vector3(1.8,.86,1.03),"705341")
	models.box(building,Vector3(-4,.88,.8),Vector3(1.85,.09,1.09),models.mat("b7885d"))
	models.oval(building,Vector3(-4,.95,.78),Vector3(.42,.05,.42),models.mat("e7dacc"))
	_label(building,Vector3(-4,1.46,.8),"DINING")
	_solid(building,Vector3(-5.4,.53,-3.75),Vector3(2.0,1.06,1.18),"405d5d")
	models.box(building,Vector3(-5.4,1.08,-3.75),Vector3(2.10,.08,1.23),models.mat("a39a86"))
	var spouse := models.joint(building,PARTNER-ORIGIN)
	models.human(spouse,"793b62","b17d60")
	spouse.rotation.y = PI
	_label(spouse,Vector3.UP*2.25,"ELENA")
	building.add_child(crib)
	crib.position = Vector3(5.48,0,1.43)
	_solid(crib,Vector3(0,.56,0),Vector3(1,.45,1.58),"644d43")
	models.box(crib,Vector3(0,.80,0),Vector3(.9,.12,1.49),models.mat("ebe2ce"))
	models.oval(crib,Vector3(0,.9,.05),Vector3(.42,.22,.78),models.mat("60a6a0"))
	models.oval(crib,Vector3(0,.94,-.29),Vector3(.19,.16,.18),models.mat("c49472"))
	_label(crib,Vector3(0,1.37,0),"LIO")
	restore({})

func _solid(parent: Node3D, pos: Vector3, size: Vector3, color: String) -> void:
	models.box(parent,pos,size,models.mat(color))
	var body := StaticBody3D.new()
	parent.add_child(body)
	body.position = pos
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	body.add_child(collision)

func _label(parent: Node3D, pos: Vector3, caption: String) -> void:
	var signboard := Label3D.new()
	signboard.text = caption
	signboard.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	signboard.font_size = 36
	signboard.outline_size = 6
	parent.add_child(signboard)
	signboard.position = pos

func restore(data: Dictionary) -> void:
	inside = bool(data.get("inside",false))
	family_status = clampi(int(data.get("family",0)),0,3)
	mornings = clampi(int(data.get("mornings",0)),0,FAMILY_MORNINGS)
	_show_family()

func snapshot() -> Dictionary:
	return {"inside":inside,"family":family_status,"mornings":mornings}

func rest() -> bool:
	if family_status != 2: return false
	mornings += 1
	if mornings < FAMILY_MORNINGS: return false
	family_status = 3
	_show_family()
	return true

func _show_family() -> void:
	crib.visible = family_status==3
	crib.process_mode = Node.PROCESS_MODE_INHERIT if crib.visible else Node.PROCESS_MODE_DISABLED

func activity(pos: Vector3) -> String:
	if pos.distance_to(ENTRY)<2.0: return "leave"
	if pos.distance_to(PARTNER)<2.0: return "partner"
	if pos.distance_to(BED)<2.45: return "bed"
	if pos.distance_to(TABLE)<1.85: return "dining"
	if family_status==3 and pos.distance_to(ORIGIN+Vector3(5.48,0,1.43))<1.6: return "child"
	return ""
