extends Control
class_name LoadingScreen
# Initial met1n2 x alone leveling loading screen with ComfyUI artwork,
# animated System progress bar, threaded scene preloading, and control tips.

const TARGET_SCENE_DEFAULT := "res://scenes/VerticalSlice.tscn"
const SPLASH_PATH := "res://assets/ui/loading_splash_aetheria.png"
const FALLBACK_SPLASH_PATH := "res://assets/ui/login_splash_aetheria.png"

const TIPS: Array[String] = [
	"Muovi il personaggio con W, A, S, D o le Freccette. Ruota la visuale con Q / E o il tasto centrale del mouse.",
	"Usa i tasti 1-4 per le Skill d'attacco e F1-F4 per Pozioni, Oggetti rapidi o Skill Buff attivabili.",
	"Distruggi i Monoliti dell'Aether per far emergere ondate di guardiani e ottenere bottino raro!",
	"Potenzia le tue armi dal Fabbro del Villaggio fino a +7 (Ciano), +8 (Viola Monarca) e +9 (Oro Drago).",
	"Premi TAB per cambiare bersaglio rapidamente e Z per raccogliere il bottino caduto a terra."
]

static var next_scene_path: String = TARGET_SCENE_DEFAULT

var _progress_bar: ProgressBar = null
var _pct_lbl: Label = null
var _status_lbl: Label = null
var _tip_lbl: Label = null
var _display_pct: float = 0.0
var _target_pct: float = 15.0
var _min_display_timer: float = 0.95
var _scene_ready: bool = false
var _started_threaded: bool = false

func _ready() -> void:
	name = "LoadingScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	var target := next_scene_path if next_scene_path != "" else TARGET_SCENE_DEFAULT
	if ResourceLoader.exists(target):
		var err := ResourceLoader.load_threaded_request(target)
		_started_threaded = (err == OK)

func _build_ui() -> void:
	# Base dark backdrop + optional ComfyUI splash artwork
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.025, 0.055, 1.0)
	var gate_shader := load("res://assets/shaders/solo_gate_bg.gdshader") as Shader
	if gate_shader:
		var smat := ShaderMaterial.new()
		smat.shader = gate_shader
		bg.material = smat
	add_child(bg)

	var splash_tex := ProceduralTerrain.load_texture_safe(SPLASH_PATH)
	if not splash_tex:
		splash_tex = ProceduralTerrain.load_texture_safe(FALLBACK_SPLASH_PATH)
	if splash_tex:
		var art := TextureRect.new()
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.texture = splash_tex
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.modulate = Color(0.78, 0.84, 0.96, 0.82)
		add_child(art)

		var dark_grad := ColorRect.new()
		dark_grad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dark_grad.color = Color(0.02, 0.03, 0.07, 0.42)
		add_child(dark_grad)

	# Top title banner
	var top_box := VBoxContainer.new()
	top_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_box.offset_top = 34.0
	top_box.offset_bottom = 128.0
	top_box.add_theme_constant_override("separation", 6)
	add_child(top_box)

	var sys_lbl := Label.new()
	sys_lbl.text = "[ SYSTEM · APERTURA PORTALE AETHERIA ]"
	sys_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MetinUITheme.style_label_shadow(sys_lbl, MetinUITheme.COL_SYSTEM_CYAN, 12, 3)
	top_box.add_child(sys_lbl)

	var title := Label.new()
	title.text = "AETHERIA: GUERRA DEI TRE REGNI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MetinUITheme.style_label_shadow(title, MetinUITheme.COL_GOLD, 30, 5)
	top_box.add_child(title)

	# Bottom System loading card
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 96.0
	panel.offset_right = -96.0
	panel.offset_top = -148.0
	panel.offset_bottom = -28.0
	panel.add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_SYSTEM_CYAN, MetinUITheme.COL_OBSIDIAN, 8))
	add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	var row := HBoxContainer.new()
	vb.add_child(row)

	_status_lbl = Label.new()
	_status_lbl.text = "Sincronizzazione mappa, shader PBR e Monoliti dell'Aether..."
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MetinUITheme.style_label_shadow(_status_lbl, MetinUITheme.COL_TEXT_IVORY, 12, 3)
	row.add_child(_status_lbl)

	_pct_lbl = Label.new()
	_pct_lbl.text = "0%"
	MetinUITheme.style_label_shadow(_pct_lbl, MetinUITheme.COL_SYSTEM_CYAN, 13, 3)
	row.add_child(_pct_lbl)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(0.0, 18.0)
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	MetinUITheme.style_progress_bar(_progress_bar, MetinUITheme.COL_SYSTEM_CYAN, Color(0.02, 0.04, 0.08, 0.95), MetinUITheme.COL_GOLD)
	vb.add_child(_progress_bar)

	_tip_lbl = Label.new()
	var idx := randi() % TIPS.size()
	_tip_lbl.text = "SUGGERIMENTO: %s" % TIPS[idx]
	_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MetinUITheme.style_label_shadow(_tip_lbl, MetinUITheme.COL_GOLD, 12, 2)
	vb.add_child(_tip_lbl)

func _process(delta: float) -> void:
	_min_display_timer = maxf(0.0, _min_display_timer - delta)
	var target := next_scene_path if next_scene_path != "" else TARGET_SCENE_DEFAULT

	if _started_threaded:
		var prog: Array = []
		var st := ResourceLoader.load_threaded_get_status(target, prog)
		if prog.size() > 0:
			_target_pct = maxf(_target_pct, float(prog[0]) * 100.0)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_target_pct = 100.0
			_scene_ready = true
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_target_pct = 100.0
			_scene_ready = true
	else:
		_target_pct = 100.0
		_scene_ready = true

	_display_pct = lerpf(_display_pct, _target_pct, clampf(delta * 6.0, 0.0, 1.0))
	if _scene_ready and _min_display_timer <= 0.0 and _display_pct >= 96.0:
		_display_pct = 100.0
		_progress_bar.value = 100.0
		_pct_lbl.text = "100%"
		set_process(false)
		if _started_threaded:
			var packed := ResourceLoader.load_threaded_get(target) as PackedScene
			if packed:
				get_tree().change_scene_to_packed(packed)
				return
		get_tree().change_scene_to_file(target)
		return

	_progress_bar.value = _display_pct
	_pct_lbl.text = "%d%%" % int(round(_display_pct))
