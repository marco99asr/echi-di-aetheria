extends Control
class_name LoginScreenUI

# ============================================================================
# LOGIN SCREEN UI - Schermata di autenticazione professionale
# ============================================================================
#
# Features:
# - Registrazione account
# - Login con JWT
# - Password recovery
# - met1n2-inspired design
# - Email verification
#
# ============================================================================

signal login_requested(email: String, password: String)
signal register_requested(email: String, username: String, password: String, password_confirm: String)
signal password_recovery_requested(email: String)

var network: NetworkManager
var ui_enhancements
var current_screen: String = "login"  # login, register, recovery

@onready var main_panel = PanelContainer.new()
@onready var login_vbox = VBoxContainer.new()
@onready var register_vbox = VBoxContainer.new()
@onready var recovery_vbox = VBoxContainer.new()

# Login fields
var email_input: LineEdit
var password_input: LineEdit
var login_button: Button
var register_link: Button
var recovery_link: Button

# Register fields
var reg_email_input: LineEdit
var reg_username_input: LineEdit
var reg_password_input: LineEdit
var reg_password_confirm_input: LineEdit
var reg_button: Button
var reg_back_button: Button

# Recovery fields
var recovery_email_input: LineEdit
var recovery_button: Button
var recovery_back_button: Button

# Status
var status_label: Label
var loading_spinner: Control

func _ready() -> void:
	network = get_tree().root.get_node_or_null("NetworkManager")
	ui_enhancements = UIEnhancements
	
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Background
	var bg = ColorRect.new()
	bg.color = Color(0.05, 0.03, 0.02, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	# Main panel con gradient
	main_panel.set_anchors_preset(Control.PRESET_CENTER)
	main_panel.custom_minimum_size = Vector2(500, 650)
	add_child(main_panel)
	
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(main_panel as Panel)
	
	# Content container
	var main_vbox = VBoxContainer.new()
	main_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_vbox.offset_left = 30
	main_vbox.offset_top = 30
	main_vbox.offset_right = -30
	main_vbox.offset_bottom = -30
	main_vbox.add_theme_constant_override("separation", 15)
	main_panel.add_child(main_vbox)
	
	# Title
	var title = Label.new()
	title.text = "⚔️ AETHERIA ⚔️"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	main_vbox.add_child(title)
	
	var subtitle = Label.new()
	subtitle.text = "Guerra dei Tre Regni"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color(0.95, 0.90, 0.80))
	main_vbox.add_child(subtitle)
	
	main_vbox.add_child(HSeparator.new())
	
	# Login screen
	_build_login_screen(main_vbox)
	
	# Register screen
	_build_register_screen(main_vbox)
	
	# Recovery screen
	_build_recovery_screen(main_vbox)
	
	# Status label
	status_label = Label.new()
	status_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5))
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_vbox.add_child(status_label)
	
	# Show login screen
	show_screen("login")

func _build_login_screen(container: VBoxContainer) -> void:
	"""Costruisci schermata di login"""
	login_vbox = VBoxContainer.new()
	login_vbox.add_theme_constant_override("separation", 12)
	container.add_child(login_vbox)
	
	# Email
	var email_label = Label.new()
	email_label.text = "Email"
	email_label.add_theme_font_size_override("font_size", 12)
	login_vbox.add_child(email_label)
	
	email_input = LineEdit.new()
	email_input.placeholder_text = "tuo@email.com"
	email_input.custom_minimum_size = Vector2(0, 40)
	_style_input(email_input)
	login_vbox.add_child(email_input)
	
	# Password
	var password_label = Label.new()
	password_label.text = "Password"
	password_label.add_theme_font_size_override("font_size", 12)
	login_vbox.add_child(password_label)
	
	password_input = LineEdit.new()
	password_input.placeholder_text = "••••••••"
	password_input.secret = true
	password_input.custom_minimum_size = Vector2(0, 40)
	_style_input(password_input)
	login_vbox.add_child(password_input)
	
	# Buttons
	var button_hbox = HBoxContainer.new()
	button_hbox.add_theme_constant_override("separation", 10)
	login_vbox.add_child(button_hbox)
	
	login_button = Button.new()
	login_button.text = "LOGIN"
	login_button.pressed.connect(_on_login_pressed)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(login_button, Color(0.2, 0.8, 0.2))
	button_hbox.add_child(login_button)
	
	# Links
	var links_hbox = HBoxContainer.new()
	links_hbox.add_theme_constant_override("separation", 15)
	login_vbox.add_child(links_hbox)
	
	register_link = Button.new()
	register_link.text = "Registrati"
	register_link.flat = true
	register_link.add_theme_color_override("font_color", Color(0.3, 0.7, 1.0))
	register_link.pressed.connect(func(): show_screen("register"))
	links_hbox.add_child(register_link)
	
	recovery_link = Button.new()
	recovery_link.text = "Password dimenticata?"
	recovery_link.flat = true
	recovery_link.add_theme_color_override("font_color", Color(1.0, 0.7, 0.3))
	recovery_link.pressed.connect(func(): show_screen("recovery"))
	links_hbox.add_child(recovery_link)

