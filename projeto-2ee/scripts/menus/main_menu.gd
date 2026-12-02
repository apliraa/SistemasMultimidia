extends Control

const BOOK_MENU_THEME := preload("res://scenes/menus/book_menu_theme.tres")

func _ready() -> void:
	theme = BOOK_MENU_THEME
	SoundManager.play_menu_music()
	$HBoxContainer/Iniciar.grab_focus()
	$Credits.hide()
	$Opcoes.hide()
	$Recordes.hide()
	$Controles.hide()

func _on_iniciar_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/game/cozinha_hamburgueria.tscn")

func _on_opções_pressed() -> void:
	$Opcoes.show()
	$HBoxContainer.hide()
	$Opcoes/VBoxContainer/Voltar.grab_focus()

func _on_recordes_pressed() -> void:
	$Recordes.show()
	$HBoxContainer.hide()
	$Recordes/VBoxContainer/Voltar.grab_focus()

func _on_sair_pressed() -> void:
	get_tree().quit()

func _on_créditos_pressed() -> void:
	$Credits.show()
	$HBoxContainer.hide()
	$Credits/VBoxContainer/Voltar.grab_focus()
	
func _on_voltar_pressed() -> void:
	$Credits.hide()
	$Opcoes.hide()
	$Recordes.hide()
	$Controles.hide()
	$HBoxContainer.show()
	$HBoxContainer/Iniciar.grab_focus()


func _on_controles_pressed() -> void:
	$Controles.show()
	$HBoxContainer.hide()
	$Controles/VBoxContainer/Voltar.grab_focus()
