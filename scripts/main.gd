extends Node3D

enum GameState {
	MENU,
	BRIEFING,
	PLAYING,
	RESULT
}

const PANORAMA_RADIUS := 26.0
const MARKER_RADIUS := 12.5
const SHADER_PANORAMA := preload("res://shaders/panorama_360.gdshader")
const TEX_LOGO := preload("res://assets/ui/logo_banner.png")
const TEX_HOME := preload("res://assets/panoramas/home_360.jpg")
const TEX_TRAFFIC := preload("res://assets/panoramas/traffic_360.jpg")

const SFX_CLICK := preload("res://assets/audio/click_001.wav")
const SFX_HIT := preload("res://assets/audio/confirmation_001.wav")
const SFX_WIN := preload("res://assets/audio/confirmation_002.wav")
const SFX_MISS := preload("res://assets/audio/error_006.wav")
const SFX_TICK := preload("res://assets/audio/tick_001.wav")
const SFX_START := preload("res://assets/audio/maximize_006.wav")

@onready var xr_origin: XROrigin3D = $XROrigin3D
@onready var xr_camera: XRCamera3D = $XROrigin3D/XRCamera3D
@onready var left_controller: XRController3D = $XROrigin3D/LeftController
@onready var right_controller: XRController3D = $XROrigin3D/RightController

var xr_interface: XRInterface
var is_vr_active := false

var panorama_mesh: MeshInstance3D
var panorama_mat: ShaderMaterial
var markers_container: Node3D
var fireworks_container: Node3D
var props_container: Node3D
var base_platform: Node3D
var home_props: Node3D
var traffic_props: Node3D

var main_panel_root: Node3D
var hud_panel_root: Node3D
var main_ui: Dictionary = {}
var hud_ui: Dictionary = {}
var all_buttons: Array[VRButton3D] = []
var hovered_button: VRButton3D = null

var sfx_player: AudioStreamPlayer
var tick_player: AudioStreamPlayer

# Visuais e estado dos ponteiros VR (controles + hand aim + gaze fallback)
var pointers: Dictionary = {}
var active_pointer_key := "right"
var gaze_reticle: MeshInstance3D
var gaze_dwell_timer := 0.0
var gaze_target_btn: VRButton3D = null

# Configuracao e progresso do jogo
var config_data: Dictionary = {}
var scenarios_by_id: Dictionary = {}
var best_scores: Dictionary = { "home": 0, "traffic": 0 }

var state: GameState = GameState.MENU
var current_scenario_id := "home"
var target_errors := 7
var round_duration := 60.0
var points_per_error := 100
var bonus_per_sec := 5

var time_left := 60.0
var last_whole_second := 60
var play_grace_timer := 0.0
var win_delay_timer := -1.0
var miss_cooldown := 0.0
var initial_align_frames := 0
var initial_align_done := false

var found_hazard_ids: Array[String] = []
var found_hazard_titles: Array[String] = []
var hud_yaw := 0.0

# Fallback Desktop (mouse)
var desktop_yaw := 0.0
var desktop_pitch := 0.0
var desktop_mouse_pos := Vector2(800, 450)


func _ready() -> void:
	_load_scenarios_json()
	_setup_audio()
	_setup_panorama_and_props()
	_setup_pointers()
	_setup_ui_3d()
	_setup_xr()

	_apply_scenario_visuals("home", 0.92)
	_enter_state(GameState.MENU)


func _load_scenarios_json() -> void:
	var txt := FileAccess.get_file_as_string("res://data/scenarios.json")
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) == TYPE_DICTIONARY:
		config_data = parsed
		target_errors = int(config_data.get("target_errors_per_round", 7))
		round_duration = float(config_data.get("round_duration_seconds", 60.0))
		points_per_error = int(config_data.get("points_per_error", 100))
		bonus_per_sec = int(config_data.get("time_bonus_per_second", 5))
		for sc: Dictionary in config_data.get("scenarios", []):
			scenarios_by_id[str(sc["id"])] = sc


func _setup_audio() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -1.5
	add_child(sfx_player)

	tick_player = AudioStreamPlayer.new()
	tick_player.volume_db = -5.0
	add_child(tick_player)


