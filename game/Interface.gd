extends CanvasLayer

signal command(action: String)
const Atlas = preload("res://CityAtlas.gd")
const Art = preload("res://TitleArt.gd")
const INK := Color("#101e24")
const PANEL := Color("#15262de9")
const PAPER := Color("#f6efdd")
const MUTED := Color("#b3c5bf")
const GOLD := Color("#f2af70")
const MINT := Color("#96dfc4")
const TITLES := ["Low","Medium","High","Ultra"]
const ACTIONS := ["forward","back","left","right","sprint","jump","vehicle","interact","reload","attack","aim","melee","map","inventory","horn","camera","pause"]

var root := Control.new()
var screen := ""
var previous := ""
var started := false
var has_save := false
var capture := ""
var rebind_message := ""
var cfg := ConfigFile.new()
var settings_file := "user://settings.cfg"
var data := {}
var nodes := {}
var display_font := SystemFont.new()
var body_font := SystemFont.new()
var mono_font := SystemFont.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	display_font.font_names = PackedStringArray(["Bahnschrift SemiCondensed","Bahnschrift","Arial"])
	display_font.font_weight = 700
	body_font.font_names = PackedStringArray(["Segoe UI","Arial"])
	mono_font.font_names = PackedStringArray(["Consolas","Courier New"])
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if "--qa" in OS.get_cmdline_user_args():
		settings_file = "user://qa/settings.cfg"
	cfg.load(settings_file)
	for action: String in ACTIONS:
		if cfg.has_section_key("bindings",action):
			var event = cfg.get_value("bindings",action)
			if event is InputEvent and InputMap.has_action(action):
				InputMap.action_erase_events(action)
				InputMap.action_add_event(action,event)
	_apply_volume(float(cfg.get_value("display","volume",80)))
	if bool(cfg.get_value("display","fullscreen",false)):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	call_deferred("_signal_quality")

func _signal_quality() -> void:
	command.emit("quality:%d" % int(cfg.get_value("display","quality",2)))

func _clear(next: String) -> void:
	if screen in ["talk","home_menu","spar_offer"] and screen!=next and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()
	nodes.clear()
	screen = next
	capture = ""

func _fill(parent: Control, child: Control) -> void:
	parent.add_child(child)
	child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _rect(parent:Control, child:Control, anchors:Vector4, offsets:Vector4) -> void:
	parent.add_child(child)
	child.anchor_left=anchors.x
	child.anchor_top=anchors.y
	child.anchor_right=anchors.z
	child.anchor_bottom=anchors.w
	child.offset_left=offsets.x
	child.offset_top=offsets.y
	child.offset_right=offsets.z
	child.offset_bottom=offsets.w

func _color(c:Color) -> ColorRect:
	var box := ColorRect.new()
	box.color=c
	box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return box

func _style(c:Color, border:=Color.TRANSPARENT) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=c
	style.border_color=border
	style.set_border_width_all(1)
	style.content_margin_left=13
	style.content_margin_right=13
	style.content_margin_top=5
	style.content_margin_bottom=5
	return style

func _label(parent:Control, caption:String, font_size:=18, color:=PAPER, family:Font=null) -> Label:
	var result:=Label.new()
	result.text=caption
	result.add_theme_font_override("font",body_font if family==null else family)
	result.add_theme_font_size_override("font_size",font_size)
	result.add_theme_color_override("font_color",color)
	result.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	return result

func _stack(parent:Control,gap:int) -> VBoxContainer:
	var result:=VBoxContainer.new()
	result.add_theme_constant_override("separation",gap)
	parent.add_child(result)
	return result

func _button(parent:Control,caption:String,callback:Callable,primary:=false) -> Button:
	var b:=Button.new()
	b.text=caption
	b.custom_minimum_size=Vector2(0,39)
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",body_font)
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_color_override("font_color",INK if primary else PAPER)
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_pressed_color",INK)
	b.add_theme_stylebox_override("normal",_style(GOLD if primary else Color("#26383e"),Color("#556568")))
	b.add_theme_stylebox_override("hover",_style(MINT))
	b.add_theme_stylebox_override("pressed",_style(GOLD))
	parent.add_child(b)
	b.pressed.connect(callback)
	return b

func _send(action:String) -> void:
	command.emit(action)

func _menu_stack() -> VBoxContainer:
	var stack:=VBoxContainer.new()
	_rect(root,stack,Vector4(0,.5,0,.5),Vector4(64,-255,506,255))
	stack.add_theme_constant_override("separation",8)
	return stack

