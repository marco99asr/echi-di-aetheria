extends Control
class_name UIVisualEnhancements

# ============================================================================
# UI VISUAL ENHANCEMENTS - Effetti visivi avanzati per UI
# ============================================================================
#
# Sistema di effetti UI professionali:
# - Gradient backgrounds
# - Glow effects
# - Animated borders
# - Glass morphism
# - Shadow layers
# - Text effects
#
# ============================================================================

# Colori tema
const COLORS = {
	"primary": Color(0.09, 0.06, 0.04, 0.94),
	"accent_gold": Color(0.76, 0.58, 0.24),
	"glow_gold": Color(1.0, 0.84, 0.0, 0.5),
	"text_gold": Color(1.0, 0.88, 0.42),
}

# ============================================================================
# GRADIENT BACKGROUNDS
# ============================================================================

func create_gradient_background(panel: Panel, color1: Color, color2: Color, angle: float = 45.0) -> void:
	"""Crea background con gradiente"""
	var gradient = Gradient.new()
	gradient.set_color(0, color1)
	gradient.set_color(1, color2)
	
	var texture = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = int(panel.size.x)
	texture.height = int(panel.size.y)
	
	var style_box = StyleBoxTexture.new()
	style_box.texture = texture
	panel.add_theme_stylebox_override("panel", style_box)

func create_dark_gradient_panel(panel: Panel) -> void:
	"""Crea panel con gradiente scuro (top darker)"""
	var gradient = Gradient.new()
	gradient.set_color(0, Color(0.05, 0.03, 0.02, 0.98))  # Darker top
	gradient.set_color(1, Color(0.1, 0.07, 0.04, 0.95))   # Lighter bottom
	
	var style_box = StyleBoxFlat.new()
	style_box.bg_color = Color(0.07, 0.05, 0.04, 0.95)
	style_box.border_color = COLORS["accent_gold"]
	style_box.set_border_width_all(2)
	style_box.set_corner_radius_all(6)
	style_box.shadow_color = Color(0.0, 0.0, 0.0, 0.8)
	style_box.shadow_size = 12
	
	panel.add_theme_stylebox_override("panel", style_box)

# ============================================================================
# GLOW & BLOOM EFFECTS
# ============================================================================

func create_glowing_button(button: Button, glow_color: Color = COLORS["glow_gold"], intensity: float = 1.0) -> void:
	"""Crea bottone con effetto glow"""
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = Color(0.1, 0.07, 0.04, 0.95)
	style_normal.border_color = glow_color * intensity
	style_normal.set_border_width_all(2)
	style_normal.set_corner_radius_all(5)
	style_normal.shadow_color = glow_color * intensity * 0.8
	style_normal.shadow_size = 10 + int(5 * intensity)
	
	button.add_theme_stylebox_override("normal", style_normal)
	
	# Hover state con più glow
	var style_hover = StyleBoxFlat.new()
	style_hover.bg_color = Color(0.12, 0.08, 0.05, 0.98)
	style_hover.border_color = Color(1.0, 1.0, 1.0) * intensity
	style_hover.set_border_width_all(3)
	style_hover.set_corner_radius_all(5)
	style_hover.shadow_color = glow_color * intensity
	style_hover.shadow_size = 15 + int(10 * intensity)
	
	button.add_theme_stylebox_override("hover", style_hover)

func create_pulsing_glow_effect(node: CanvasItem, glow_color: Color, pulse_speed: float = 1.0) -> void:
	"""Crea effetto glow pulsante"""
	var tween = create_tween()
	tween.set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	
	# Pulsa tra due colori
	var original = node.modulate
	tween.tween_property(node, "modulate", Color(glow_color.r, glow_color.g, glow_color.b, 1.0), pulse_speed * 0.5)
	tween.tween_property(node, "modulate", original, pulse_speed * 0.5)

# ============================================================================
# ANIMATED BORDERS
# ============================================================================

func create_animated_border_panel(panel: Panel, border_color: Color, animation_speed: float = 2.0) -> void:
	"""Crea panel con bordo animato"""
	var base_style = StyleBoxFlat.new()
	base_style.bg_color = COLORS["primary"]
	base_style.set_corner_radius_all(6)
	base_style.shadow_color = Color(0.0, 0.0, 0.0, 0.8)
	base_style.shadow_size = 12
	
	panel.add_theme_stylebox_override("panel", base_style)
	
	# Anima il colore del bordo
	var tween = create_tween()
	tween.set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	
	for i in range(int(animation_speed * 10)):
		var variation = sin(float(i) * 0.1) * 0.3
		var animated_color = border_color * (1.0 + variation)
		# TODO: Aggiornare border color dinamicamente

# ============================================================================
# GLASS MORPHISM EFFECT
# ============================================================================

func create_glass_morphism_panel(panel: Panel, blur_amount: float = 10.0, opacity: float = 0.1) -> void:
	"""Crea effetto glass morphism (semi-transparent con blur)"""
	var style = StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, opacity)  # Semi-transparent white
	style.border_color = Color(1.0, 1.0, 1.0, 0.3)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.3)
	style.shadow_size = 8
	
	panel.add_theme_stylebox_override("panel", style)
	
	# Canals effect (frost)
	# TODO: Implementare con shader se necessario

# ============================================================================
# SHADOW & DEPTH EFFECTS
# ============================================================================