func _play_sfx(stream: AudioStream) -> void:
	if sfx_player and stream:
		sfx_player.stream = stream
		sfx_player.play()


func _setup_panorama_and_props() -> void:
	panorama_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = PANORAMA_RADIUS
	sphere.height = PANORAMA_RADIUS * 2.0
	sphere.radial_segments = 128
	sphere.rings = 96
	panorama_mesh.mesh = sphere

	panorama_mat = ShaderMaterial.new()
	panorama_mat.shader = SHADER_PANORAMA
	panorama_mat.set_shader_parameter("panorama_tex", TEX_HOME)
	panorama_mat.set_shader_parameter("brightness", 0.95)
	panorama_mesh.material_override = panorama_mat
	add_child(panorama_mesh)

	markers_container = Node3D.new()
	add_child(markers_container)

	fireworks_container = Node3D.new()
	add_child(fireworks_container)

	props_container = Node3D.new()
	add_child(props_container)

	base_platform = SpatialProps3D.build_base_platform()
	props_container.add_child(base_platform)

	home_props = SpatialProps3D.build_home_props()
	props_container.add_child(home_props)

	traffic_props = SpatialProps3D.build_traffic_props()
	traffic_props.visible = false
	props_container.add_child(traffic_props)


func _apply_scenario_visuals(scenario_id: String, brightness_val: float) -> void:
	var tex: Texture2D = TEX_TRAFFIC if scenario_id == "traffic" else TEX_HOME
	panorama_mat.set_shader_parameter("panorama_tex", tex)
	panorama_mat.set_shader_parameter("brightness", brightness_val)
	home_props.visible = (scenario_id == "home")
	traffic_props.visible = (scenario_id == "traffic")


func _setup_pointers() -> void:
	pointers["left"] = _build_pointer_visuals(left_controller, true)
	pointers["right"] = _build_pointer_visuals(right_controller, true)

	for p_key: String in pointers.keys():
		var ctrl: XRController3D = pointers[p_key]["node"]
		ctrl.button_pressed.connect(_on_xr_button_pressed.bind(p_key))

	gaze_reticle = MeshInstance3D.new()
	var gs := SphereMesh.new()
	gs.radius = 0.015
	gs.height = 0.030
	gaze_reticle.mesh = gs
	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.albedo_color = Color("#22C55E")
	gmat.no_depth_test = true
	gmat.render_priority = 15
	gaze_reticle.material_override = gmat
	gaze_reticle.position = Vector3(0, 0, -2.2)
	gaze_reticle.visible = false
	xr_camera.add_child(gaze_reticle)


func _build_pointer_visuals(ctrl: XRController3D, show_handle: bool) -> Dictionary:
	if show_handle:
		var body := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.014
		cyl.bottom_radius = 0.020
		cyl.height = 0.11
		body.mesh = cyl
		body.rotation_degrees.x = 90.0
		body.position = Vector3(0, -0.008, 0.045)
		var hm := StandardMaterial3D.new()
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.albedo_color = Color("#064E1E")
		body.material_override = hm
		ctrl.add_child(body)

		var ring_tip := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.016
		sp.height = 0.032
		ring_tip.mesh = sp
		var tm := StandardMaterial3D.new()
		tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tm.albedo_color = Color("#22C55E")
		ring_tip.material_override = tm
		ctrl.add_child(ring_tip)

	var beam := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.0020
	bcyl.bottom_radius = 0.0032
	bcyl.height = 3.0
	beam.mesh = bcyl
	beam.rotation_degrees.x = 90.0
	beam.position = Vector3(0, 0, -1.5)

	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(0.13, 0.90, 0.42, 0.95)
	bmat.no_depth_test = true
	bmat.render_priority = 20
	beam.material_override = bmat
	ctrl.add_child(beam)

	var dot := MeshInstance3D.new()
	var dsp := SphereMesh.new()
	dsp.radius = 0.020
	dsp.height = 0.040
	dot.mesh = dsp
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.albedo_color = Color.WHITE
	dmat.no_depth_test = true
	dmat.render_priority = 14
	dot.material_override = dmat
	dot.position = Vector3(0, 0, -3.0)
	ctrl.add_child(dot)

	return {
		"node": ctrl,
		"beam": beam,
		"beam_cyl": bcyl,
		"beam_mat": bmat,
		"dot": dot,
		"analog_down": false,
		"last_pos": Vector3.ZERO
	}