func _build_register_screen(container: VBoxContainer) -> void:
	"""Costruisci schermata di registrazione"""
	register_vbox = VBoxContainer.new()
	register_vbox.add_theme_constant_override("separation", 12)
	register_vbox.visible = false
	container.add_child(register_vbox)
	
	# Email
	var email_label = Label.new()
	email_label.text = "Email"
	email_label.add_theme_font_size_override("font_size", 12)
	register_vbox.add_child(email_label)
	
	reg_email_input = LineEdit.new()
	reg_email_input.placeholder_text = "tuo@email.com"
	reg_email_input.custom_minimum_size = Vector2(0, 40)
	_style_input(reg_email_input)
	register_vbox.add_child(reg_email_input)
	
	# Username
	var username_label = Label.new()
	username_label.text = "Nome Giocatore"
	username_label.add_theme_font_size_override("font_size", 12)
	register_vbox.add_child(username_label)
	
	reg_username_input = LineEdit.new()
	reg_username_input.placeholder_text = "NomeGiocatore"
	reg_username_input.custom_minimum_size = Vector2(0, 40)
	_style_input(reg_username_input)
	register_vbox.add_child(reg_username_input)
	
	# Password
	var password_label = Label.new()
	password_label.text = "Password (min 8 caratteri)"
	password_label.add_theme_font_size_override("font_size", 12)
	register_vbox.add_child(password_label)
	
	reg_password_input = LineEdit.new()
	reg_password_input.placeholder_text = "••••••••"
	reg_password_input.secret = true
	reg_password_input.custom_minimum_size = Vector2(0, 40)
	_style_input(reg_password_input)
	register_vbox.add_child(reg_password_input)
	
	# Password confirm
	var password_confirm_label = Label.new()
	password_confirm_label.text = "Conferma Password"
	password_confirm_label.add_theme_font_size_override("font_size", 12)
	register_vbox.add_child(password_confirm_label)
	
	reg_password_confirm_input = LineEdit.new()
	reg_password_confirm_input.placeholder_text = "••••••••"
	reg_password_confirm_input.secret = true
	reg_password_confirm_input.custom_minimum_size = Vector2(0, 40)
	_style_input(reg_password_confirm_input)
	register_vbox.add_child(reg_password_confirm_input)
	
	# Terms checkbox
	var terms_check = CheckButton.new()
	terms_check.text = "Accetto i Termini di Servizio"
	register_vbox.add_child(terms_check)
	
	# Buttons
	var button_hbox = HBoxContainer.new()
	button_hbox.add_theme_constant_override("separation", 10)
	register_vbox.add_child(button_hbox)
	
	reg_button = Button.new()
	reg_button.text = "REGISTRATI"
	reg_button.pressed.connect(_on_register_pressed)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(reg_button, Color(0.2, 0.8, 0.2))
	button_hbox.add_child(reg_button)
	
	reg_back_button = Button.new()
	reg_back_button.text = "Indietro"
	reg_back_button.pressed.connect(func(): show_screen("login"))
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(reg_back_button, Color(0.5, 0.5, 0.5))
	button_hbox.add_child(reg_back_button)