func show_menu(saved:bool) -> void:
	has_save=saved
	_clear("menu")
	var artwork:=Art.new()
	artwork.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_fill(root,artwork)
	_rect(root,_color(Color("#111f28f4")),Vector4(0,0,0,1),Vector4(0,0,555,0))
	_rect(root,_color(GOLD),Vector4(0,0,0,1),Vector4(550,0,553,0))
	var stack:=_menu_stack()
	_label(stack,"T I D E G L A S S     /     G U L F   C O A S T",15,MINT,mono_font)
	_label(stack,"ASWIS",31,GOLD,display_font)
	var title:=_label(stack,"CITY OF TIDES",60,PAPER,display_font)
	title.add_theme_constant_override("outline_size",0)
	_label(stack,"Mara Vale  /  Harbor courier",20,MUTED)
	var gap:=Control.new()
	gap.custom_minimum_size.y=19
	stack.add_child(gap)
	if saved:
		_button(stack,"Continue",_send.bind("continue"),true)
	_button(stack,"New Game",_send.bind("new"),not saved)
	_button(stack,"Settings",_open_settings)
	_button(stack,"Quit to desktop",_send.bind("quit"))
	if not started:
		started=true
		var splash:=_color(INK)
		splash.mouse_filter=Control.MOUSE_FILTER_STOP
		_fill(root,splash)
		var center:=CenterContainer.new()
		_fill(splash,center)
		var lockup:=_stack(center,4)
		var mark:=_label(lockup,"◈",64,GOLD)
		mark.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		_label(lockup,"A S W I S   /   W I S N U",24,PAPER,display_font)
		var tween:=splash.create_tween()
		tween.tween_interval(.75)
		tween.tween_property(splash,"modulate:a",0,.45)
		tween.tween_callback(splash.queue_free)

func _overlay(header:String,sub:String) -> VBoxContainer:
	_fill(root,_color(Color("#0c1a20e9")))
	var outer:=VBoxContainer.new()
	_rect(root,outer,Vector4(0,0,1,1),Vector4(52,30,-52,-30))
	outer.add_theme_constant_override("separation",8)
	_label(outer,"T I D E G L A S S     /     "+sub,15,MINT,mono_font)
	_label(outer,header,45,PAPER,display_font)
	return outer

func show_pause(saved:bool) -> void:
	has_save=saved
	_clear("pause")
	var stack:=_overlay("On a break","SESSION")
	var buttons:=_stack(stack,8)
	buttons.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	buttons.custom_minimum_size.x=370
	_button(buttons,"Resume",_send.bind("resume"),true)
	_button(buttons,"Save game",_send.bind("save"))
	if saved:
		_button(buttons,"Load last save",_send.bind("load"))
	_button(buttons,"Settings",_open_settings)
	_button(buttons,"Main menu",_send.bind("menu"))

func _open_settings() -> void:
	previous=screen
	_settings()

func _return_settings() -> void:
	if previous=="pause":
		show_pause(has_save)
	else:
		show_menu(has_save)

func consume_overlay_back() -> bool:
	if screen=="settings":
		if capture!="":
			capture=""
			_settings()
		else:
			_return_settings()
		return true
	return false

func _settings() -> void:
	_clear("settings")
	var outer:=_overlay("Settings","PREFERENCES")
	var cols:=HBoxContainer.new()
	outer.add_child(cols)
	cols.size_flags_vertical=Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation",50)
	var left:=_stack(cols,10)
	left.custom_minimum_size.x=385
	_label(left,"DISPLAY",16,GOLD,mono_font)
	var quality:=clampi(int(cfg.get_value("display","quality",2)),0,TITLES.size()-1)
	_button(left,"Graphics quality    "+TITLES[quality]+"   ›",_cycle_quality)
	_button(left,"Window mode    "+("Fullscreen" if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else "Windowed")+"   ›",_fullscreen)
	_label(left,"MASTER VOLUME",16,GOLD,mono_font)
	var slider:=HSlider.new()
	slider.min_value=0
	slider.max_value=100
	slider.step=1
	slider.value=float(cfg.get_value("display","volume",80))
	left.add_child(slider)
	nodes.volume=_label(left,"%d%%" % int(slider.value),16,MUTED,mono_font)
	slider.value_changed.connect(_volume_changed)
	_button(left,"NPC voice    "+("On" if cfg.get_value("audio","npc_voice",true) else "Off"),_toggle_voice)
	_label(left,"KEYBOARD AND MOUSE",16,GOLD,mono_font)
	var guide:=_label(left,"Select a binding, then press a key or mouse button.",17,MUTED)
	guide.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	nodes.binding_status=_label(left,rebind_message,16,GOLD)
	nodes.binding_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var scroll:=ScrollContainer.new()
	cols.add_child(scroll)
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var controls:=_stack(scroll,4)
	controls.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for a: String in ACTIONS:
		if InputMap.has_action(a):
			var b:=_button(controls,a.capitalize()+"     /     "+_key_text(a),_begin_bind.bind(a))
			b.custom_minimum_size.y=33
	var back:=_button(outer,"Back",_return_settings)
	back.custom_minimum_size.x=160
	back.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN

