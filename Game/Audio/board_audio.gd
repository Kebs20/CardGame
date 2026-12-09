extends Node

const LEVELS := {"dice_grab":-17.,"dice_shake":-19.,"dice_roll":-12.,"dice_land":-18.,"draw":-15.,"fan":-24.,"card_play":-15.,"structure":-15.,"hover":-32.,"click":-24.,"cancel":-24.,"turn":-23.,"victory":-15.,"defeat":-17.,"heal":-23.,"buff":-25.,"blade":-16.,"heavy":-14.,"staff":-19.,"wing":-23.,"sling":-19.,"bite":-23.,"hiss":-23.,"impact":-13.,"metal_impact":-18.,"arrow_impact":-15.,"spell_impact":-21.,"slime":-24.,"block":-18.,"death":-24.,"creak":-34.,"glass":-35.}
var random := RandomNumberGenerator.new()
var streams: Dictionary={}
var last_index: Dictionary={}
var last_time: Dictionary={}
var voices: Array[AudioStreamPlayer]=[]
var ambient: Array[AudioStreamPlayer]=[]
var next_foley:=12.0
var ambience_enabled:=false
var ducked:=false
var events_played: Dictionary={}

func _ready() -> void:
	random.randomize()
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://Game/Sounds/BoardPack/events.json"))
	for event in manifest:
		streams[event]=[]
		for path in manifest[event]:streams[event].append(load(path))
	for i in range(14):
		var voice:=AudioStreamPlayer.new();add_child(voice);voices.append(voice)
	get_tree().node_added.connect(_node_added)
	for node in get_tree().root.get_children():_bind_tree(node)

func _bind_tree(node: Node) -> void:
	_node_added(node)
	for child in node.get_children():_bind_tree(child)

func _node_added(node: Node) -> void:
	if node is BaseButton:bind_button.call_deferred(node)

func bind_button(node) -> void:
	if not is_instance_valid(node) or node.has_meta("board_audio"):return
	# Cards have their own draw/drag sounds; avoid a second UI click layer.
	if node.get_script()!=null and node.get_script().resource_path=="res://Game/Cards/card.gd":return
	node.set_meta("board_audio",true)
	node.pressed.connect(func():play(&"click"))

func play(event: StringName, db_offset: float = 0.0) -> void:
	if not streams.has(String(event)):return
	var now:=Time.get_ticks_msec()
	var cooldown:int=180 if event in [&"hover",&"draw",&"heal"] else 55
	if now-int(last_time.get(event,-10000))<cooldown:return
	var voice:AudioStreamPlayer=null
	for candidate in voices:
		if not candidate.playing:voice=candidate;break
	if voice==null:return
	var bank:Array=streams[String(event)]
	var index:int=random.randi_range(0,bank.size()-1)
	if bank.size()>1 and index==int(last_index.get(event,-1)):index=(index+1)%bank.size()
	last_index[event]=index;last_time[event]=now
	voice.stream=bank[index]
	voice.volume_db=float(LEVELS.get(String(event),-22.))+db_offset
	var musical:bool=event in [&"turn",&"victory",&"defeat",&"heal",&"buff"]
	voice.pitch_scale=random.randf_range(.99,1.01) if musical else random.randf_range(.94,1.06)
	voice.play()
	events_played[event]=int(events_played.get(event,0))+1

func set_ambience(water: bool) -> void:
	for voice in ambient:voice.queue_free()
	ambient.clear();ambience_enabled=true
	for event in (["wind_loop","water_loop"] if water else ["wind_loop"]):
		var voice:=AudioStreamPlayer.new()
		voice.stream=streams[event][0].duplicate()
		if voice.stream is AudioStreamWAV:
			voice.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			voice.stream.loop_begin=0
			voice.stream.loop_end=int(voice.stream.get_length()*voice.stream.mix_rate)
		voice.volume_db=-38. if event=="wind_loop" else -29.
		voice.set_meta("base_db",voice.volume_db)
		add_child(voice);ambient.append(voice);voice.play()

func set_ducked(value: bool) -> void:
	ducked=value
	for voice in ambient:voice.volume_db=float(voice.get_meta("base_db"))+(-7. if value else 0.)

func _process(delta: float) -> void:
	if not ambience_enabled:return
	next_foley-=delta
	if next_foley<=0.:
		next_foley=random.randf_range(12.,24.)
		if not ducked:play(&"creak" if random.randf()<.4 else &"glass")
