extends Node
## Otomatik yuklenen "Sfx": ses efektleri, donguler (ruzgar, firtina, helikopter) ve iki katmanli muzik.
## Sesler tools/ses_uret.py ile uretilir.

const DIR := "res://sounds/"
const NAMES := ["silah0", "silah1", "silah2", "silah3", "silah4", "silah5", "bos", "patlama", "isabet", "olum",
	"dogus", "hirla", "lazer", "yere_vur", "kral", "yaralan", "adim0", "adim1", "adim2", "inis", "tik", "topla",
	"silah_al", "kontrol", "secim", "kazan", "kaybet", "gok", "doktur", "atil", "buz", "ofke", "hazir", "ofke_bit", "kalkan", "kalkan_kir", "iyiles", "elektrik", "yeti", "robot", "bip"]
const LOOPS := ["ruzgar", "firtina", "heli", "muzik", "gerilim", "ofke_dongu", "yagmur", "cig", "sis"]
const SILENT := -60.0
const MIN_GAP := 35  # ayni ses bu kadar ms icinde ikinci kez calinmaz

var streams := {}
var flat := []
var spatial := []
var flat_i := 0
var spatial_i := 0
var loops := {}
var targets := {}
var last := {}
var doktur_klip := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Efekt", "Muzik"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	# ust uste binen patlamalar bozulmasin
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for n in NAMES:
		streams[n] = load(DIR + n + ".wav")
	# klip varsa Doktur Bocegi onu kullanir, yoksa kendi urettigimiz doktur.wav calar
	doktur_klip = ResourceLoader.exists(DIR + "doktur_klip.mp3")
	if doktur_klip:
		streams["doktur"] = load(DIR + "doktur_klip.mp3")
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "Efekt"
		add_child(p)
		flat.append(p)
	for i in 20:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Efekt"
		p.unit_size = 9.0
		p.max_distance = 80.0
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(p)
		spatial.append(p)
	for n in LOOPS:
		var s: AudioStreamWAV = load(DIR + n + ".wav")
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(round(s.get_length() * s.mix_rate))
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = "Muzik" if n in ["muzik", "gerilim"] else "Efekt"
		p.volume_db = SILENT
		add_child(p)
		loops[n] = p
		targets[n] = SILENT
	# iki muzik katmani ayni anda baslar ki ritim tutsun
	loops.muzik.play()
	loops.gerilim.play()


func _process(delta: float) -> void:
	for n in loops:
		var p: AudioStreamPlayer = loops[n]
		# dogal dongu sesleri duraklatinca kisilir, muzik surer
		var t: float = targets[n]
		if get_tree().paused and p.bus == "Efekt":
			t = SILENT
		p.volume_db = move_toward(p.volume_db, t, delta * (30.0 if t > p.volume_db else 40.0))
		if p.bus == "Efekt":
			if p.volume_db > SILENT and not p.playing:
				p.play()
			elif p.volume_db <= SILENT and p.playing:
				p.stop()


func too_soon(n: String) -> bool:
	var now := Time.get_ticks_msec()
	if now - last.get(n, -1000) < MIN_GAP:
		return true
	last[n] = now
	return false


func play(n: String, db := 0.0, pitch := 1.0, jitter := 0.05) -> void:
	if too_soon(n):
		return
	var p: AudioStreamPlayer = flat[flat_i]
	flat_i = (flat_i + 1) % flat.size()
	p.stream = streams[n]
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(1.0 - jitter, 1.0 + jitter)
	p.play()


func at(n: String, pos: Vector3, db := 0.0, pitch := 1.0, jitter := 0.08) -> void:
	if too_soon(n):
		return
	var p: AudioStreamPlayer3D = spatial[spatial_i]
	spatial_i = (spatial_i + 1) % spatial.size()
	p.global_position = pos
	p.stream = streams[n]
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(1.0 - jitter, 1.0 + jitter)
	p.play()


func loop(n: String, db: float) -> void:
	targets[n] = db


func quiet() -> void:
	for n in loops:
		targets[n] = SILENT


func _exit_tree() -> void:
	for p in flat + spatial + loops.values():
		p.stop()
		p.stream = null
