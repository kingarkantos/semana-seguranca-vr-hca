class_name VRUIBuilder
extends RefCounted

const COL_DARK_GREEN := Color("#064E1E")
const COL_MAIN_GREEN := Color("#14833B")
const COL_HOVER_GREEN := Color("#22C55E")
const COL_LIGHT_BG := Color("#F2FBF5")
const COL_PALE_MINT := Color("#E3F6EA")
const COL_WARN := Color("#D97706")
const COL_DANGER := Color("#DC2626")


static func make_lbl3d(txt: String, font_sz: int, col: Color, pos: Vector3, max_width_px: float = 0.0, px_size: float = 0.0011, priority: int = 3) -> Label3D:
	var l := Label3D.new()
	l.text = txt
	l.font_size = font_sz
	l.pixel_size = px_size
	l.modulate = col
	l.outline_size = 0
	l.render_priority = priority
	l.position = pos
	if max_width_px > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.width = max_width_px
	return l


static func build_main_panel_3d(parent: Node3D, logo_tex: Texture2D, callbacks: Dictionary) -> Dictionary:
	var refs := {}
	var buttons: Array[VRButton3D] = []

	var root := Node3D.new()
	parent.add_child(root)
	refs["root"] = root
	refs["buttons"] = buttons

	# Cartao principal ergonomico: 1.48m x 0.94m (super confortavel a 2.5m de distancia!)
	var bg_card := VRButton3D.create_card_panel(Vector2(1.48, 0.94), Color(1, 1, 1, 0.98), COL_HOVER_GREEN, 0.04, 0.010, 1)
	root.add_child(bg_card)

	# Cabecalho com a Logo Oficial
	if logo_tex != null:
		var logo_sp := Sprite3D.new()
		logo_sp.texture = logo_tex
		logo_sp.pixel_size = 0.00072
		logo_sp.shaded = false
		logo_sp.render_priority = 2
		logo_sp.position = Vector3(0.0, 0.345, 0.004)
		root.add_child(logo_sp)

	var header_line := VRButton3D.create_card_panel(Vector2(1.34, 0.006), COL_MAIN_GREEN, COL_MAIN_GREEN, 0.002, 0.0, 2)
	header_line.position = Vector3(0.0, 0.235, 0.004)
	root.add_child(header_line)

	# =========================================================================
	# 1. TELA INICIAL (ESCOLHA DO CENARIO)
	# =========================================================================
	var menu_view := Node3D.new()
	root.add_child(menu_view)
	refs["menu_view"] = menu_view

	var badge_top := VRButton3D.create_card_panel(Vector2(0.84, 0.052), COL_DARK_GREEN, COL_DARK_GREEN, 0.016, 0.0, 2)
	badge_top.position = Vector3(0.0, 0.182, 0.004)
	menu_view.add_child(badge_top)
	menu_view.add_child(make_lbl3d("JOGO DOS 7 ERROS EM REALIDADE VIRTUAL 360°", 26, Color.WHITE, Vector3(0.0, 0.182, 0.008)))

	menu_view.add_child(make_lbl3d("Aponte o laser verde para escolher o cenário e aperte o gatilho:", 25, Color("#2D4F38"), Vector3(0.0, 0.122, 0.006)))

	# Card Esquerdo: Seguranca no Lar
	var card_home := VRButton3D.create_card_panel(Vector2(0.64, 0.50), COL_LIGHT_BG, COL_MAIN_GREEN, 0.03, 0.005, 2)
	card_home.position = Vector3(-0.345, -0.155, 0.004)
	menu_view.add_child(card_home)

	menu_view.add_child(make_lbl3d("CENÁRIO 01 · CASA 360°", 22, COL_MAIN_GREEN, Vector3(-0.345, 0.045, 0.008)))
	menu_view.add_child(make_lbl3d("Segurança no Lar", 38, COL_DARK_GREEN, Vector3(-0.345, -0.012, 0.008)))
	menu_view.add_child(make_lbl3d("Sala, escada, cozinha e lavanderia cheias de objetos. Encontre tomadas em curto, fogão, quedas e produtos químicos.", 23, Color("#35523E"), Vector3(-0.345, -0.115, 0.008), 510.0))

	var lbl_best_home := make_lbl3d("⏱ 01:00   |   🎯 Meta: 7 Erros", 22, COL_MAIN_GREEN, Vector3(-0.345, -0.215, 0.008))
	menu_view.add_child(lbl_best_home)
	refs["lbl_best_home"] = lbl_best_home

	var btn_home := VRButton3D.new()
	btn_home.setup("select_home", "JOGAR: SEGURANÇA NO LAR ▶", Vector2(0.57, 0.115), true, callbacks["select_home"])
	btn_home.set_base_pos(Vector3(-0.345, -0.315, 0.012))
	menu_view.add_child(btn_home)
	buttons.append(btn_home)

	# Card Direito: Seguranca no Transito
	var card_traffic := VRButton3D.create_card_panel(Vector2(0.64, 0.50), COL_LIGHT_BG, COL_MAIN_GREEN, 0.03, 0.005, 2)
	card_traffic.position = Vector3(0.345, -0.155, 0.004)
	menu_view.add_child(card_traffic)

	menu_view.add_child(make_lbl3d("CENÁRIO 02 · VIA URBANA 360°", 22, COL_MAIN_GREEN, Vector3(0.345, 0.045, 0.008)))
	menu_view.add_child(make_lbl3d("Segurança no Trânsito", 38, COL_DARK_GREEN, Vector3(0.345, -0.012, 0.008)))
	menu_view.add_child(make_lbl3d("Avenida movimentada em 360°. Identifique travessia fora da faixa, braço na janela, falta de capacete, celular e pontos cegos.", 23, Color("#35523E"), Vector3(0.345, -0.115, 0.008), 510.0))

	var lbl_best_traffic := make_lbl3d("⏱ 01:00   |   🎯 Meta: 7 Erros", 22, COL_MAIN_GREEN, Vector3(0.345, -0.215, 0.008))
	menu_view.add_child(lbl_best_traffic)
	refs["lbl_best_traffic"] = lbl_best_traffic

	var btn_traffic := VRButton3D.new()
	btn_traffic.setup("select_traffic", "JOGAR: NO TRÂNSITO ▶", Vector2(0.57, 0.115), true, callbacks["select_traffic"])
	btn_traffic.set_base_pos(Vector3(0.345, -0.315, 0.012))
	menu_view.add_child(btn_traffic)
	buttons.append(btn_traffic)

	# =========================================================================
	# 2. TELA SIMPLES DE INSTRUCAO AO ENTRAR (BRIEFING)
	# =========================================================================
	var briefing_view := Node3D.new()
	briefing_view.visible = false
	root.add_child(briefing_view)
	refs["briefing_view"] = briefing_view

	var brief_title := make_lbl3d("Segurança no Lar", 44, COL_DARK_GREEN, Vector3(0.0, 0.165, 0.008))
	briefing_view.add_child(brief_title)
	refs["brief_title"] = brief_title

	var brief_card := VRButton3D.create_card_panel(Vector2(1.30, 0.36), COL_LIGHT_BG, COL_HOVER_GREEN, 0.03, 0.005, 2)
	brief_card.position = Vector3(0.0, -0.055, 0.004)
	briefing_view.add_child(brief_card)

	briefing_view.add_child(make_lbl3d("O QUE VOCÊ DEVE FAZER:", 28, COL_MAIN_GREEN, Vector3(0.0, 0.075, 0.008)))

	var brief_text := make_lbl3d("", 26, Color("#102A19"), Vector3(0.0, -0.045, 0.008), 1080.0)
	briefing_view.add_child(brief_text)
	refs["brief_text"] = brief_text

	briefing_view.add_child(make_lbl3d("🔄 Gire 360° ao redor     ·     🎯 Encontre 7 Riscos     ·     ⏱ Tempo: 01:00 Minuto", 24, COL_DARK_GREEN, Vector3(0.0, -0.185, 0.008)))

	var btn_brief_back := VRButton3D.new()
	btn_brief_back.setup("brief_back", "◀ Trocar Jogo", Vector2(0.36, 0.12), false, callbacks["back_menu"])
	btn_brief_back.set_base_pos(Vector3(-0.44, -0.335, 0.012))
	briefing_view.add_child(btn_brief_back)
	buttons.append(btn_brief_back)

	var btn_start := VRButton3D.new()
	btn_start.setup("start_game", "COMEÇAR DESAFIO (01:00) ▶", Vector2(0.84, 0.125), true, callbacks["start_game"])
	btn_start.set_base_pos(Vector3(0.21, -0.335, 0.012))
	briefing_view.add_child(btn_start)
	buttons.append(btn_start)

	# =========================================================================
	# 3. TELA DE RESULTADO E PONTUACAO FINAL
	# =========================================================================
	var result_view := Node3D.new()
	result_view.visible = false
	root.add_child(result_view)
	refs["result_view"] = result_view

	var res_banner := VRButton3D.create_card_panel(Vector2(1.32, 0.072), COL_MAIN_GREEN, COL_DARK_GREEN, 0.02, 0.004, 2)
	res_banner.position = Vector3(0.0, 0.175, 0.004)
	result_view.add_child(res_banner)
	refs["res_banner_mat"] = res_banner.material_override as ShaderMaterial

	var res_status_lbl := make_lbl3d("PARABÉNS! DESAFIO CONCLUÍDO!", 30, Color.WHITE, Vector3(0.0, 0.175, 0.008))
	result_view.add_child(res_status_lbl)
	refs["res_status_lbl"] = res_status_lbl

	# 3 Cartoes de Estatisticas
	var c_score := VRButton3D.create_card_panel(Vector2(0.42, 0.16), COL_PALE_MINT, COL_HOVER_GREEN, 0.022, 0.005, 2)
	c_score.position = Vector3(-0.45, 0.03, 0.004)
	result_view.add_child(c_score)
	result_view.add_child(make_lbl3d("PONTUAÇÃO FINAL", 21, COL_MAIN_GREEN, Vector3(-0.45, 0.075, 0.008)))
	var res_score_lbl := make_lbl3d("850 PTS", 44, COL_DARK_GREEN, Vector3(-0.45, 0.005, 0.008))
	result_view.add_child(res_score_lbl)
	refs["res_score_lbl"] = res_score_lbl

	var c_found := VRButton3D.create_card_panel(Vector2(0.42, 0.16), COL_LIGHT_BG, COL_MAIN_GREEN, 0.022, 0.004, 2)
	c_found.position = Vector3(0.0, 0.03, 0.004)
	result_view.add_child(c_found)
	result_view.add_child(make_lbl3d("ERROS ENCONTRADOS", 21, Color("#35523E"), Vector3(0.0, 0.075, 0.008)))
	var res_found_lbl := make_lbl3d("7 / 7", 44, COL_DARK_GREEN, Vector3(0.0, 0.005, 0.008))
	result_view.add_child(res_found_lbl)
	refs["res_found_lbl"] = res_found_lbl

	var c_time := VRButton3D.create_card_panel(Vector2(0.42, 0.16), COL_LIGHT_BG, COL_MAIN_GREEN, 0.022, 0.004, 2)
	c_time.position = Vector3(0.45, 0.03, 0.004)
	result_view.add_child(c_time)
	result_view.add_child(make_lbl3d("TEMPO / BÔNUS", 21, Color("#35523E"), Vector3(0.45, 0.075, 0.008)))
	var res_time_lbl := make_lbl3d("30s (+150)", 34, COL_DARK_GREEN, Vector3(0.45, 0.005, 0.008))
	result_view.add_child(res_time_lbl)
	refs["res_time_lbl"] = res_time_lbl

	# Lista de riscos identificados
	var sum_card := VRButton3D.create_card_panel(Vector2(1.32, 0.17), Color("#F8FCF9"), Color("#BDE5C8"), 0.02, 0.004, 2)
	sum_card.position = Vector3(0.0, -0.16, 0.004)
	result_view.add_child(sum_card)

	var res_summary_lbl := make_lbl3d("", 22, Color("#102A19"), Vector3(0.0, -0.16, 0.008), 1120.0)
	result_view.add_child(res_summary_lbl)
	refs["res_summary_lbl"] = res_summary_lbl

	var btn_retry := VRButton3D.new()
	btn_retry.setup("retry_game", "↻ Jogar Novamente", Vector2(0.42, 0.115), false, callbacks["start_game"])
	btn_retry.set_base_pos(Vector3(-0.44, -0.34, 0.012))
	result_view.add_child(btn_retry)
	buttons.append(btn_retry)

	var btn_back_menu := VRButton3D.new()
	btn_back_menu.setup("back_menu", "VOLTAR À TELA INICIAL ▶", Vector2(0.82, 0.12), true, callbacks["back_menu"])
	btn_back_menu.set_base_pos(Vector3(0.23, -0.34, 0.012))
	result_view.add_child(btn_back_menu)
	buttons.append(btn_back_menu)

	return refs


