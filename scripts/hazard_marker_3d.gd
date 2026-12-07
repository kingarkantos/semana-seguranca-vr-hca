class_name HazardMarker3D
extends Node3D


static func create_found_marker(title_text: String, index_num: int) -> Node3D:
	var root := Node3D.new()

	# Anel externo verde vibrante (Torus achatado / anel duplo de alta visibilidade)
	var outer_ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.52
	torus.outer_radius = 0.66
	torus.rings = 36
	torus.ring_segments = 16
	outer_ring.mesh = torus
	outer_ring.rotation_degrees.x = 90.0

	var mat_green := StandardMaterial3D.new()
	mat_green.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_green.albedo_color = Color("#22C55E")
	mat_green.no_depth_test = true
	mat_green.render_priority = 4
	outer_ring.material_override = mat_green
	root.add_child(outer_ring)

	# Borda branca interna para contraste sobre qualquer fundo da foto
	var inner_ring := MeshInstance3D.new()
	var torus_in := TorusMesh.new()
	torus_in.inner_radius = 0.45
	torus_in.outer_radius = 0.52
	torus_in.rings = 36
	torus_in.ring_segments = 12
	inner_ring.mesh = torus_in
	inner_ring.rotation_degrees.x = 90.0

	var mat_white := StandardMaterial3D.new()
	mat_white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_white.albedo_color = Color.WHITE
	mat_white.no_depth_test = true
	mat_white.render_priority = 5
	inner_ring.material_override = mat_white
	root.add_child(inner_ring)

	# Placa superior com selo verde escuro e texto branco nitido
	var badge_bg := MeshInstance3D.new()
	var quad := QuadMesh.new()
	var badge_w := clampf(0.9 + float(title_text.length()) * 0.068, 1.6, 3.2)
	quad.size = Vector2(badge_w, 0.42)
	badge_bg.mesh = quad
	badge_bg.position = Vector3(0.0, 0.92, 0.0)

	var mat_bg := StandardMaterial3D.new()
	mat_bg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_bg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_bg.albedo_color = Color(0.024, 0.306, 0.118, 0.94)
	mat_bg.no_depth_test = true
	mat_bg.render_priority = 5
	badge_bg.material_override = mat_bg
	root.add_child(badge_bg)

	var label := Label3D.new()
	label.text = "✔ #%d  %s" % [index_num, title_text]
	label.font_size = 44
	label.pixel_size = 0.0032
	label.modulate = Color.WHITE
	label.outline_modulate = Color("#042F11")
	label.outline_size = 10
	label.no_depth_test = true
	label.render_priority = 6
	label.position = Vector3(0.0, 0.92, 0.01)
	root.add_child(label)

	return root


static func create_miss_marker() -> Node3D:
	var root := Node3D.new()
	var label := Label3D.new()
	label.text = "✕"
	label.font_size = 76
	label.pixel_size = 0.0045
	label.modulate = Color("#F59E0B")
	label.outline_modulate = Color(0.15, 0.05, 0.0, 0.95)
	label.outline_size = 14
	label.no_depth_test = true
	label.render_priority = 6
	root.add_child(label)
	return root