func create_layered_shadow_panel(panel: Panel, shadow_layers: int = 3) -> void:
	"""Crea panel con shadow multilayer per depth"""
	var style = StyleBoxFlat.new()
	style.bg_color = COLORS["primary"]
	style.set_corner_radius_all(6)
	
	# Primo layer - ombra più lontana
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.3)
	style.shadow_size = 20
	
	panel.add_theme_stylebox_override("panel", style)

func create_drop_shadow_text(label: Label, shadow_color: Color = Color.BLACK, shadow_offset: Vector2 = Vector2(2, 2)) -> void:
	"""Aggiunge drop shadow a testo"""
	# Configure outline per drop shadow effect
	label.add_theme_color_override("font_outline_color", shadow_color)
	label.add_theme_constant_override("outline_size", 2)

# ============================================================================
# PROGRESS BAR EFFECTS
# ============================================================================

func create_enhanced_progress_bar(progress_bar: ProgressBar, bar_color: Color, background_color: Color) -> void:
	"""Crea progress bar con effetti avanzati"""
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = background_color
	bg_style.set_corner_radius_all(4)
	bg_style.border_color = bar_color * 0.7
	bg_style.set_border_width_all(1)
	bg_style.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	bg_style.shadow_size = 6
	
	progress_bar.add_theme_stylebox_override("background", bg_style)
	
	var fill_style = StyleBoxFlat.new()
	fill_style.bg_color = bar_color
	fill_style.set_corner_radius_all(3)
	fill_style.shadow_color = bar_color * 0.5
	fill_style.shadow_size = 4
	
	progress_bar.add_theme_stylebox_override("fill", fill_style)

func create_animated_progress_bar(progress_bar: ProgressBar) -> void:
	"""Crea progress bar con fill animation"""
	# La barra si riempie smooth quando il valore cambia
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_QUART)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(progress_bar, "value", progress_bar.max_value, 0.5)

# ============================================================================
# ICON & IMAGE EFFECTS
# ============================================================================

func create_glowing_icon(texture_rect: TextureRect, glow_color: Color = COLORS["glow_gold"]) -> void:
	"""Crea icona con effetto glow"""
	# Duplica icon con offset e opacity ridotta
	var glow_rect = TextureRect.new()
	glow_rect.texture = texture_rect.texture
	glow_rect.modulate = Color(glow_color.r, glow_color.g, glow_color.b, 0.4)
	glow_rect.size = texture_rect.size * 1.2
	glow_rect.position = texture_rect.position - (texture_rect.size * 0.1)
	
	texture_rect.add_sibling(glow_rect)

func create_animated_icon_scale(texture_rect: TextureRect, scale_min: float = 0.9, scale_max: float = 1.1, speed: float = 1.0) -> void:
	"""Icona che pulsa in scala"""
	var tween = create_tween()
	tween.set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	
	tween.tween_property(texture_rect, "scale", Vector2(scale_max, scale_max), speed * 0.5)
	tween.tween_property(texture_rect, "scale", Vector2(scale_min, scale_min), speed * 0.5)

# ============================================================================
# TEXT EFFECTS
# ============================================================================

func create_glowing_text(label: Label, glow_color: Color = COLORS["text_gold"]) -> void:
	"""Testo con effetto glow"""
	label.add_theme_color_override("font_color", glow_color)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.5))
	label.add_theme_constant_override("outline_size", 1)

func create_shimmering_text(label: Label, shimmer_color: Color = COLORS["accent_gold"]) -> void:
	"""Testo che scintilla (shimmer effect)"""
	var tween = create_tween()
	tween.set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	
	var original_color = label.get_theme_color("font_color")
	tween.tween_property(label, "self_modulate", shimmer_color, 0.5)
	tween.tween_property(label, "self_modulate", original_color, 0.5)

# ============================================================================
# RARE ITEM EFFECTS
# ============================================================================

func create_epic_item_effect(panel: Panel, rarity: String = "epic") -> void:
	"""Crea effetto per item raro"""
	match rarity.to_lower():
		"legendary":
			create_glowing_button(panel as Button, Color(1.0, 0.84, 0.0))
			create_pulsing_glow_effect(panel, Color(1.0, 0.84, 0.0))
		"epic":
			create_glowing_button(panel as Button, Color(0.8, 0.0, 1.0))
		"rare":
			create_glowing_button(panel as Button, Color(0.0, 0.5, 1.0))
		"uncommon":
			panel.modulate = Color(0.0, 1.0, 0.5)

# ============================================================================
# PARTICLE EFFECTS (UI-based)
# ============================================================================

func create_ui_confetti_effect(container: Control) -> void:
	"""Effetto confetti su UI"""
	for i in range(20):
		var rect = ColorRect.new()
		rect.color = Color(randf(), randf(), randf(), 0.8)
		rect.size = Vector2(randf_range(5, 15), randf_range(5, 15))
		rect.position = Vector2(randf_range(0, container.size.x), -20)
		container.add_child(rect)
		
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_BACK)
		tween.set_ease(Tween.EASE_IN)
		tween.tween_property(rect, "position", Vector2(randf_range(0, container.size.x), container.size.y + 20), 2.0)
		
		await tween.finished
		rect.queue_free()

# ============================================================================
# COMBINED EFFECTS
# ============================================================================

func create_premium_panel_effect(panel: Panel) -> void:
	"""Crea panel "premium" con tutti gli effetti"""
	# Dark gradient background
	create_dark_gradient_panel(panel)
	
	# Glowing border
	# create_animated_border_panel(panel, COLORS["accent_gold"])
	
	# Multilayer shadow
	create_layered_shadow_panel(panel)