func _cycle_quality() -> void:
	var q:=(int(cfg.get_value("display","quality",2))+1)%TITLES.size()
	cfg.set_value("display","quality",q)
	cfg.save(settings_file)
	_signal_quality()
	_settings()

func _fullscreen() -> void:
	var enabled:=DisplayServer.window_get_mode()!=DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED)
	cfg.set_value("display","fullscreen",enabled)
	cfg.save(settings_file)
	_settings()

func _apply_volume(pct:float) -> void:
	AudioServer.set_bus_mute(0,pct<=0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(pct/100.0,0.0001)))

func _volume_changed(value:float) -> void:
	cfg.set_value("display","volume",value)
	cfg.save(settings_file)
	_apply_volume(value)
	nodes.volume.text="%d%%" % int(value)

func _key_text(action:String) -> String:
	var events:=InputMap.action_get_events(action)
	if events.is_empty():
		return "Unassigned"
	return events[0].as_text().replace(" (Physical)","")

func _begin_bind(action:String) -> void:
	capture=action
	nodes.binding_status.text="Press a new input for "+action+"."

func _input(event:InputEvent) -> void:
	if capture=="" or screen!="settings":
		return
	var binding:InputEvent
	if event is InputEventKey and event.pressed and not event.echo:
		var key:=InputEventKey.new()
		key.physical_keycode=event.physical_keycode
		binding=key
	elif event is InputEventMouseButton and event.pressed:
		var btn:=InputEventMouseButton.new()
		btn.button_index=event.button_index
		binding=btn
	else:
		return
	get_viewport().set_input_as_handled()
	for a: String in ACTIONS:
		if a!=capture and InputMap.has_action(a) and InputMap.event_is_action(binding,a):
			nodes.binding_status.text="Already assigned to "+a+". Choose another input."
			return
	InputMap.action_erase_events(capture)
	InputMap.action_add_event(capture,binding)
	cfg.set_value("bindings",capture,binding)
	cfg.save(settings_file)
	rebind_message=capture.capitalize()+"  /  "+_key_text(capture)
	_settings()
func _plate(anchors:Vector4,offsets:Vector4) -> VBoxContainer:
	var panel:=PanelContainer.new()
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",_style(PANEL,Color("#647b7566")))
	_rect(root,panel,anchors,offsets)
	return _stack(panel,2)

func _bar(stack:Control,c:Color) -> ProgressBar:
	var bar:=ProgressBar.new()
	bar.custom_minimum_size=Vector2(0,6)
	bar.show_percentage=false
	bar.add_theme_stylebox_override("background",_style(Color("#43575b")))
	bar.add_theme_stylebox_override("fill",_style(c))
	stack.add_child(bar)
	return bar

func show_game() -> void:
	_clear("game")
	var mission:=_plate(Vector4.ZERO,Vector4(26,23,450,119))
	nodes.mission=_label(mission,"HARBOR DISPATCH",14,GOLD,mono_font)
	nodes.objective=_label(mission,"",20,PAPER,display_font)
	nodes.objective.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var right:=_plate(Vector4(1,0,1,0),Vector4(-232,23,-26,112))
	nodes.cash=_label(right,"",25,PAPER,display_font)
	nodes.time=_label(right,"",14,MUTED,mono_font)
	nodes.wanted=_label(right,"",13,GOLD,mono_font)
	var chart:=Atlas.new()
	chart.clip_contents=true
	chart.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_rect(root,chart,Vector4(0,1,0,1),Vector4(26,-192,212,-64))
	nodes.chart=chart
	var vitals:=_plate(Vector4(0,1,0,1),Vector4(26,-62,212,-18))
	var row:=HBoxContainer.new()
	vitals.add_child(row)
	nodes.vitalstext=_label(row,"",12,PAPER,mono_font)
	nodes.hp=_bar(vitals,MINT)
	nodes.sp=_bar(vitals,GOLD)
	var status:=_plate(Vector4(1,1,1,1),Vector4(-244,-101,-26,-20))
	nodes.readout=_label(status,"",26,PAPER,display_font)
	nodes.detail=_label(status,"",14,MUTED,mono_font)
	var guide:=_plate(Vector4(.5,1,.5,1),Vector4(-315,-89,315,-22))
	nodes.hint=_label(guide,"",18,PAPER)
	nodes.hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	nodes.hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var tips:=_label(guide,"",13,MUTED,mono_font)
	tips.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tips.text="%s  map     %s  bag     %s  pause" % [_key_text("map"),_key_text("inventory"),_key_text("pause")]
	nodes.reticle=_color(Color("#efefddaa"))
	_rect(root,nodes.reticle,Vector4(.5,.5,.5,.5),Vector4(-2,-2,2,2))
	nodes.toast=_label(root,"",19,GOLD,display_font)
	nodes.toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	nodes.toast.offset_top=130
	nodes.toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	nodes.toast.add_theme_color_override("font_shadow_color",Color("#102028"))
	nodes.toast.add_theme_constant_override("shadow_offset_y",2)
	update_hud(data)