func _setup_ui_3d() -> void:
	var cbs := {
		"select_home": func(): _on_select_scenario("home"),
		"select_traffic": func(): _on_select_scenario("traffic"),
		"back_menu": _on_back_to_menu,
		"start_game": _on_start_challenge
	}

	main_ui = VRUIBuilder.build_main_panel_3d(self, TEX_LOGO, cbs)
	main_panel_root = main_ui["root"] as Node3D
	for b: VRButton3D in main_ui["buttons"]:
		all_buttons.append(b)

	hud_ui = VRUIBuilder.build_top_hud_3d(self, cbs)
	hud_panel_root = hud_ui["root"] as Node3D
	for b: VRButton3D in hud_ui["buttons"]:
		all_buttons.append(b)


func _setup_xr() -> void:
	xr_interface = XRServer.find_interface("OpenXR")
	if xr_interface != null:
		if not xr_interface.is_initialized():
			xr_interface.initialize()
		if xr_interface.is_initialized():
			is_vr_active = true
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			get_viewport().use_xr = true
			if xr_interface is OpenXRInterface:
				var oxr := xr_interface as OpenXRInterface
				var rates := oxr.get_available_display_refresh_rates()
				if rates.has(90.0):
					oxr.set_display_refresh_rate(90.0)
				oxr.pose_recentered.connect(_on_pose_recentered)
				oxr.session_begun.connect(func(): _align_main_panel_to_camera())
			print("Semana da Seguranca VR 6K: OpenXR ativo!")
			return

	print("Modo Desktop ativo.")
	xr_camera.position = Vector3(0.0, 1.6, 0.0)


func _on_pose_recentered() -> void:
	XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)
	_align_main_panel_to_camera()


func _get_camera_flat_yaw() -> float:
	var fwd := -xr_camera.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		return 0.0
	fwd = fwd.normalized()
	return atan2(fwd.x, -fwd.z)


func _align_main_panel_to_camera() -> void:
	var cam_pos := xr_camera.global_position
	var yaw := _get_camera_flat_yaw()
	var dir := Vector3(sin(yaw), 0.0, -cos(yaw))
	var panel_pos := cam_pos + dir * 2.50 + Vector3(0.0, -0.03, 0.0)
	main_panel_root.global_position = panel_pos
	main_panel_root.look_at(Vector3(cam_pos.x, panel_pos.y, cam_pos.z), Vector3.UP, true)
	hud_yaw = yaw


func _update_top_hud_transform(delta: float) -> void:
	if not hud_panel_root.visible:
		return
	var cam_pos := xr_camera.global_position
	var cam_yaw := _get_camera_flat_yaw()
	var diff := wrapf(cam_yaw - hud_yaw, -PI, PI)
	if absf(diff) > deg_to_rad(16.0):
		hud_yaw = lerp_angle(hud_yaw, cam_yaw, clampf(delta * 5.0, 0.0, 1.0))
	else:
		hud_yaw = lerp_angle(hud_yaw, cam_yaw, clampf(delta * 1.2, 0.0, 1.0))

	var pitch := deg_to_rad(22.0)
	var dist := 2.35
	var offset := Vector3(
		cos(pitch) * sin(hud_yaw) * dist,
		sin(pitch) * dist,
		-cos(pitch) * cos(hud_yaw) * dist
	)
	hud_panel_root.global_position = cam_pos + offset
	hud_panel_root.look_at(cam_pos, Vector3.UP, true)


