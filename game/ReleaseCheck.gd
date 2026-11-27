extends Node
## Runs only with -- --qa. Interactions use shipped bindings and GUI events.
var main
var out_dir := ""
var checks: Array[Dictionary] = []
var failures := 0
var metrics := {}
var pictures: Array[String] = []
var benchmark_samples := 180

func _check(name: String, ok: bool, detail := "") -> void:
	checks.append({"name":name,"passed":ok,"detail":detail})
	if not ok:
		failures += 1
	print("QA ", "PASS " if ok else "FAIL ", name, " ",detail)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _button(label: String) -> Button:
	var buttons: Array = main.ui.root.find_children("*","Button",true,false)
	for item in buttons:
		if item.text == label and item.is_visible_in_tree(): return item
	for item in buttons:
		if item.text.begins_with(label) and item.is_visible_in_tree():
			return item
	return null

func _click(label: String) -> bool:
	await get_tree().process_frame
	await get_tree().process_frame
	var btn := _button(label)
	if btn==null or btn.disabled:
		_check("click "+label,false,"Button absent or disabled on "+str(main.ui.screen))
		return false
	var point := btn.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new()
	motion.position=point
	motion.global_position=point
	get_viewport().push_input(motion,true)
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=point
		event.global_position=point
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		get_viewport().push_input(event,true)
	await get_tree().process_frame
	return true

func _set_action(action: String, down: bool) -> void:
	var event:InputEvent = InputMap.action_get_events(action)[0].duplicate()
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _tap(action: String) -> void:
	_set_action(action,true)
	await _frames(3)
	_set_action(action,false)
	await _frames(2)