func show_map() -> void:
	_clear("map")
	var stack:=_overlay("District map","NAVIGATION")
	var row:=HBoxContainer.new()
	stack.add_child(row)
	row.add_theme_constant_override("separation",24)
	row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var chart:=Atlas.new()
	chart.expanded=true
	chart.clip_contents=true
	chart.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(chart)
	nodes.chart=chart
	var key:=_stack(row,12)
	key.custom_minimum_size.x=245
	_label(key,"MAP KEY",16,GOLD,mono_font)
	_label(key,"▲  Mara Vale",18,MINT)
	_label(key,"○  Current objective",18,GOLD)
	_label(key,"•  District services",18,PAPER)
	var obj:=_label(key,str(data.get("objective","")),18,MUTED)
	obj.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_button(key,"Return to city",_send.bind("resume"))
	update_hud(data)

func show_inventory() -> void:
	_clear("inventory")
	var stack:=_overlay("Courier bag","INVENTORY")
	var card:=_stack(stack,12)
	card.custom_minimum_size.x=415
	card.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	nodes.wallet=_label(card,"",25,PAPER,display_font)
	nodes.food=_label(card,"",20,MUTED)
	nodes.pulse=_label(card,"",20,MUTED)
	nodes.eat=_button(card,"Use ration",_send.bind("eat"),true)
	_button(card,"Return to city",_send.bind("resume"))
	nodes.bag_notice=_label(card,"",17,GOLD)
	update_hud(data)

func update_hud(latest:Dictionary) -> void:
	data=latest
	if nodes.has("chart"):
		nodes.chart.data=data
		nodes.chart.queue_redraw()
	if screen=="inventory":
		var items:=int(data.get("items",0))
		nodes.wallet.text="Wallet    $%d" % int(data.get("money",0))
		nodes.food.text="Food rations    × %d" % items
		nodes.pulse.text="Pulse tool    /    %d charges loaded" % int(data.get("ammo",0))
		nodes.eat.disabled=items<=0
		nodes.bag_notice.text=str(data.get("notice",""))
	if screen!="game":
		return
	var hours:=float(data.get("hour",0))
	var mins:=int(hours*60)%1440
	nodes.mission.text=str(data.get("mission","Harbor dispatch")).to_upper()
	nodes.objective.text=str(data.get("objective","Explore Tideglass."))
	nodes.cash.text="$ %d" % int(data.get("money",0))
	nodes.time.text="%02d:%02d   %s" % [floori(mins/60.0),mins%60,str(data.get("weather","")).to_upper()]
	var wanted:=clampi(int(data.get("wanted",0)),0,5)
	nodes.wanted.text=("DISPATCH    "+"◆".repeat(wanted)) if wanted>0 else "DISPATCH    CLEAR"
	var hp:=int(data.get("health",100))
	var sp:=int(data.get("stamina",100))
	nodes.hp.value=hp
	nodes.sp.value=sp
	nodes.vitalstext.text="HP %3d    STA %3d" % [hp,sp]
	if data.get("flight",false):
		nodes.readout.text="%03d  km/h" % int(data.airspeed)
		nodes.detail.text="ALTITUDE  %d m" % int(data.altitude)
	elif data.get("in_car",false):
		nodes.readout.text="%03d  km/h" % int(absf(float(data.get("speed",0))))
		nodes.detail.text="FUEL    %d%%" % int(data.get("fuel",100))
	elif data.get("unarmed",false):
		nodes.readout.text="UNARMED"
		nodes.detail.text=""
	else:
		nodes.readout.text="PULSE   /   %02d" % int(data.get("ammo",0))
		nodes.detail.text="HARBOR SERVICE ISSUE"
	nodes.hint.text=str(data.get("hint",""))
	nodes.toast.text=str(data.get("notice",""))
	nodes.reticle.visible=not data.get("flight",false) and not data.get("in_car",false) and Input.is_action_pressed("aim")