func _enter_state(new_state: GameState) -> void:
	state = new_state
	if hovered_button != null:
		hovered_button.set_hovered(false)
		hovered_button = null
	gaze_dwell_timer = 0.0
	gaze_target_btn = null

	match state:
		GameState.MENU:
			_clear_markers()
			_clear_fireworks()
			_refresh_menu_records()
			main_panel_root.visible = true
			(main_ui["menu_view"] as Node3D).visible = true
			(main_ui["briefing_view"] as Node3D).visible = false
			(main_ui["result_view"] as Node3D).visible = false
			hud_panel_root.visible = false
			_apply_scenario_visuals(current_scenario_id, 0.92)
			_align_main_panel_to_camera()

		GameState.BRIEFING:
			_clear_markers()
			_clear_fireworks()
			var sc: Dictionary = scenarios_by_id.get(current_scenario_id, {})
			(main_ui["brief_title"] as Label3D).text = str(sc.get("title", "Segurança"))
			(main_ui["brief_text"] as Label3D).text = str(sc.get("briefing", ""))
			main_panel_root.visible = true
			(main_ui["menu_view"] as Node3D).visible = false
			(main_ui["briefing_view"] as Node3D).visible = true
			(main_ui["result_view"] as Node3D).visible = false
			hud_panel_root.visible = false
			_apply_scenario_visuals(current_scenario_id, 0.96)
			_align_main_panel_to_camera()

		GameState.PLAYING:
			_clear_markers()
			_clear_fireworks()
			markers_container.visible = true
			found_hazard_ids.clear()
			found_hazard_titles.clear()
			time_left = round_duration
			last_whole_second = int(ceil(time_left))
			play_grace_timer = 0.35
			win_delay_timer = -1.0
			miss_cooldown = 0.0

			main_panel_root.visible = false
			hud_panel_root.visible = true
			_set_hud_feedback("Gire em 360° ao redor, aponte o laser para um risco e aperte o gatilho!", false)
			_refresh_hud_counters()
			hud_yaw = _get_camera_flat_yaw()
			_update_top_hud_transform(1.0)
			_apply_scenario_visuals(current_scenario_id, 1.04)

		GameState.RESULT:
			_clear_markers()
			markers_container.visible = false
			main_panel_root.visible = true
			hud_panel_root.visible = false
			(main_ui["menu_view"] as Node3D).visible = false
			(main_ui["briefing_view"] as Node3D).visible = false
			(main_ui["result_view"] as Node3D).visible = true
			_populate_result_screen()
			_apply_scenario_visuals(current_scenario_id, 0.24)
			_align_main_panel_to_camera()
			_spawn_fireworks()


func _refresh_menu_records() -> void:
	var bh := int(best_scores.get("home", 0))
	var bt := int(best_scores.get("traffic", 0))
	(main_ui["lbl_best_home"] as Label3D).text = "⏱ 01:00  |  🎯 7 Erros" + ("  |  🏆 %d pts" % bh if bh > 0 else "")
	(main_ui["lbl_best_traffic"] as Label3D).text = "⏱ 01:00  |  🎯 7 Erros" + ("  |  🏆 %d pts" % bt if bt > 0 else "")


func _on_select_scenario(sc_id: String) -> void:
	_play_sfx(SFX_CLICK)
	current_scenario_id = sc_id
	_enter_state(GameState.BRIEFING)


func _on_back_to_menu() -> void:
	_play_sfx(SFX_CLICK)
	_enter_state(GameState.MENU)


func _on_start_challenge() -> void:
	_play_sfx(SFX_START)
	_enter_state(GameState.PLAYING)


func _refresh_hud_counters() -> void:
	var secs := maxi(0, int(ceil(time_left)))
	var mm := secs / 60
	var ss := secs % 60
	(hud_ui["hud_timer_lbl"] as Label3D).text = "⏱ %02d:%02d" % [mm, ss]

	var tmat := hud_ui["timer_card_mat"] as ShaderMaterial
	if secs <= 10:
		tmat.set_shader_parameter("bg_color", VRUIBuilder.COL_DANGER)
	elif secs <= 20:
		tmat.set_shader_parameter("bg_color", VRUIBuilder.COL_WARN)
	else:
		tmat.set_shader_parameter("bg_color", VRUIBuilder.COL_DARK_GREEN)

	var found_n := mini(found_hazard_ids.size(), target_errors)
	var checks := ""
	for i in range(target_errors):
		checks += "●" if i < found_n else "○"
	(hud_ui["hud_errors_lbl"] as Label3D).text = "ERROS: %d/%d  %s" % [found_n, target_errors, checks]