func _picture(label:String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var ok := img!=null and not img.is_empty() and img.save_png(out_dir.path_join(label+".png"))==OK
	_check("capture "+label,ok)
	if ok: pictures.append(label+".png")

func _place(pos:Vector3) -> void:
	var p=main.player
	p.global_position=pos+Vector3.UP*.6
	p.velocity=Vector3.ZERO
	if p.in_car:
		p.car.global_position=p.global_position
		p.car.velocity=Vector3.ZERO

func _walk_to(destination: Vector3) -> bool:
	var p = main.player
	var held := {}
	var last_pos: Vector3 = p.global_position
	var evade := 0
	var evade_side := -1
	for n in 520:
		var diff: Vector3 = destination - p.global_position
		diff.y = 0
		if diff.length() <= 2.4: break
		if n%14 == 0:
			if n>0 and last_pos.distance_to(p.global_position)<.45:
				evade=16
				evade_side=-evade_side
			last_pos=p.global_position
		if evade>0:
			diff=diff.rotated(Vector3.UP,PI*.5*evade_side)
			evade-=1
		var local: Vector3 = diff.normalized().rotated(Vector3.UP,-float(p.get_snapshot().yaw))
		var desired := {"forward":local.z < -.34,"back":local.z > .34,"left":local.x < -.34,"right":local.x > .34,"sprint":true}
		for action in desired:
			if desired[action] != held.get(action,false): _set_action(action,desired[action])
		held = desired
		await _frames(5)
	for action in held:
		if held[action]: _set_action(action,false)
	await _frames(3)
	return Vector2(p.position.x-destination.x,p.position.z-destination.z).length() < 4

func _checkpoint(job:int,expected_step:int) -> void:
	var destination:Vector3=main.story.target()
	_place(destination)
	await _tap("interact")
	_check("position-assisted E at "+str(destination),main.story.job==job and main.story.step==expected_step,
		"job=%s step=%s" % [main.story.job,main.story.step])

func _board() -> void:
	if not main.player.in_car:
		_place(main.player.car.global_position+Vector3.RIGHT*2.3)
		await _tap("vehicle")
		await _frames(28)

func _exit_car() -> void:
	if main.player.in_car:
		await _tap("vehicle")
		await _frames(28)

func _moving(actors:Array, before:Array) -> int:
	var changed:=0
	for i in mini(actors.size(),before.size()):
		if actors[i].visible and actors[i].global_position.distance_to(before[i])>.08: changed+=1
	return changed

func _positions(actors:Array) -> Array:
	var positions: Array=[]
	for actor in actors: positions.append(actor.global_position)
	return positions

func _benchmark() -> void:
	var frame_ms:Array[float]=[]
	await RenderingServer.frame_post_draw
	var t:=Time.get_ticks_usec()
	var sum:=0.0
	for i in benchmark_samples:
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		var ms:=(now-t)/1000.0
		sum+=ms
		frame_ms.append(ms)
		t=now
	frame_ms.sort()
	metrics={"frame_count":benchmark_samples,"average_fps":1000.0*benchmark_samples/sum,
		"median_ms":frame_ms[benchmark_samples/2],"p95_ms":frame_ms[ceili(benchmark_samples*.95)-1],
		"p99_ms":frame_ms[ceili(benchmark_samples*.99)-1],"max_ms":frame_ms[-1],
		"window_pixels":str(DisplayServer.window_get_size()),"quality":main.quality,
		"adapter":RenderingServer.get_video_adapter_name(),"render_method":RenderingServer.get_current_rendering_method(),
		"gpu_memory_engine_bytes":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
		"static_memory_engine_bytes":OS.get_static_memory_usage(),"scenario":"Active on-foot spawn view, moving traffic, after short warm-up; frame_post_draw wall-clock intervals."}

func _write_result() -> void:
	var report={"passed":failures==0,"failed_count":failures,"checks":checks,"metrics":metrics,"captures":pictures,
		"method":"GUI buttons receive viewport mouse events. Gameplay receives physical keyboard/mouse events through Input. Objective and witness positions are assisted. QA uses isolated saves and settings."}
	var file:=FileAccess.open(out_dir.path_join("report.json"),FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(report,"\t"))
		file.close()
	else: failures+=1
	print("QA report ",out_dir," failures=",failures)
	get_tree().quit(0 if failures==0 else 1)

func run(game) -> void:
	main=game
	out_dir=ProjectSettings.globalize_path("user://qa/results")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-dir="):
			out_dir=arg.trim_prefix("--qa-dir=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	# A new test uses deterministic default settings independently of prior QA runs.
	await get_tree().create_timer(1.5).timeout
	_check("main menu",main.ui.screen=="menu" and _button("New Game")!=null)
	if "--home-park" in OS.get_cmdline_user_args():
		await _click("New Game")
		await _test_home_and_park()
		_write_result()
		return
	if "--flight" in OS.get_cmdline_user_args():
		await _click("New Game")
		await _test_flight()
		_write_result()
		return
	if "--systems" in OS.get_cmdline_user_args():
		await _exercise_systems()
		return
	if "--reopen" in OS.get_cmdline_user_args():
		await _click("Continue")
		_check("continue across process restart and damaged latest slot",main.mode=="game" and main.story.finished() and main.money==467)
		_write_result()
		return
	await _picture("01-main-menu")
	await _click("New Game")
	_check("new game via button",main.mode=="game" and main.player.active)
	if main.mode!="game":
		_write_result()
		return
	await _frames(35)
	var p=main.player
	var ped_before:=_positions(main.world.pedestrians)
	var traffic_before:=_positions(main.world.traffic)
	var hour_before:float=main.world.hour
	await _picture("02-harbor")
	await _benchmark()
	_check("pedestrians move",_moving(main.world.pedestrians,ped_before)>0,"Population %d" % ped_before.size())
	_check("traffic moves",_moving(main.world.traffic,traffic_before)>0,"Population %d" % traffic_before.size())
	_check("district clock advances",main.world.hour!=hour_before)
	var old_pos:Vector3=p.global_position
	_set_action("sprint",true)
	_set_action("left",true)
	await _frames(19)
	_set_action("left",false)
	_set_action("sprint",false)
	_check("movement and stamina",p.global_position.distance_to(old_pos)>.25 and p.stamina<100)
	var old_yaw:float=p.get_snapshot().yaw
	var motion:=InputEventMouseMotion.new()
	motion.relative=Vector2(102,-15)
	get_viewport().push_input(motion,true)
	await _frames(2)
	_check("mouse camera orbit",absf(float(p.get_snapshot().yaw)-old_yaw)>.05)
	await _tap("camera")
	_check("first-person camera",p.first_person)
	await _tap("camera")
	await _board()
	_check("board vehicle with F",p.in_car)
	_check("car engine audio starts on boarding",p._engine.playing)
	var car_start:Vector3=p.car.global_position
	_set_action("forward",true)
	await _frames(60)
	_set_action("forward",false)
	_check("accelerate and move",p.speed_kmh>2 and p.car.global_position.distance_to(car_start)>.4,"%0.2f km/h" % p.speed_kmh)
	await _picture("03-driving")
	_set_action("jump",true)
	await _frames(65)
	_set_action("jump",false)
	_check("handbrake",p.speed_kmh<1)
	await _exit_car()
	_check("exit vehicle",not p.in_car)
	await _tap("map")
	_check("M district map",main.ui.screen=="map")
	await _picture("04-map")
	await _click("Return to city")
	await _tap("pause")
	_check("Escape pause",main.ui.screen=="pause" and not p.active)
	await _click("Settings")
	_check("settings open",main.ui.screen=="settings")
	var before_q:int=main.quality
	await _click("Graphics quality")
	_check("quality changes",main.quality!=(before_q))
	for i in 3: await _click("Graphics quality")
	await _click("Back")
	await _click("Resume")
	_check("pause resume",main.mode=="game" and p.active)
	for point in [Vector3(8,0,8),Vector3(60,0,8)]:
		var reached := await _walk_to(point)
		_check("walk public streets to "+str(point),reached,str(p.position))
		if not reached:
			_write_result()
			return
		await _tap("interact")
	await _checkpoint(1,-1)
	_check("First light reward",main.money==170)
	await _checkpoint(1,0)
	# Check the vehicle restriction from the passenger's perspective before boarding.
	_place(main.story.target())
	await _tap("interact")
	_check("cold box requires vehicle",main.story.step==0)
	await _board()
	await _checkpoint(1,1)
	_check("cold box starts deadline",main.story.timer>0)
	await _checkpoint(2,-1)
	_check("Cold chain reward",main.money==350)
	_place(Vector3(-60,0,8))
	await _tap("interact")
	_check("fuel station purchase",p.fuel>99.9 and main.money==335)
	# Move to the clear road beside the pump for an unobstructed exit.
	_place(Vector3(-60,0,0))
	await _exit_car()
	await _checkpoint(2,0)
	await _checkpoint(2,1)
	await _checkpoint(2,2)
	await _checkpoint(3,-1)
	_check("After the tide reward and free roam",main.story.finished() and main.money==475)
	_place(Vector3(60,0,8))
	await _tap("interact")
	_check("market buys ration",main.items==2 and main.money==467)
	await _tap("inventory")
	_check("Tab inventory opens",main.ui.screen=="inventory")
	await _click("Use ration")
	_check("inventory consumes ration",main.items==1)
	await _click("Return to city")
	if not main.world.pedestrians.is_empty():
		_place(main.world.pedestrians[0].global_position+Vector3.RIGHT*2.2)
	await _frames(12)
	var before_ammo:int=p.ammo
	await _tap("attack")
	_check("pulse charge consumed",p.ammo==before_ammo-1)
	_check("witness reports discharge",main.wanted>0,"positioned near pedestrian")
	await _tap("reload")
	await _frames(56)
	_check("reload replenishes clip",p.ammo==p.CLIP_SIZE,"before=%d after=%d" % [before_ammo,p.ammo])
	await _tap("pause")
	await _click("Save game")
	var saved:Dictionary=main.saves.latest()
	_check("manual save writes",saved.get("money",-1)==main.money and saved.get("job",-1)==3)
	main.money=1
	await _tap("pause")
	await _click("Load last save")
	_check("pause load restores",main.money==saved.get("money",-1) and main.mode=="game")
	await _tap("pause")
	await _click("Main menu")
	await _click("Continue")
	_check("continue from menu",main.mode=="game" and main.story.finished())
	var latest:Dictionary=main.saves.latest()
	var generation:=int(latest.get("generation",-1))
	var slot:=generation%2
	var file:=FileAccess.open(main.saves.folder+"harbor%d.sav" % slot,FileAccess.WRITE)
	if file:
		file.store_string("QA corruption exercise")
		file.close()
	var recovered:Dictionary=main.saves.latest()
	_check("checksum recovery from newest damaged QA slot",recovered.get("generation",-99)==generation-1)
	_write_result()

func _exercise_systems() -> void:
	await _click("New Game")
	await _frames(35)
	var p = main.player
	var snap: Dictionary = p.get_snapshot()
	snap.position = [-41,.4,-132]
	snap.yaw = -1.13
	snap.pitch = .12
	p.restore_snapshot(snap)
	await _frames(28)
	await _picture("05-promenade")
	var world = main.world
	world.hour = 21.5
	world.weather_index = 1
	world.weather_timer = 94.99
	await _frames(8)
	_check("weather clock advances into rain",world.weather_name=="Rain")
	world.weather_blend = .77
	await _frames(8)
	_check("rain particles enabled",world.rain.emitting)
	snap.position = [10,.2,9]
	snap.yaw = 1.85
	p.restore_snapshot(snap)
	await _frames(12)
	await _picture("06-night-rain")
	_place(world.pedestrians[0].global_position+Vector3.RIGHT*2)
	for i in 5:
		await _tap("attack")
		await _frames(22)
	_check("five reports escalate patrol",main.wanted==5,str(main.wanted))
	_place(main.patrol.global_position+Vector3.RIGHT*3)
	await _frames(240)
	_check("detention releases player and fines wallet",main.wanted==0 and main.money==50,str(main.money))
	p.health=45
	await _tap("inventory")
	await _click("Use ration")
	_check("ration restores 30 health",p.health==75 and main.items==0,str(p.health))
	await _click("Return to city")
	await _tap("pause")
	await _click("Settings")
	var before:=DisplayServer.window_get_mode()
	await _click("Window mode")
	await _frames(15)
	_check("fullscreen switch",before!=DisplayServer.window_get_mode())
	await _click("Window mode")
	await _frames(15)
	_check("return to original window mode",before==DisplayServer.window_get_mode())
	await _click("Forward")
	var ev:=InputEventKey.new()
	ev.physical_keycode=KEY_I
	ev.pressed=true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await _frames(3)
	ev.pressed=false
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	_check("forward rebound to I",InputMap.action_get_events("forward")[0].physical_keycode==KEY_I)
	await _click("Forward")
	ev.physical_keycode=KEY_W
	ev.pressed=true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await _frames(2)
	ev.pressed=false
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	_check("forward restored to W",InputMap.action_get_events("forward")[0].physical_keycode==KEY_W)
	await _click("Back")
	await _click("Resume")
	_place(main.radio.CONTACT + Vector3.RIGHT)
	await _tap("interact")
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) and not DisplayServer.tts_get_voices_for_language("en").is_empty():
		for attempt in 20:
			if DisplayServer.tts_is_speaking(): break
			await _frames(3)
		_check("Inez dialogue speaks through installed Windows voice",DisplayServer.tts_is_speaking())
	await _click("Accept Dead Air")
	_check("NPC grants relay contract",main.radio.life==3)
	var stance:Dictionary=p.get_snapshot()
	stance.position=[7,0,-137]
	stance.first_person=true
	p.restore_snapshot(stance)
	await _frames(20)
	for hit in 3:
		var direction:Vector3=(main.radio.drone.global_position-p.camera.global_position).normalized()
		p._yaw=atan2(-direction.x,-direction.z)
		p._pitch=-asin(direction.y)
		await _frames(2)
		await _tap("attack")
		await _frames(24)
	_check("three aimed shots disable moving relay",main.radio.life==0,str(main.radio.life))
	var wallet:int=main.money
	_place(main.radio.CONTACT+Vector3.RIGHT)
	await _tap("interact")
	await _click("Collect payment")
	_check("return to NPC earns contract reward",main.money==wallet+120 and main.radio.life==-1)
	_write_result()

func _test_flight() -> void:
	var plane = main.plane
	main.world.set_quality(3)
	_check("Ultra enables 80 pedestrians",main.world.pedestrians.filter(func(actor): return actor.visible).size()==80)
	_place(plane.PARKING+Vector3(-3,0,0))
	await _tap("vehicle")
	_check("F boards the aircraft",plane.occupied and plane.camera.current and not main.player.active)
	if not plane.occupied: return
	_set_action("forward",true)
	_set_action("jump",true)
	await _frames(155)
	_set_action("forward",false)
	_set_action("jump",false)
	_check("aircraft takes off using throttle and climb",plane.airborne and plane.position.y>6)
	await _frames(550)
	_set_action("left",true)
	await _frames(155)
	_set_action("left",false)
	_set_action("forward",true)
	await _frames(350)
	_set_action("forward",false)
	_check("player steers over Tideglass",absf(plane.yaw)>1 and absf(plane.position.x)<144 and absf(plane.position.z)<144 and plane.position.y>=100,str(plane.position))
	await _picture("07-flight")
	await _tap("interact")
	_check("E requests runway approach",plane.returning)
	for attempt in 75:
		if not plane.returning: break
		await _frames(60)
	_check("aircraft lands and stops",not plane.airborne and plane.position.distance_to(plane.PARKING)<.1 and plane.speed==0)
	await _tap("vehicle")
	_check("F exits after landing",not plane.occupied and main.player.active and main.player.camera.current)

func _test_home_and_park() -> void:
	var p = main.player
	var home = main.home
	var ring = main.ring
	_place(ring.CENTER+Vector3(0,0,2.8))
	await _tap("interact")
	await _click("Start chase")
	var start: Vector3 = ring.opponent.position
	await _frames(45)
	_check("Teo runs in the park chase",ring.stage==ring.Stage.CHASE and start.distance_to(ring.opponent.position)>1)
	_place(ring.opponent.position+Vector3(0,0,1.4))
	await _frames(10)
	_check("tag switches chase to sparring",ring.stage==ring.Stage.SPAR)
	if ring.stage!=ring.Stage.SPAR: return
	var direction: Vector3 = ring.opponent.position-p.position
	p._yaw=atan2(-direction.x,-direction.z)
	await _frames(18)
	var before_hp: float = p.health
	await _frames(35)
	_set_action("aim",true)
	await _frames(48)
	_set_action("aim",false)
	_check("opponent reaches player and guard reduces damage",before_hp-p.health==4,str(before_hp-p.health))
	var retreat: Vector3 = p.position
	var hunter: Vector3 = ring.opponent.position
	_set_action("back",true)
	_set_action("sprint",true)
	await _frames(36)
	_set_action("sprint",false)
	_set_action("back",false)
	_check("opponent chases a retreating player",retreat.distance_to(p.position)>1 and hunter.distance_to(ring.opponent.position)>.5)
	_place(ring.opponent.position+Vector3(0,0,1.28))
	p._yaw=0
	await _frames(5)
	var before_money: int = main.money
	for punch in 4:
		await _tap("melee")
		await _frames(25)
	_check("four unarmed hits win sparring and earn the first prize",ring.stage==ring.Stage.IDLE and main.money==before_money+55 and ring.rewarded)
	await _picture("08-harbor-sparring")
	_place(home.ADDRESS+Vector3.RIGHT)
	await _tap("interact")
	await _frames(12)
	_check("E enters player apartment",home.inside and p.indoors and p.position.distance_to(home.ENTRY)<1)
	await _picture("09-anchor-lofts")
	p.health=54
	p.stamina=19
	_place(home.TABLE+Vector3(0,0,1.12))
	await _tap("interact")
	await _click("Eat a ration")
	_check("apartment meal consumes a ration and restores health",main.items==0 and p.health==89 and p.stamina>=99)
	_place(home.PARTNER+Vector3(0,0,1.15))
	await _tap("interact")
	await _click("Talk about starting a family")
	_check("Elena agrees to a family plan",home.family_status==1)
	await _click("Back to apartment")
	_place(home.BED+Vector3(-1.95,0,0))
	await _tap("interact")
	await _click("Spend the evening together")
	_check("private evening fades to a title card",main.ui.screen=="home_rest")
	await get_tree().create_timer(1.35).timeout
	_check("next morning retains family progress",home.family_status==2 and main.world.hour>=7 and main.world.hour<8)
	for morning in 3:
		_place(home.BED+Vector3(-1.95,0,0))
		await _tap("interact")
		await _click("Sleep until morning")
		await get_tree().create_timer(1.35).timeout
	_check("three rests start the next family chapter",home.family_status==3 and home.crib.visible)
	await _tap("pause")
	await _click("Load last save")
	_check("load preserves apartment, child and first sparring prize",home.inside and p.indoors and home.family_status==3 and home.crib.visible and ring.rewarded)
	_place(home.ENTRY)
	await _tap("interact")
	_check("apartment exit returns to Tideglass",not home.inside and p.position.distance_to(home.ADDRESS)<3)