func _toggle_voice() -> void:
	cfg.set_value("audio","npc_voice",not cfg.get_value("audio","npc_voice",true))
	cfg.save(settings_file)
	_settings()

func _speak_dialogue(speaker: String, line: String) -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) or not cfg.get_value("audio","npc_voice",true):
		return
	var voices := DisplayServer.tts_get_voices_for_language("en")
	var volume := int(cfg.get_value("display","volume",80))
	if voices.is_empty() or volume<=0: return
	var voice := voices[0]
	var preferred := "zira" if speaker in ["Inez","Elena"] else "david"
	for candidate in voices:
		if preferred in candidate.to_lower():
			voice = candidate
			break
	DisplayServer.tts_speak(line,voice,volume,1.0,.95,1,true)

func conversation(speaker: String, life: int) -> void:
	_clear("talk")
	var panel := _overlay(speaker,"CONVERSATION")
	var line := "Good to see a courier. Looking for directions?"
	if speaker == "Inez":
		line = "My pier relay is jamming the harbor channel. Can you knock it offline?"
		if life > 0: line = "Still hearing static. Look for the orange relay at the north pier."
		if life == 0: line = "I can hear the ferries again. Here's what I owe you."
	_label(panel,line,22,PAPER)
	_speak_dialogue(speaker,line)
	var choices := _stack(panel,8)
	choices.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if speaker == "Inez":
		var choice := "Accept Dead Air  /  $120" if life < 0 else "Repeat the assignment"
		if life == 0: choice = "Collect payment"
		_button(choices,choice,_send.bind("job"),true)
	else:
		_button(choices,"Know anyone hiring?",_send.bind("work_tip"),true)
	_button(choices,"Ask about the neighborhood",_send.bind("tip"))
	_button(choices,"Leave conversation",_send.bind("resume"))

func sparring_offer(rewarded: bool) -> void:
	_clear("spar_offer")
	var panel := _overlay("Teo","HARBOR SPARRING")
	var line := "Catch me inside the park, and we can spar. Keep your guard up."
	if not rewarded: line += " Win the first round and you take $55."
	_label(panel,line,21,PAPER)
	_speak_dialogue("Teo",line)
	_button(panel,"Start chase",_send.bind("spar_start"),true)
	_button(panel,"Leave court",_send.bind("resume"))

func home_menu(activity: String, family: int, items: int, delivery_active: bool) -> void:
	_clear("home_menu")
	var names := {"dining":"Dinner at home","bed":"Bedroom","partner":"Elena","child":"Lio"}
	var panel := _overlay(names[activity],"ANCHOR LOFTS  /  12B")
	match activity:
		"dining":
			_label(panel,"%d rations available" % items,21,PAPER)
			var meal := _button(panel,"Eat a ration",_send.bind("home_meal"),true)
			meal.disabled = items<=0
		"bed":
			if delivery_active: _label(panel,"Finish the timed delivery before resting.",21,PAPER)
			var sleep := _button(panel,"Sleep until morning",_send.bind("home_sleep"),true)
			sleep.disabled = delivery_active
			if family==1:
				var together := _button(panel,"Spend the evening together",_send.bind("family_evening"))
				together.disabled = delivery_active
		"partner":
			var lines := ["Want to talk about starting a family?", "I'd like that. Let's spend a quiet evening together when you're ready.", "We have a little while to get the apartment ready. I'm glad we're doing this together.", "Lio is resting. Come check on him whenever you like."]
			_label(panel,lines[family],21,PAPER)
			_speak_dialogue("Elena",lines[family])
			if family==0:
				_button(panel,"Talk about starting a family",_send.bind("family_discuss"),true)
		"child":
			_label(panel,"Lio is sleeping in the crib.",21,PAPER)
	_button(panel,"Back to apartment",_send.bind("resume"))

func nightfall(together: bool) -> void:
	_clear("home_rest")
	_fill(root,_color(Color("#0c141a")))
	var center := CenterContainer.new()
	_fill(root,center)
	_label(center,"A quiet evening together" if together else "Resting until morning",24,PAPER)