func _set_hud_feedback(msg: String, is_hit: bool) -> void:
	var lbl := hud_ui["hud_feedback_lbl"] as Label3D
	var fbmat := hud_ui["fb_card_mat"] as ShaderMaterial
	lbl.text = msg
	if is_hit:
		fbmat.set_shader_parameter("bg_color", VRUIBuilder.COL_MAIN_GREEN)
		lbl.modulate = Color.WHITE
	else:
		fbmat.set_shader_parameter("bg_color", VRUIBuilder.COL_PALE_MINT)
		lbl.modulate = VRUIBuilder.COL_DARK_GREEN


func _populate_result_screen() -> void:
	var found_n := mini(found_hazard_ids.size(), target_errors)
	var rem_secs := maxi(0, int(round(time_left))) if found_n >= target_errors else 0
	var base_pts := found_n * points_per_error
	var bonus_pts := rem_secs * bonus_per_sec
	var total_pts := base_pts + bonus_pts

	if total_pts > int(best_scores.get(current_scenario_id, 0)):
		best_scores[current_scenario_id] = total_pts

	var status_lbl := main_ui["res_status_lbl"] as Label3D
	var bmat := main_ui["res_banner_mat"] as ShaderMaterial
	if found_n >= target_errors:
		status_lbl.text = "🏆 PARABÉNS! VOCÊ ENCONTROU OS 7 RISCOS!"
		bmat.set_shader_parameter("bg_color", VRUIBuilder.COL_MAIN_GREEN)
	elif found_n >= 4:
		status_lbl.text = "⏱ TEMPO ESGOTADO! BOM OLHAR DE SEGURANÇA!"
		bmat.set_shader_parameter("bg_color", VRUIBuilder.COL_DARK_GREEN)
	else:
		status_lbl.text = "⏱ TEMPO ESGOTADO! TENTE NOVAMENTE!"
		bmat.set_shader_parameter("bg_color", VRUIBuilder.COL_WARN)

	(main_ui["res_score_lbl"] as Label3D).text = "%d PTS" % total_pts
	(main_ui["res_found_lbl"] as Label3D).text = "%d / %d" % [found_n, target_errors]
	(main_ui["res_time_lbl"] as Label3D).text = "%ds (+%d)" % [rem_secs, bonus_pts]

	var summary_lbl := main_ui["res_summary_lbl"] as Label3D
	if found_hazard_titles.is_empty():
		summary_lbl.text = "Nenhum erro marcado. Gire 360° ao redor e aponte o controle para os riscos!"
	else:
		summary_lbl.text = "Identificados: ✔ " + "  ·  ✔ ".join(found_hazard_titles)


func _clear_markers() -> void:
	for ch in markers_container.get_children():
		ch.queue_free()


func _clear_fireworks() -> void:
	if fireworks_container == null:
		return
	for ch in fireworks_container.get_children():
		ch.queue_free()


func _spawn_fireworks() -> void:
	_clear_fireworks()
	var cam_pos := xr_camera.global_position
	var yaw := _get_camera_flat_yaw()
	var fwd := Vector3(sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, sin(yaw))

	var offsets := [
		fwd * 3.8 + right * -1.8 + Vector3(0, 0.9, 0),
		fwd * 4.2 + right * 1.9 + Vector3(0, 1.1, 0),
		fwd * 4.6 + right * -0.9 + Vector3(0, 1.5, 0),
		fwd * 4.4 + right * 0.8 + Vector3(0, 1.4, 0)
	]
	var colors := [
		Color("#22C55E"),
		Color("#FACC15"),
		Color("#FFFFFF"),
		Color("#4ADE80")
	]

	for i in range(offsets.size()):
		var fw := CPUParticles3D.new()
		fw.position = cam_pos + offsets[i]
		fw.amount = 42
		fw.lifetime = 1.35
		fw.explosiveness = 0.92
		fw.randomness = 0.25
		fw.one_shot = false
		fw.preprocess = float(i) * 0.35

		var sphere := SphereMesh.new()
		sphere.radius = 0.022
		sphere.height = 0.044
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = colors[i % colors.size()]
		mat.emission_enabled = true
		mat.emission = colors[i % colors.size()]
		mat.emission_energy_multiplier = 1.8
		sphere.material = mat
		fw.mesh = sphere

		fw.direction = Vector3(0, 1, 0)
		fw.spread = 180.0
		fw.initial_velocity_min = 1.4
		fw.initial_velocity_max = 2.8
		fw.gravity = Vector3(0, -1.6, 0)
		fw.scale_amount_min = 0.6
		fw.scale_amount_max = 1.4
		fireworks_container.add_child(fw)
		fw.emitting = true