static func build_top_hud_3d(parent: Node3D, callbacks: Dictionary) -> Dictionary:
	var refs := {}
	var buttons: Array[VRButton3D] = []

	var root := Node3D.new()
	parent.add_child(root)
	refs["root"] = root
	refs["buttons"] = buttons

	# Barra superior compacta e nitida (1.26m x 0.23m)
	var bg := VRButton3D.create_card_panel(Vector2(1.26, 0.23), Color(1, 1, 1, 0.96), COL_HOVER_GREEN, 0.03, 0.007, 1)
	root.add_child(bg)

	# Cronometro em destaque esquerda-centro
	var timer_card := VRButton3D.create_card_panel(Vector2(0.32, 0.095), COL_DARK_GREEN, COL_HOVER_GREEN, 0.02, 0.004, 2)
	timer_card.position = Vector3(-0.42, 0.042, 0.004)
	root.add_child(timer_card)
	refs["timer_card_mat"] = timer_card.material_override as ShaderMaterial

	var hud_timer_lbl := make_lbl3d("⏱ 01:00", 40, Color.WHITE, Vector3(-0.42, 0.042, 0.008))
	root.add_child(hud_timer_lbl)
	refs["hud_timer_lbl"] = hud_timer_lbl

	# Contador de Erros Encontrados (centro)
	var err_card := VRButton3D.create_card_panel(Vector2(0.50, 0.095), COL_LIGHT_BG, COL_MAIN_GREEN, 0.02, 0.004, 2)
	err_card.position = Vector3(0.02, 0.042, 0.004)
	root.add_child(err_card)

	var hud_errors_lbl := make_lbl3d("ERROS: 0 / 7", 36, COL_DARK_GREEN, Vector3(0.02, 0.042, 0.008))
	root.add_child(hud_errors_lbl)
	refs["hud_errors_lbl"] = hud_errors_lbl

	# Botao compacto Sair/Menu na direita da barra superior
	var btn_exit := VRButton3D.new()
	btn_exit.setup("hud_exit", "Menu ✕", Vector2(0.24, 0.092), false, callbacks["back_menu"])
	btn_exit.set_base_pos(Vector3(0.44, 0.042, 0.010))
	root.add_child(btn_exit)
	buttons.append(btn_exit)

	# Faixa inferior de dica / feedback educativo
	var fb_card := VRButton3D.create_card_panel(Vector2(1.18, 0.072), COL_PALE_MINT, COL_MAIN_GREEN, 0.016, 0.003, 2)
	fb_card.position = Vector3(0.0, -0.058, 0.004)
	root.add_child(fb_card)
	refs["fb_card_mat"] = fb_card.material_override as ShaderMaterial

	var hud_feedback_lbl := make_lbl3d("Gire em 360° ao seu redor, aponte o laser para um risco e aperte o gatilho!", 22, COL_DARK_GREEN, Vector3(0.0, -0.058, 0.008), 1020.0)
	root.add_child(hud_feedback_lbl)
	refs["hud_feedback_lbl"] = hud_feedback_lbl

	return refs