func _build_recovery_screen(container: VBoxContainer) -> void:
	"""Costruisci schermata password recovery"""
	recovery_vbox = VBoxContainer.new()
	recovery_vbox.add_theme_constant_override("separation", 12)
	recovery_vbox.visible = false
	container.add_child(recovery_vbox)
	
	var info_label = Label.new()
	info_label.text = "Inserisci la tua email per ricevere un link di reset password"
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.add_theme_font_size_override("font_size", 11)
	info_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	recovery_vbox.add_child(info_label)
	
	var email_label = Label.new()
	email_label.text = "Email"
	email_label.add_theme_font_size_override("font_size", 12)
	recovery_vbox.add_child(email_label)
	
	recovery_email_input = LineEdit.new()
	recovery_email_input.placeholder_text = "tuo@email.com"
	recovery_email_input.custom_minimum_size = Vector2(0, 40)
	_style_input(recovery_email_input)
	recovery_vbox.add_child(recovery_email_input)
	
	var button_hbox = HBoxContainer.new()
	button_hbox.add_theme_constant_override("separation", 10)
	recovery_vbox.add_child(button_hbox)
	
	recovery_button = Button.new()
	recovery_button.text = "INVIA LINK"
	recovery_button.pressed.connect(_on_recovery_pressed)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(recovery_button, Color(0.2, 0.8, 0.2))
	button_hbox.add_child(recovery_button)
	
	recovery_back_button = Button.new()
	recovery_back_button.text = "Indietro"
	recovery_back_button.pressed.connect(func(): show_screen("login"))
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(recovery_back_button, Color(0.5, 0.5, 0.5))
	button_hbox.add_child(recovery_back_button)

func _style_input(input: LineEdit) -> void:
	"""Applica stile coerente agli input"""
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.07, 0.04, 0.95)
	style.border_color = Color(0.76, 0.58, 0.24)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	input.add_theme_stylebox_override("normal", style)
	input.add_theme_color_override("font_color", Color(0.98, 0.94, 0.85))

func show_screen(screen_name: String) -> void:
	"""Mostra la schermata richiesta"""
	current_screen = screen_name
	
	login_vbox.visible = (screen_name == "login")
	register_vbox.visible = (screen_name == "register")
	recovery_vbox.visible = (screen_name == "recovery")

func _on_login_pressed() -> void:
	"""Gestisci login"""
	var email = email_input.text.strip_edges()
	var password = password_input.text
	
	if not _validate_email(email):
		status_label.text = "❌ Email non valida"
		return
	
	if password.length() < 6:
		status_label.text = "❌ Password non valida"
		return
	
	status_label.text = "⏳ Autenticazione in corso..."
	
	login_requested.emit(email, password)
	
	# TODO: Collegare a NetworkManager.login()

func _on_register_pressed() -> void:
	"""Gestisci registrazione"""
	var email = reg_email_input.text.strip_edges()
	var username = reg_username_input.text.strip_edges()
	var password = reg_password_input.text
	var password_confirm = reg_password_confirm_input.text
	
	if not _validate_email(email):
		status_label.text = "❌ Email non valida"
		return
	
	if username.length() < 3:
		status_label.text = "❌ Nome giocatore troppo corto (min 3)"
		return
	
	if password.length() < 8:
		status_label.text = "❌ Password troppo corta (min 8)"
		return
	
	if password != password_confirm:
		status_label.text = "❌ Password non corrispondenti"
		return
	
	status_label.text = "⏳ Registrazione in corso..."
	
	register_requested.emit(email, username, password, password_confirm)
	
	# TODO: Collegare a NetworkManager.register()

func _on_recovery_pressed() -> void:
	"""Gestisci password recovery"""
	var email = recovery_email_input.text.strip_edges()
	
	if not _validate_email(email):
		status_label.text = "❌ Email non valida"
		return
	
	status_label.text = "⏳ Invio link di reset..."
	
	password_recovery_requested.emit(email)
	
	# TODO: Collegare a NetworkManager.request_password_reset()

func _validate_email(email: String) -> bool:
	"""Valida formato email"""
	return email.contains("@") and email.contains(".")

func show_success(message: String = "Benvenuto!") -> void:
	"""Mostra messaggio di successo"""
	status_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.2))
	status_label.text = "✅ " + message

func show_error(message: String) -> void:
	"""Mostra messaggio di errore"""
	status_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	status_label.text = "❌ " + message