static func angles_to_dir(yaw_deg: float, pitch_deg: float) -> Vector3:
	var y := deg_to_rad(yaw_deg)
	var p := deg_to_rad(pitch_deg)
	return Vector3(cos(p) * sin(y), sin(p), -cos(p) * cos(y)).normalized()


func _process(delta: float) -> void:
	var cam_pos := xr_camera.global_position
	panorama_mesh.global_position = cam_pos
	markers_container.global_position = cam_pos
	props_container.global_position = Vector3(cam_pos.x, maxf(0.0, cam_pos.y - 1.55), cam_pos.z)

	if is_vr_active and not initial_align_done:
		initial_align_frames += 1
		if initial_align_frames == 10:
			initial_align_done = true
			_align_main_panel_to_camera()

	# Se no Menu/Briefing/Resultado o jogador girar mais de 65 graus para longe do painel, traz suavemente!
	if state != GameState.PLAYING and main_panel_root.visible:
		var to_panel := main_panel_root.global_position - cam_pos
		to_panel.y = 0.0
		if to_panel.length_squared() > 0.01:
			var panel_yaw := atan2(to_panel.x, -to_panel.z)
			var cam_yaw := _get_camera_flat_yaw()
			if absf(wrapf(cam_yaw - panel_yaw, -PI, PI)) > deg_to_rad(68.0):
				_align_main_panel_to_camera()

	if miss_cooldown > 0.0:
		miss_cooldown -= delta

	if state == GameState.PLAYING:
		_update_top_hud_transform(delta)
		if play_grace_timer > 0.0:
			play_grace_timer -= delta

		if win_delay_timer >= 0.0:
			win_delay_timer -= delta
			if win_delay_timer <= 0.0:
				win_delay_timer = -1.0
				_play_sfx(SFX_WIN)
				_enter_state(GameState.RESULT)
		else:
			time_left = maxf(0.0, time_left - delta)
			var cur_whole := int(ceil(time_left))
			if cur_whole != last_whole_second:
				last_whole_second = cur_whole
				_refresh_hud_counters()
				if cur_whole > 0 and cur_whole <= 10:
					tick_player.stream = SFX_TICK
					tick_player.play()
			if time_left <= 0.0:
				_play_sfx(SFX_WIN)
				_enter_state(GameState.RESULT)

	if is_vr_active:
		_process_vr_input(delta)
	else:
		_process_desktop_input()


func _on_xr_button_pressed(action_name: String, p_key: String) -> void:
	if action_name == "menu_button":
		if state != GameState.MENU:
			_on_back_to_menu()
		return

	var click_actions := ["trigger_click", "ax_button", "by_button", "primary_click", "secondary_click", "select_button", "grip_click"]
	if click_actions.has(action_name):
		var d: Dictionary = pointers[p_key]
		var ctrl: XRController3D = d["node"]
		active_pointer_key = p_key
		d["analog_down"] = true
		var orig := ctrl.global_position
		var dir := -ctrl.global_transform.basis.z.normalized()
		print("VR CLICK button_pressed=", action_name, " hand=", p_key)
		_execute_click(orig, dir, ctrl)


