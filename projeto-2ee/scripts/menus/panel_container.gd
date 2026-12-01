extends PanelContainer

@onready var label: Label = $Label

@export var frases: Array[String] = [
	"Mapa da Fome da ONU (SOFI 2026): O relatório aponta que o Brasil permanece fora do Mapa da Fome (abaixo de 2,5% de subnutrição) e registra queda superior a 91% na insegurança alimentar severa em relação aos três triênios anteriores",
	"Acesso à dieta saudável: A parcela da população sem acesso econômico a uma dieta adequada recuou de 31,2% (2021) para 21,1% (2025).",
	"Regiões e áreas rurais: As maiores taxas de insegurança alimentar ocorrem no Norte (37,7%) e no Nordeste (34,8%), além de áreas rurais (31,3%), segundo dados da PNAD Contínua"
]

@export var intervalo_entre_aparicoes: float = 10.0
@export var tempo_na_tela: float = 4.0
@export var largura_maxima: float = 300.0 

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	ciclo_de_exibicao()

func ciclo_de_exibicao() -> void:
	while is_inside_tree():
		await get_tree().create_timer(intervalo_entre_aparicoes).timeout
		
		if frases.size() > 0:
			label.text = frases.pick_random()
			visible = true
			await get_tree().create_timer(tempo_na_tela).timeout
			visible = false
