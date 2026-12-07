class_name VRButton3D
extends Node3D

const SHADER_CARD := preload("res://shaders/ui_card.gdshader")

var btn_id: String = ""
var btn_size := Vector2(0.52, 0.14)
var on_activate: Callable

var card_mesh: MeshInstance3D
var card_mat: ShaderMaterial
var label_node: Label3D
var sub_label_node: Label3D

var col_normal := Color("#14833B")
var col_hover := Color("#22C55E")
var col_border_normal := Color("#064E1E")
var col_border_hover := Color("#FFFFFF")
var text_normal := Color.WHITE

var _hovered := false
var _base_z := 0.0


static func create_card_panel(size: Vector2, bg: Color, border: Color, radius: float = 0.035, border_w: float = 0.007, priority: int = 1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q

	var mat := ShaderMaterial.new()
	mat.shader = SHADER_CARD
	mat.render_priority = priority
	mat.set_shader_parameter("bg_color", bg)
	mat.set_shader_parameter("border_color", border)
	mat.set_shader_parameter("rect_size", size)
	mat.set_shader_parameter("corner_radius", radius)
	mat.set_shader_parameter("border_width", border_w)
	mi.material_override = mat
	return mi


func setup(p_id: String, p_text: String, p_size: Vector2, is_primary: bool, callback: Callable, p_subtext: String = "") -> void:
	btn_id = p_id
	btn_size = p_size
	on_activate = callback

	if is_primary:
		col_normal = Color("#14833B")
		col_hover = Color("#22C55E")
		col_border_normal = Color("#064E1E")
		col_border_hover = Color.WHITE
		text_normal = Color.WHITE
	else:
		col_normal = Color("#F2FBF5")
		col_hover = Color("#DCFCE7")
		col_border_normal = Color("#14833B")
		col_border_hover = Color("#22C55E")
		text_normal = Color("#064E1E")

	card_mesh = create_card_panel(btn_size, col_normal, col_border_normal, 0.028, 0.006, 3)
	card_mat = card_mesh.material_override as ShaderMaterial
	add_child(card_mesh)

	label_node = Label3D.new()
	label_node.text = p_text
	label_node.font_size = 38 if is_primary else 32
	label_node.pixel_size = 0.0011
	label_node.modulate = text_normal
	label_node.outline_size = 6 if is_primary else 0
	label_node.outline_modulate = Color("#042F11")
	label_node.render_priority = 4
	label_node.position = Vector3(0.0, 0.018 if p_subtext != "" else 0.0, 0.004)
	add_child(label_node)

	if p_subtext != "":
		sub_label_node = Label3D.new()
		sub_label_node.text = p_subtext
		sub_label_node.font_size = 24
		sub_label_node.pixel_size = 0.0010
		sub_label_node.modulate = Color(0.9, 1.0, 0.92, 0.95) if is_primary else Color("#14833B")
		sub_label_node.outline_size = 0
		sub_label_node.render_priority = 4
		sub_label_node.position = Vector3(0.0, -0.028, 0.004)
		add_child(sub_label_node)


func set_hovered(h: bool) -> void:
	if _hovered == h:
		return
	_hovered = h
	if card_mat:
		card_mat.set_shader_parameter("bg_color", col_hover if h else col_normal)
		card_mat.set_shader_parameter("border_color", col_border_hover if h else col_border_normal)
	scale = Vector3.ONE * (1.045 if h else 1.0)
	position.z = _base_z + (0.022 if h else 0.0)


func set_base_pos(pos: Vector3) -> void:
	position = pos
	_base_z = pos.z


# Intersecao raio-plano local 100% matematica (independe de PhysicsServer3D!)
# Retorna a distancia t > 0 se o raio atingir o retangulo do botao, ou -1.0 caso contrario.
func intersect_ray(ray_origin_world: Vector3, ray_dir_world: Vector3) -> float:
	if not is_visible_in_tree():
		return -1.0
	var inv_xf := global_transform.affine_inverse()
	var local_orig := inv_xf * ray_origin_world
	var local_dir := (inv_xf.basis * ray_dir_world).normalized()
	if absf(local_dir.z) < 0.0005:
		return -1.0
	var t_local := -local_orig.z / local_dir.z
	if t_local <= 0.02 or t_local > 10.0:
		return -1.0
	var hit_pt := local_orig + local_dir * t_local
	# Margem generosa de +1.5cm nas bordas para clique super confortavel no oculos
	if absf(hit_pt.x) <= (btn_size.x * 0.5 + 0.015) and absf(hit_pt.y) <= (btn_size.y * 0.5 + 0.015):
		var world_hit := global_transform * hit_pt
		return ray_origin_world.distance_to(world_hit)
	return -1.0


func trigger() -> void:
	if on_activate.is_valid():
		on_activate.call()