func _process_vr_input(delta: float) -> void:
	# Ambos os controles ficam SEMPRE visiveis! Nunca ocultamos o apontador.
	for p_key: String in ["right", "left"]:
		var d: Dictionary = pointers[p_key]
		var ctrl: XRController3D = d["node"]
		ctrl.visible = true

		var last_p: Vector3 = d["last_pos"]
		if ctrl.position.distance_squared_to(last_p) > 0.00008:
			active_pointer_key = p_key
		d["last_pos"] = ctrl.position

		var trig_val := maxf(ctrl.get_float("trigger"), ctrl.get_float("grip") * 0.85)
		var was_down := bool(d["analog_down"])
		if trig_val > 0.40 and not was_down:
			d["analog_down"] = true
			active_pointer_key = p_key
			print("VR CLICK analog trigger=", trig_val, " hand=", p_key)
			_execute_click(ctrl.global_position, -ctrl.global_transform.basis.z.normalized(), ctrl)
		elif trig_val < 0.20 and was_down and not ctrl.is_button_pressed("trigger_click"):
			d["analog_down"] = false

	for p_key: String in ["right", "left"]:
		var d: Dictionary = pointers[p_key]
		var ctrl: XRController3D = d["node"]
		var is_act := (p_key == active_pointer_key)
		var bmat: StandardMaterial3D = d["beam_mat"]
		var dot: MeshInstance3D = d["dot"]

		if not is_act:
			bmat.albedo_color = Color(0.13, 0.85, 0.38, 0.32)
			dot.visible = false
			(d["beam_cyl"] as CylinderMesh).height = 2.0
			(d["beam"] as MeshInstance3D).position.z = -1.0
			continue

		bmat.albedo_color = Color(0.13, 0.94, 0.44, 0.95)
		dot.visible = true
		var orig := ctrl.global_position
		var dir := -ctrl.global_transform.basis.z.normalized()
		var dist := _update_hover_ray(orig, dir, ctrl)
		(d["beam_cyl"] as CylinderMesh).height = dist
		(d["beam"] as MeshInstance3D).position.z = -dist * 0.5
		dot.position = Vector3(0.0, 0.0, -dist)
		dot.scale = Vector3.ONE * clampf(dist / 3.0, 0.75, 2.0)


func _find_hit_button(ray_origin: Vector3, ray_dir: Vector3) -> Dictionary:
	var best_btn: VRButton3D = null
	var best_dist := 999.0
	for b: VRButton3D in all_buttons:
		var d := b.intersect_ray(ray_origin, ray_dir)
		if d > 0.0 and d < best_dist:
			best_dist = d
			best_btn = b
	return { "button": best_btn, "dist": best_dist }


func _update_hover_ray(ray_origin: Vector3, ray_dir: Vector3, haptic_ctrl: XRController3D) -> float:
	var hit := _find_hit_button(ray_origin, ray_dir)
	var btn: VRButton3D = hit["button"]
	if btn != null:
		if hovered_button != btn:
			if hovered_button != null:
				hovered_button.set_hovered(false)
			hovered_button = btn
			hovered_button.set_hovered(true)
			if haptic_ctrl:
				haptic_ctrl.trigger_haptic_pulse("haptic", 90.0, 0.18, 0.025, 0.0)
		return float(hit["dist"])

	if hovered_button != null:
		hovered_button.set_hovered(false)
		hovered_button = null

	return 6.0 if state == GameState.PLAYING else 3.2


func _execute_click(ray_origin: Vector3, ray_dir: Vector3, haptic_ctrl: XRController3D) -> void:
	var hit := _find_hit_button(ray_origin, ray_dir)
	var btn: VRButton3D = hit["button"]
	if btn != null:
		print("VR HIT BUTTON: ", btn.btn_id)
		if haptic_ctrl:
			haptic_ctrl.trigger_haptic_pulse("haptic", 120.0, 0.45, 0.05, 0.0)
		btn.trigger()
		return

	if state == GameState.PLAYING and win_delay_timer < 0.0 and play_grace_timer <= 0.0:
		_evaluate_panorama_shot(ray_origin, ray_dir, haptic_ctrl)


func _evaluate_panorama_shot(ray_origin: Vector3, ray_dir: Vector3, haptic_ctrl: XRController3D) -> void:
	var cam_pos := xr_camera.global_position
	var rel_orig := ray_origin - cam_pos
	var d := ray_dir.normalized()
	var b := rel_orig.dot(d)
	var c := rel_orig.dot(rel_orig) - (PANORAMA_RADIUS * PANORAMA_RADIUS)
	var disc := maxf(0.0, b * b - c)
	var t := -b + sqrt(disc)
	var shot_dir := (rel_orig + d * t).normalized()

	var sc: Dictionary = scenarios_by_id.get(current_scenario_id, {})
	var hazards: Array = sc.get("hazards", [])

	var matched_hazard: Dictionary = {}
	var best_angle := 999.0

	for hz: Dictionary in hazards:
		var tgs: Array = hz.get("targets", [])
		for tg: Dictionary in tgs:
			var tg_dir := angles_to_dir(float(tg["yaw"]), float(tg["pitch"]))
			var ang_deg := rad_to_deg(acos(clampf(shot_dir.dot(tg_dir), -1.0, 1.0)))
			var radius_deg := float(tg["radius"]) + 2.0
			if ang_deg <= radius_deg and ang_deg < best_angle:
				best_angle = ang_deg
				matched_hazard = hz

	if not matched_hazard.is_empty():
		var hid := str(matched_hazard["id"])
		if found_hazard_ids.has(hid):
			_set_hud_feedback("Risco já marcado: %s!" % str(matched_hazard["title"]), false)
			_play_sfx(SFX_CLICK)
			return

		found_hazard_ids.append(hid)
		var h_title := str(matched_hazard["title"])
		var h_tip := str(matched_hazard["tip"])
		found_hazard_titles.append(h_title)

		_play_sfx(SFX_HIT)
		if haptic_ctrl:
			haptic_ctrl.trigger_haptic_pulse("haptic", 140.0, 0.80, 0.14, 0.0)

		_spawn_found_marker(
			float(matched_hazard["marker_yaw"]),
			float(matched_hazard["marker_pitch"]),
			h_title,
			found_hazard_ids.size()
		)
		_set_hud_feedback("✔ %s — %s" % [h_title, h_tip], true)
		_refresh_hud_counters()

		if found_hazard_ids.size() >= target_errors:
			win_delay_timer = 1.15
	else:
		if miss_cooldown <= 0.0:
			miss_cooldown = 0.30
			_play_sfx(SFX_MISS)
			if haptic_ctrl:
				haptic_ctrl.trigger_haptic_pulse("haptic", 55.0, 0.30, 0.06, 0.0)
			_spawn_miss_marker(shot_dir)
			_set_hud_feedback("Sem risco nesse ponto. Gire 360° e aponte para uma situação insegura!", false)


func _spawn_found_marker(yaw_deg: float, pitch_deg: float, title_txt: String, idx: int) -> void:
	var dir := angles_to_dir(yaw_deg, pitch_deg)
	var marker := HazardMarker3D.create_found_marker(title_txt, idx)
	markers_container.add_child(marker)
	marker.position = dir * MARKER_RADIUS
	marker.look_at(markers_container.global_position, Vector3.UP, true)
	marker.scale = Vector3.ONE * 0.15
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(marker, "scale", Vector3.ONE, 0.25)


func _spawn_miss_marker(shot_dir: Vector3) -> void:
	var m := HazardMarker3D.create_miss_marker()
	markers_container.add_child(m)
	m.position = shot_dir * MARKER_RADIUS
	m.look_at(markers_container.global_position, Vector3.UP, true)
	var tw := create_tween()
	tw.tween_interval(0.50)
	tw.tween_callback(m.queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if is_vr_active:
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		desktop_mouse_pos = mm.position
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			desktop_yaw -= mm.relative.x * 0.0045
			desktop_pitch = clampf(desktop_pitch - mm.relative.y * 0.0045, deg_to_rad(-75.0), deg_to_rad(75.0))
			xr_camera.rotation = Vector3(desktop_pitch, desktop_yaw, 0.0)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var orig := xr_camera.project_ray_origin(mb.position)
			var dir := xr_camera.project_ray_normal(mb.position)
			_execute_click(orig, dir, null)


func _process_desktop_input() -> void:
	var orig := xr_camera.project_ray_origin(desktop_mouse_pos)
	var dir := xr_camera.project_ray_normal(desktop_mouse_pos)
	_update_hover_ray(orig, dir, null)
