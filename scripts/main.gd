extends Node2D

const MAP_WIDTH = 10
const MAP_HEIGHT = 6

const TILE_WIDTH = 64
const TILE_HEIGHT = 32
const ELEVATION_STEP_PIXELS: float = 12

const MAP_ORIGIN = Vector2(400,75)

const COUNTERATTACK_CHANCE = 50

const UI_SCREEN_MARGIN: float = 8.0
const UI_PANEL_GAP: float = 12.0
const ACTION_PANELL_OFFSET := Vector2(44, -50)

#constantes de assets
const UNIT_SPRITE_SIZE := Vector2(32, 48)
const UNIT_SPRITE_ORIGIN := Vector2(16, 42)
const UNIT_DOWN_FRAME: int = 4

const UNIT_SPRITES: Dictionary = {
	"hero": preload("res://assets/sprites/units/aldric_idle.png"),
	"elara": preload("res://assets/sprites/units/elara_idle.png"),
	"ziro": preload("res://assets/sprites/units/ziro_idle.png"),
	"enemy_01": preload("res://assets/sprites/units/goblin_idle.png"),
	"enemy_02": preload("res://assets/sprites/units/goblin_idle.png"),
	"enemy_03": preload("res://assets/sprites/units/goblin_idle.png")
}

enum Team {
	ALLIES,
	ENEMIES,
	NEUTRAL
}

enum ActionMode{
	NONE,
	MOVE,
	ATTACK,
	SKILL,
	ITEM,
	FACING
}

enum AttackResult {
	MISSED,
	NO_DAMAGE,
	DAMAGED,
	INCAPACITATED
}

var battle_grid: BattleGrid
var tile_overlays: Dictionary = {}
var movement_search_result: MovementSearchResult

var current_turn_team:Team = Team.ALLIES
var current_action_mode:ActionMode = ActionMode.NONE
var selected_skill_id: String = ""
var selected_item_id: String = ""
var pending_facing_skill_target: SkillTarget = null

var hovered_cell = Vector2i(-1,-1)
var selected_cell = Vector2i(-1,-1)

var aldric_attributes = {
	Unit.ATTRIBUTE_STR: 7,
	Unit.ATTRIBUTE_MAG: 2,
	Unit.ATTRIBUTE_VIT: 6,
	Unit.ATTRIBUTE_DEF: 6,
	Unit.ATTRIBUTE_RES: 3,
	Unit.ATTRIBUTE_DEX: 6,
	Unit.ATTRIBUTE_SPD: 5
}
var elara_attributes = {
	Unit.ATTRIBUTE_STR: 2,
	Unit.ATTRIBUTE_MAG: 8,
	Unit.ATTRIBUTE_VIT: 3,
	Unit.ATTRIBUTE_DEF: 5,
	Unit.ATTRIBUTE_RES: 7,
	Unit.ATTRIBUTE_DEX: 6,
	Unit.ATTRIBUTE_SPD: 4
}
var ziro_attributes = {
	Unit.ATTRIBUTE_STR : 4,
	Unit.ATTRIBUTE_MAG : 2,
	Unit.ATTRIBUTE_VIT : 5,
	Unit.ATTRIBUTE_DEF : 4,
	Unit.ATTRIBUTE_RES : 4,
	Unit.ATTRIBUTE_DEX : 9,
	Unit.ATTRIBUTE_SPD : 7
}

var units: Array[Unit] = [
	Unit.new(
		"hero",
		"Aldric",
		Team.ALLIES,
		Vector2i(3,2),
		aldric_attributes
	),
	Unit.new(
		"enemy_01",
		"Goblin A",
		Team.ENEMIES,
		Vector2i(6,3)
	),
	Unit.new(
		"elara",
		"Elara",
		Team.ALLIES,
		Vector2i(2,4),
		elara_attributes,
	),
	Unit.new(
		"ziro",
		"Ziro",
		Team.ALLIES,
		Vector2i(3,4),
		ziro_attributes,
	),
	Unit.new(
		"enemy_02",
		"Goblin B",
		Team.ENEMIES,
		Vector2i(5,3)
	),
	Unit.new(
		"enemy_03",
		"Goblin C",
		Team.ENEMIES,
		Vector2i(5,2)
	)
]

var selected_unit_index = -1
var battle_ended:bool = false

var party_inventory: Inventory = Inventory.new()
var battle_supplies: Inventory = Inventory.new(8, true)

@export var show_facing_debug: bool = false

#UI do UnitInfoPanel
@onready var unit_info_panel: PanelContainer = $CanvasLayer/UnitInfoPanel
@onready var name_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/NameLabel
@onready var team_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/TeamLabel
@onready var hp_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/HPLabel
@onready var mp_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/MPLabel
@onready var new_turno_button: Button = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/NewTurnButton
@onready var battle_log_button: Button = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/BattleLogButton
@onready var turn_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/TurnLabel
#ABA resumo
@onready var class_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/InfoTabs/Resumo/SummaryMargin/SummaryVBox/ClassLabel
@onready var weapon_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/InfoTabs/Resumo/SummaryMargin/SummaryVBox/WeaponLabel
@onready var attack_range_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/InfoTabs/Resumo/SummaryMargin/SummaryVBox/AttackRangeLabel
@onready var movement_range_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/InfoTabs/Resumo/SummaryMargin/SummaryVBox/MovementRangeLabel
@onready var status_text: RichTextLabel = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/InfoTabs/Resumo/SummaryMargin/SummaryVBox/StatusText

#Aba Detalhes
@onready var global_level_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/InfoTabs/Detalhes/DetailsMargin/DetailsVBox/GlobalLevelLabel
@onready var class_level_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/InfoTabs/Detalhes/DetailsMargin/DetailsVBox/ClassLevelLabel
@onready var experience_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/InfoTabs/Detalhes/DetailsMargin/DetailsVBox/ExperienceLabel
@onready var class_power_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/InfoTabs/Detalhes/DetailsMargin/DetailsVBox/ClassPowerLabel
@onready var attributes_label: Label = $CanvasLayer/UnitInfoPanel/InfoMargin/InfoVBox/InfoTabs/Detalhes/DetailsMargin/DetailsVBox/AttributesLabel


#UI do ActionPanel
@onready var action_panel: PanelContainer = $CanvasLayer/ActionPanel
@onready var action_title_label: Label = $CanvasLayer/ActionPanel/ActionVBox/Label
@onready var move_button: Button = $CanvasLayer/ActionPanel/ActionVBox/MoveButton
@onready var attack_button: Button = $CanvasLayer/ActionPanel/ActionVBox/AttackButton
@onready var skills_button: Button = $CanvasLayer/ActionPanel/ActionVBox/SkillButton
@onready var items_button: Button = $CanvasLayer/ActionPanel/ActionVBox/ItemsButton
@onready var wait_button: Button = $CanvasLayer/ActionPanel/ActionVBox/WaitButton

#UI do SkillPanel
@onready var skill_panel: skillPanel = $CanvasLayer/SkillPanel

# UI do ItemPanel
@onready var item_panel: ItemPanel = $CanvasLayer/ItemPanel

#UI do BattleLogPanel
@onready var battle_log_panel: BattleLogPanel = $CanvasLayer/BattleLogPanel
@onready var batlle_notification_panel: BattleNotificationPanel = $CanvasLayer/BattleNotificationPanel

#UI do BattleResultPanel
@onready var battle_result_panel: BattleResultPanel = $CanvasLayer/BattleResultPanel

#UI do FacingPanel
@onready var facing_panel: FacingPanel = $CanvasLayer/FacingPanel

#Variáveis exportadas
@export_file("*.tscn") var main_menu_scene_path: String = ""
@export var use_tactical_ai: bool = false

func _draw() -> void:
	if battle_grid == null:
		return
	
	tile_overlays.clear()
	
	match current_action_mode:
		ActionMode.ATTACK:
			draw_attack_range()
		ActionMode.SKILL:
			draw_skill_range()
		ActionMode.MOVE:
			draw_movement_range()
		
	draw_selected_tile()
	
	if current_action_mode == ActionMode.ITEM:
		draw_item_range()
	
	if current_action_mode != ActionMode.FACING:
		draw_hovered_tile()
		
	draw_battlefield()

func _ready() -> void:
	#inicialização do mapa
	initialize_battle_grid()
	
	#Configuração para Pixel Art
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	
	#Conexões de componentes visuais
	action_panel.resized.connect(update_action_panel_position)
	skill_panel.resized.connect(update_skill_panel_position)
	new_turno_button.pressed.connect(reset_turn)
	battle_log_button.toggled.connect(_on_battle_log_button_toggled)
	move_button.pressed.connect(_on_move_button_pressed)
	attack_button.pressed.connect(_on_attack_button_pressed)
	wait_button.pressed.connect(_on_wait_button_pressed)
	skills_button.pressed.connect(_on_skill_button_pressed)
	skill_panel.skill_selected.connect(_on_skill_selected)
	skill_panel.selection_cancelled.connect(_on_skill_selection_cancelled)
	items_button.pressed.connect(_on_items_button_pressed)
	item_panel.item_selected.connect(_on_item_selected)
	item_panel.selection_cancelled.connect(_on_item_selection_cancelled)
	item_panel.resized.connect(update_item_panel_position)
	
	battle_result_panel.retry_requested.connect(_on_battle_retry_requested)
	battle_result_panel.main_menu_requested.connect(_on_main_menu_requested)
	
	facing_panel.direction_selected.connect(_on_facing_selected)
	facing_panel.selection_cancelled.connect(clear_action_selection)
	
	set_battle_log_visible(false)
	
	party_inventory.add_item("short_sword", 4)
	party_inventory.add_item("long_bow")
	party_inventory.add_item("apprentice_staff")
	party_inventory.add_item("strength_ring")
	party_inventory.add_item("steel_shield")
	
	battle_supplies.add_item("potion", 3)
	battle_supplies.add_item("ether", 2)
	battle_supplies.add_item("antidote", 2)
	battle_supplies.add_item("revival_crystal", 1)
		
	units[0].set_initial_class("fighter")
	units[2].set_initial_class("mage")
	units[3].set_initial_class("archer")
	
	units[0].equip_weapon("short_sword", party_inventory)
	units[2].equip_weapon("apprentice_staff", party_inventory)
	units[3].equip_weapon("long_bow", party_inventory)
	for unit in units:
		if unit.team == Team.ENEMIES:
			unit.equip_weapon("short_sword", party_inventory)
	
	# Habilidades temporárias para validação do StatusSystem
	units[0].learned_skills.append("war_cry")
	units[2].learned_skills.append("purify")
	units[2].learned_skills.append("sleep")
	units[3].learned_skills.append("poison_arrow")
	
	var root = StatusDatabase.get_status("root")
	var stun = StatusDatabase.get_status("stun")
	
	#StatusSystem.apply_status(units[4],root,units[2])
	#StatusSystem.apply_status(units[5],stun,units[2])
	
	#Area para testes
	
	#battle_grid.set_elevation(Vector2i(5,3), 2)
	#battle_grid.set_elevation(Vector2i(4,3), 2)
	battle_grid.set_elevation(Vector2i(5,5), 1)
	
	
	#Preparando a orientação inicial das unidades
	for unit in units:
		if unit.team == Team.ALLIES:
			unit.facing = FacingSystem.Direction.EAST
		elif unit.team == Team.ENEMIES:
			unit.facing = FacingSystem.Direction.WEST
	
	#inicio do jogo
	initialize_ai_profiles()
	start_turn(Team.ALLIES)

func _input(event: InputEvent) -> void:
	if battle_ended:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:			
			print(
				"Clique direito detectado | Modo: ", 
				ActionMode.keys()[current_action_mode]
			)
			
			if (
				facing_panel.visible
				or skill_panel.visible
				or item_panel.visible
				or current_action_mode != ActionMode.NONE
			):
				clear_action_selection()
				get_viewport().set_input_as_handled()

func _on_attack_button_pressed() -> void:
	if not can_selected_unit_attack():
		print("Esta unidade não pode realizar atacar")
		return
	
	clear_action_selection()
	current_action_mode = ActionMode.ATTACK
	print("Modo de Ataque ativado")
	update_action_panel()
	queue_redraw()

func _on_wait_button_pressed() -> void:
	if not can_selected_unit_act():
		log_battle(
			"Esta unidade não pode realizar ações"
		)
		return
		
	clear_action_selection()
	begin_facing_selection()

func _on_skill_button_pressed() -> void:
	if not can_selected_unit_act():
		return
	
	if skill_panel.visible:
		clear_action_selection()
		return
	
	clear_action_selection()	
	var unit = units[selected_unit_index]
	skill_panel.show_skills(unit)
	
	update_skill_panel_position.call_deferred()
	queue_redraw()

func _on_move_button_pressed() -> void:
	if not can_select_unit_move():
		return
	
	if battle_grid == null:
		return
	
	clear_action_selection()
	
	var unit := units[selected_unit_index]
	
	movement_search_result = (
		MovementSystem.calculate_reachable_cells(
			unit,
			unit.get_movement_range(),
			battle_grid,
			units
		)
	)
	
	if movement_search_result.destinations.is_empty():
		movement_search_result = null
		
		log_battle("Nenhum destino acessível para esta unidade!", Color.YELLOW, true)
		return
	
	current_action_mode = ActionMode.MOVE
	update_action_panel()
	print("Modo de movimentação ativado!")
	queue_redraw()

func _on_skill_selected(skill_id: String) -> void:
	if not can_selected_unit_act():
		clear_action_selection()
		return
	
	var unit = units[selected_unit_index]
	
	if not SkillSystem.can_use_skill(unit, skill_id):
		return
	
	selected_skill_id = skill_id
	current_action_mode = ActionMode.SKILL
	skill_panel.hide()
	
	print(unit.unit_name, " selecionou a habilidade ", skill_id)
	update_action_panel()
	queue_redraw()
	
func _on_skill_selection_cancelled() -> void:
	clear_action_selection()

func _on_battle_log_button_toggled(
	toggle_on: bool
) -> void:
	set_battle_log_visible(toggle_on)

func _on_battle_retry_requested() -> void:
	var error = get_tree().reload_current_scene()
	
	if error != OK:
		push_error("Não foi possível reiniciar a batalha")

func _on_main_menu_requested() -> void:
	if main_menu_scene_path.is_empty():
		push_error("Cena do menu principal não configurada")
		return
	
	var error = get_tree().change_scene_to_file(main_menu_scene_path)
	
	if error != OK:
		push_error("Não foi possível retornar ao menu principal.")

func _on_items_button_pressed() -> void:

	if not can_selected_unit_use_items():
		return

	if item_panel.visible:
		clear_action_selection()
		return

	clear_action_selection()

	var unit = units[selected_unit_index]

	item_panel.show_items(unit, battle_supplies)

	update_item_panel_position.call_deferred()

	queue_redraw()


func _on_item_selected(item_id: String) -> void:
	if not can_selected_unit_act():
		clear_action_selection()
		return
	var unit = units[selected_unit_index]
	
	if not ItemSystem.can_use_item(
		unit, item_id, battle_supplies
	):
		return
		
	selected_item_id = item_id
	current_action_mode = ActionMode.ITEM
	item_panel.hide()
	print(unit.unit_name, " selecionou o item ", item_id)
	
	update_action_panel()
	queue_redraw()

func _on_item_selection_cancelled() -> void:
	clear_action_selection()

func _on_facing_selected(
	direction: FacingSystem.Direction
) -> void:
	if current_action_mode != ActionMode.FACING:
		return
		
	if not can_selected_unit_act():
		clear_action_selection()
		return
		
	var unit := units[selected_unit_index]
	var previous_facing := unit.facing
	unit.facing = direction
	
	# Ação Aguardar
	if pending_facing_skill_target == null:
		print(
			unit.unit_name,
			" escolheu a orientação ",
			FacingSystem.Direction.keys()[unit.facing]
		)
		finish_wait_action(unit)
		return
		
	# Habilidade autocentrada
	var target := pending_facing_skill_target
	if not execute_selected_skill(target):
		# A habilidade não foi executada.
		unit.facing = previous_facing
		clear_action_selection()
		return
	print(
		unit.unit_name,
		" escolheu a orientação ",
		FacingSystem.Direction.keys()[unit.facing]
	)

func initialize_battle_grid() -> void:
	battle_grid = BattleGrid.new(
		Vector2i(MAP_WIDTH, MAP_HEIGHT),
		TerrainDatabase.get_terrain("plain")
	)
	
	# Estrada
	for x in range(MAP_WIDTH):
		battle_grid.set_terrain(
			Vector2i(x, 3),
			TerrainDatabase.get_terrain("road")
		)
		
	# Floresta
	set_terrain_cells("forest", [
		Vector2i(1, 1),
		Vector2i(2, 1),
		Vector2i(3, 1),
		Vector2i(2, 2)
	])
	
	# Terreno rochoso
	set_terrain_cells("rocky_ground", [
		Vector2i(6, 1),
		Vector2i(7, 1),
		Vector2i(7, 2)
	])
	
	# Água rasa
	set_terrain_cells("shallow_water", [
		Vector2i(7, 4),
		Vector2i(8, 4),
		Vector2i(8, 5)
	])
	
	# Água profunda
	set_terrain_cells("deep_water", [
		Vector2i(9, 4),
		Vector2i(9, 5)
	])
	
	# Parede
	set_terrain_cells("wall", [
		Vector2i(4, 0),
		Vector2i(4, 1)
	])
	
	# Colina na região da floresta
	for cell in [
		Vector2i(2, 1),
		Vector2i(3, 1),
		Vector2i(2, 2),
		Vector2i(3, 2)
	]:
		battle_grid.set_elevation(cell, 1)

	# Região elevada de terreno rochoso
	for cell in [
		Vector2i(6, 1),
		Vector2i(7, 1),
		Vector2i(6, 2),
		Vector2i(7, 2)
	]:
		battle_grid.set_elevation(cell, 1)

	# Pico da região rochosa
	battle_grid.set_elevation(Vector2i(7, 1), 2)

func set_terrain_cells(
	terrain_id: String,
	coordinates: Array[Vector2i]
) -> void:
	var terrain := TerrainDatabase.get_terrain(terrain_id)
	
	if terrain == null:
		push_error("Terreno inexistente: " + terrain_id)
		return
		
	for cell in coordinates:
		if not battle_grid.set_terrain(cell, terrain):
			push_warning(
				"Não foi possível alterar a célula: "
				+ str(cell)
			)

func get_cell_elevation(
	coordinates: Vector2i
) -> int:
	if battle_grid == null:
		return 0
		
	var battle_cell := battle_grid.get_cell(coordinates)
	
	if battle_cell == null:
		return 0
	
	return battle_cell.elevation

func grid_to_screen(cell: Vector2i) -> Vector2:
	var screen_x = (cell.x - cell.y) * TILE_WIDTH / 2.0
	var screen_y = (cell.x + cell.y) * TILE_HEIGHT / 2.0
	screen_y -= get_cell_elevation(cell) * ELEVATION_STEP_PIXELS
	return MAP_ORIGIN + Vector2(screen_x, screen_y)

func screen_to_grid(
	mouse_pos: Vector2
) -> Vector2i:
	var ordered_cells := get_render_order()
	
	for i in range(ordered_cells.size() - 1, -1, -1):		
		var cell: Vector2i = ordered_cells[i]
		
		var points := get_tile_points(
			grid_to_screen(cell)
		)
		
		if Geometry2D.is_point_in_polygon(
			mouse_pos,
			points
		):
			return cell
		
		var left_face := get_terrain_front_face(
			cell,
			Vector2i(0, 1)
		)
		
		if not left_face.is_empty():
			if Geometry2D.is_point_in_polygon(
				mouse_pos,
				left_face
			):
				return cell
				
		var right_face := get_terrain_front_face(
			cell,
			Vector2i(1, 0)
		)
		
		if not right_face.is_empty():
			if Geometry2D.is_point_in_polygon(
				mouse_pos,
				right_face
			):
				return cell
				
	return Vector2i(-1, -1)

func grid_distance(a: Vector2i, b: Vector2i) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)

func is_cell_occupied(cell: Vector2i) -> bool:
	for i in range(units.size()):
		if units[i].cell == cell and is_unit_active(i):
			return true
	return false

func draw_tile(
	center: Vector2,
	fill_color: Color,
	outline_color: Color,
	outline_width: float = 1.0
):
	var points := get_tile_points(center)
	
	draw_colored_polygon(points,fill_color)
	
	var outline = PackedVector2Array([
		points[0],
		points[1],
		points[2],
		points[3],
		points[0]
	])
	
	draw_polyline(
		outline, outline_color, outline_width, true
	)

func get_tile_points(
	center: Vector2
) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0, -TILE_HEIGHT / 2.0),
		center + Vector2(TILE_WIDTH / 2.0, 0),
		center + Vector2(0, TILE_HEIGHT / 2.0),
		center + Vector2(-TILE_WIDTH / 2.0, 0)
	])

func get_terrain_front_face(
	cell: Vector2i,
	direction: Vector2i
) -> PackedVector2Array:
	var height_difference: int = (
		get_cell_elevation(cell)
		- get_cell_elevation(cell + direction)
	)
	
	if height_difference <= 0:
		return PackedVector2Array()
		
	var drop := Vector2(
		0,
		height_difference * ELEVATION_STEP_PIXELS
	)
	
	var points := get_tile_points(
		grid_to_screen(cell)
	)
	
	var edge_start: Vector2
	var edge_end: Vector2
	
	if direction == Vector2i(1, 0):
		edge_start = points[1]
		edge_end = points[2]
	elif direction == Vector2i(0, 1):
		edge_start = points[2]
		edge_end = points[3]
	else:
		return PackedVector2Array()
	
	return PackedVector2Array([
		edge_start,
		edge_end,
		edge_end + drop,
		edge_start + drop
	])

func get_render_order() -> Array[Vector2i]:
	var ordered_cells: Array[Vector2i] = []
	
	if battle_grid == null:
		return ordered_cells
		
	for depth in range(
		battle_grid.size.x + battle_grid.size.y - 1
	):
		for x in range(battle_grid.size.x):
			var cell := Vector2i(x, depth - x)
			
			if battle_grid.is_inside(cell):
				ordered_cells.append(cell)
				
	return ordered_cells

func queue_tile_overlay(
	cell: Vector2i,
	fill_color: Color,
	outline_color: Color,
	outline_width: float = 1.0
) -> void:
	if not tile_overlays.has(cell):
		tile_overlays[cell] = []
		
	tile_overlays[cell].append({
		"fill": fill_color,
		"outline": outline_color,
		"width": outline_width
	})

func draw_battlefield() -> void:
	if battle_grid == null:
		return
		
	for coordinates in get_render_order():
		
		var battle_cell := battle_grid.get_cell(
			coordinates
		)
		
		var center := grid_to_screen(coordinates)
		
		var tile_color: Color = (
			battle_cell.terrain.map_color
		)
		
		if (coordinates.x + coordinates.y) % 2 != 0:
			tile_color = tile_color.darkened(0.08)
			
		var outline_color := tile_color.darkened(0.40)
		
		# Face lateral direita
		var right_face := get_terrain_front_face(
			coordinates,
			Vector2i(1, 0)
		)
		
		if not right_face.is_empty():
			draw_colored_polygon(
				right_face,
				tile_color.darkened(0.40)
			)
			
		# Face lateral esquerda
		var left_face := get_terrain_front_face(
			coordinates,
			Vector2i(0, 1)
		)
		
		if not left_face.is_empty():
			draw_colored_polygon(
				left_face,
				tile_color.darkened(0.25)
			)
			
		# Superfície
		draw_tile(
			center,
			tile_color,
			outline_color
		)
		
		# Marcações da célula
		for overlay in tile_overlays.get(coordinates, []):
			draw_tile(
				center,
				overlay["fill"],
				overlay["outline"],
				overlay["width"]
			)
			
		# Unidades e indicadores
		draw_units_on_cell(coordinates)

func draw_unit(unit: Unit, is_down: bool = false) -> void:
	var center = grid_to_screen(unit.cell)
	var sprite_sheet = (UNIT_SPRITES.get(unit.id) as Texture2D)
	
	
	var frame_index = int(unit.facing)
	
	if is_down:
		frame_index = UNIT_DOWN_FRAME
	
	# Representação alternativa para unidades sem sprite.
	if sprite_sheet == null:
		if is_down:
			draw_incapacitated_unit(unit.cell)
		else:
			draw_placeholder_unit(unit.cell)
		return
	
	# Sombra
	draw_circle(
		center + Vector2(0, 4),
		8.0,
		Color(0.1, 0.15, 0.1, 0.35)
	)
	# Região de origem dentro do spritesheet.
	var source_rect := Rect2(
		Vector2(
			frame_index * UNIT_SPRITE_SIZE.x,
			0
		),
		UNIT_SPRITE_SIZE
	)
	# Região de destino no campo de batalha.
	var destination_rect := Rect2(
		center - UNIT_SPRITE_ORIGIN + Vector2(0, 2),
		UNIT_SPRITE_SIZE
	)
	draw_texture_rect_region(
		sprite_sheet,
		destination_rect,
		source_rect
	)

func draw_placeholder_unit(cell: Vector2i):
	var center = grid_to_screen(cell)
	
	#sombra da unidade
	draw_circle(
		center + Vector2(0,7),
		9,
		Color("#344b30")
	)
	
	# Corpo da unidade
	var body = PackedVector2Array([
		center + Vector2(-7, 1),
		center + Vector2(7, 1),
		center + Vector2(5, -12),
		center + Vector2(-5, -12)
		])
	
	draw_colored_polygon(body, Color("#365fb8"))
	# Cabeça
	draw_circle(
		center + Vector2(0, -17),
		5,
		Color("#e8bd91")
		)

func draw_incapacitated_unit(cell: Vector2i) -> void:
	var center = grid_to_screen(cell)
	
	# Sombra elíptica
	var shadow_points = PackedVector2Array()
	
	for angle in range(16):
		var point_angle = TAU * angle / 16.0
		shadow_points.append(
			center + Vector2(0, 6) +
			Vector2(cos(point_angle) * 12, sin(point_angle) * 5)
		)
	
	draw_colored_polygon(shadow_points, Color("#344b30"))
	
	#corpo deitado da unidade
	var body = PackedVector2Array([
		center + Vector2(-11,-3),
		center + Vector2(7,-5),
		center + Vector2(11,2),
		center + Vector2(-7,5)
	])
	
	draw_colored_polygon(body, Color("#365fb8"))
	
	#cabeça
	draw_circle(
		center + Vector2(12, -3),
		5,
		Color("#e8bd91")
	)

func draw_units_on_cell(cell: Vector2i) -> void:
	# Unidades caídas
	for i in range(units.size()):
		if units[i].cell != cell:
			continue
			
		if is_incapacitated(i) or not is_alive(i):
			draw_unit(units[i], true)
		
	# Unidades ativas
	for i in range(units.size()):
		if units[i].cell != cell:
			continue
		
		if not is_unit_active(i):
			continue
		
		#Indicador de seleção abaixo do sprite
		if i == selected_unit_index:
			draw_selected_unit(cell)
		
		draw_unit(units[i])
		if show_facing_debug:
			draw_unit_facing(units[i])
		
		draw_unit_statuses(units[i])

func draw_unit_facing(unit: Unit) -> void:
	if unit == null or not unit.is_active():
		return
		
	var center := grid_to_screen(unit.cell)
	
	var direction := FacingSystem.get_direction_vector(
		unit.facing
	)
	
	var screen_direction := Vector2(
		(direction.x - direction.y) * TILE_WIDTH / 2.0,
		(direction.x + direction.y) * TILE_HEIGHT / 2.0
	).normalized()
	
	var start := center + Vector2(0, 3)
	var end := start + screen_direction * 19.0
	
	var perpendicular := Vector2(
		-screen_direction.y,
		screen_direction.x
	)
	
	var arrow_base := end - screen_direction * 6.0
	
	draw_line(
		start,
		end,
		Color("#ffe789"),
		2.0,
		true
	)
	
	draw_colored_polygon(
		PackedVector2Array([
			end,
			arrow_base + perpendicular * 3.0,
			arrow_base - perpendicular * 3.0
		]),
		Color("#ffe789")
	)

func get_unit_index_at_cell(cell: Vector2i) -> int:
	var fallback_index: int = -1
	
	for i in range(units.size()):
		if units[i].cell != cell:
			continue
			
		if is_unit_active(i):
			return i
			
		if (
			fallback_index == -1
			or (
				is_alive(i)
				and not is_alive(fallback_index)
			)
		):
			fallback_index = i
			
	return fallback_index

func get_available_menu_rect() -> Rect2:
	var viewport_rect = get_viewport_rect()
	var left = UI_SCREEN_MARGIN
	var top = UI_SCREEN_MARGIN
	var right = (viewport_rect.end.x - UI_SCREEN_MARGIN)
	var bottom = (viewport_rect.end.y - UI_SCREEN_MARGIN)
	
	if unit_info_panel.visible:
		right = minf(
			right,
			unit_info_panel.global_position.x - UI_PANEL_GAP
		)
	
	if battle_log_panel.visible:
		bottom = minf(
			bottom,
			battle_log_panel.global_position.y - UI_PANEL_GAP
		)
	
	return Rect2(
		Vector2(left, top),
		Vector2(
			maxf(0.0, right - left),
			maxf(0.0, bottom - top)
		)
	)

func clamp_panel_position(
	desired_position: Vector2,
	panel_size: Vector2,
	available_rect: Rect2
) -> Vector2:
	var max_x = maxf(
		available_rect.position.x,
		available_rect.end.x - panel_size.x
	)
	var max_y = maxf(
		available_rect.position.y,
		available_rect.end.y - panel_size.y
	)
	
	return Vector2(
		clampf(
			desired_position.x, 
			available_rect.position.x,
			max_x
			),
		clampf(
			desired_position.y,
			available_rect.position.y,
			max_y
		)
	)

func set_battle_log_visible(is_visible: bool) -> void:
	battle_log_panel.visible = is_visible
	battle_log_button.set_pressed_no_signal(is_visible)
	update_action_panel()

func update_action_panel_position() -> void:
	if not can_selected_unit_act():
		return
	
	var unit = units[selected_unit_index]
	
	var unit_screen_position = (
		get_global_transform_with_canvas()
		* grid_to_screen(unit.cell)
	)
	var available_rect = get_available_menu_rect()
	var desired_position = unit_screen_position + ACTION_PANELL_OFFSET
	
	#Caso não haja espaço à direita
	#tenta posicionar o painel à esquerda
	
	if desired_position.x + action_panel.size.x > available_rect.end.x:
		desired_position.x = (
			unit_screen_position.x
			- action_panel.size.x
			- ACTION_PANELL_OFFSET.x
		)
	
	action_panel.global_position = clamp_panel_position(
		desired_position,
		action_panel.size,
		available_rect
	)

func update_skill_panel_position() -> void:
	update_submenu_position(skill_panel)


func update_item_panel_position() -> void:
	update_submenu_position(item_panel)


func update_submenu_position(panel: Control) -> void:
	if not panel.visible:
		return
	
	var available_rect = get_available_menu_rect()
	var action_rect = action_panel.get_global_rect()
	var panel_size = panel.size
	
	var candidates: Array[Vector2] = [
		# Direita
		Vector2(
			action_rect.end.x + UI_PANEL_GAP,
			action_rect.position.y
		),
		# Esquerda
		Vector2(
			action_rect.position.x
			- panel_size.x
			- UI_PANEL_GAP,
			action_rect.position.y
		),
		# Abaixo
		Vector2(
			action_rect.position.x,
			action_rect.end.y + UI_PANEL_GAP
		),
		# Acima
		Vector2(
			action_rect.position.x,
			action_rect.position.y
			- panel_size.y
			- UI_PANEL_GAP
		)
	]
	
	for candidate in candidates:
		var position = clamp_panel_position(
			candidate,
			panel_size,
			available_rect
		)
		
		var candidate_rect = Rect2(
			position,
			panel_size
		)
		
		if not available_rect.encloses(candidate_rect):
			continue
			
		if candidate_rect.intersects(action_rect):
			continue
			
		panel.global_position = position
		action_panel.show()
		return
		
	# Alternativa para telas com pouco espaço.
	action_panel.hide()
	
	panel.global_position = clamp_panel_position(
		action_rect.position,
		panel_size,
		available_rect
	)


func get_status_color(status: StatusEffect) -> Color:
	match status.nature:
		StatusEffect.StatusNature.POSITIVE:
			return Color.LIGHT_GREEN
		StatusEffect.StatusNature.NEGATIVE:
			return Color.TOMATO
		_:
			return Color.LIGHT_GRAY

func begin_facing_selection(
	target: SkillTarget = null
) -> void:
	if not can_selected_unit_act():
		return
	
	pending_facing_skill_target = target
	
	current_action_mode = ActionMode.FACING
	
	skill_panel.hide()
	item_panel.hide()
	
	facing_panel.show()
	
	update_action_panel()
	update_facing_panel_position()
	queue_redraw()

func update_facing_panel_position() -> void:
	if not facing_panel.visible:
		return
		
	if not can_selected_unit_act():
		return
		
	var unit := units[selected_unit_index]
	
	var unit_screen_position := (
		get_global_transform_with_canvas()
		* grid_to_screen(unit.cell)
	)
	
	var desired_position := (
		unit_screen_position
		- FacingPanel.UNIT_OFFSET
	)
	
	facing_panel.global_position = clamp_panel_position(
		desired_position,
		facing_panel.size,
		get_available_menu_rect()
	)

func _process(_delta: float) -> void:
	var mouse_pos = get_local_mouse_position()
	var cell = screen_to_grid(mouse_pos)
	
	if cell.x >= 0 and cell.x < MAP_WIDTH and cell.y >= 0 and cell.y < MAP_HEIGHT:
		hovered_cell = cell
	else:
		hovered_cell = Vector2i(-1, -1)
	
	update_hovered_unit_info()
	
	queue_redraw()

func draw_hovered_tile():
	if hovered_cell.x < 0:
		return
	
	queue_tile_overlay(
		hovered_cell,
		Color(1.0, 0.85, 0.2, 0.45),
		Color("#fff2a0"),
		2.0
	)

func draw_selected_tile():
	if selected_cell.x < 0:
		return
	
	queue_tile_overlay(
		selected_cell,
		Color(0.2, 0.5, 1.0, 0.45),
		Color("#9cc9ff"),
		2.0
	)

func draw_selected_unit(cell: Vector2i):
	var center = grid_to_screen(cell)
	
	draw_arc(
		center + Vector2(0,2),
		14.0,
		0.0,
		TAU,
		32,
		Color("#8de5ff"),
		2.0,
		true
	)

func draw_attack_range() -> void:
	if selected_unit_index == -1:
		return
	
	var unit = units[selected_unit_index]
	
	if not is_unit_active(selected_unit_index):
		return
	
	if unit.has_acted:
		return
	
	var cells = get_attack_range_cells(unit)
	
	for cell in cells:
		queue_tile_overlay(
			cell,
			Color(1.0, 0.2, 0.2, 0.35),
			Color(1.0, 0.2, 0.2, 0.8),
			1.0
		)

func draw_skill_range() -> void:
	if not can_selected_unit_act():
		return
	
	var unit = units[selected_unit_index]
	var skill = SkillDatabase.get_skill(selected_skill_id)
	
	if skill == null:
		return
	
	var positional_skill = is_cell_target_skill(skill)	
	var range_cells = get_skill_range_cells(unit, skill)
	
	for cell in range_cells:
		if positional_skill:
			var validation = SkillSystem.validate_skill_target(
				unit,
				SkillTarget.from_cell(cell),
				skill,
				battle_grid,
				units
			)
			
			if validation != SkillSystem.SkillUseResult.SUCCESS:
				continue
		
		queue_tile_overlay(
			cell,
			Color(0.65, 0.25, 0.85, 0.40),
			Color(0.65, 0.25, 0.85, 0.85),
			1.0
		)
		
	if positional_skill:
		draw_skill_area_preview(unit, skill)
		return
		
	var valid_targets = get_valid_skill_target_indices(unit, skill)
	
	for target_index in valid_targets:		
		queue_tile_overlay(
			units[target_index].cell,
			Color(1.0, 0.85, 0.15, 0.60),
			Color(1.0, 0.85, 0.15, 1.0),
			2.0
		)

func draw_skill_area_preview(
	caster: Unit,
	skill: Skill
) -> void:
	var grid_size = Vector2i(MAP_WIDTH, MAP_HEIGHT)
	
	var target = SkillTarget.from_cell(hovered_cell)
	
	var validation = SkillSystem.validate_skill_target(
		caster,
		target,
		skill,
		battle_grid,
		units
	)
	
	if validation != SkillSystem.SkillUseResult.SUCCESS:
		return
	
	var affected_cells = SkillSystem.get_affected_cells(
		caster.cell,
		hovered_cell,
		skill,
		grid_size
	)
	
	for cell in affected_cells:
		queue_tile_overlay(
			cell,
			Color(1.0, 0.45,0.1,0.50),
			Color(1.0, 0.5, 0.15, 1.0),
			2.0
		)
	
	var affected_units = SkillSystem.get_affected_units(
		caster,
		skill.area,
		affected_cells,
		units
	)
	
	for unit in affected_units:
		queue_tile_overlay(
			unit.cell,
			Color(1.0, 0.85, 0.15, 0.60),
			Color(1.0, 0.85, 0.15, 1.0),
			3.0
		)

func get_skill_range_cells(
	unit: Unit,
	skill: Skill
) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	
	if battle_grid == null:
		return cells
		
	for x in range(battle_grid.size.x):
		for y in range(battle_grid.size.y):
			var cell := Vector2i(x, y)
			
			var validation := (
				SkillSystem.validate_skill_geometry(
					unit,
					skill,
					unit.cell,
					cell,
					battle_grid
				)
			)
			
			if validation == SkillSystem.SkillUseResult.SUCCESS:
				cells.append(cell)
				
	return cells

func get_skill_target_at_cell(
	caster: Unit,
	skill: Skill,
	cell: Vector2i
) -> int:
	var valid_targets = get_valid_skill_target_indices(caster, skill)
	
	for target_index in valid_targets:
		if units[target_index].cell == cell:
			return target_index
	
	return -1

func get_valid_skill_target_indices(
	caster: Unit,
	skill: Skill
) -> Array[int]:
	var valid_targets: Array[int] = []
	
	for index in range(units.size()):
		var target = units[index]
		var validation = SkillSystem.validate_unit_target(
			caster,
			target,
			skill,
			battle_grid,
			units
		)
		
		if validation == SkillSystem.SkillUseResult.SUCCESS:
			valid_targets.append(index)
	
	return valid_targets

func get_skill_use_error_message(
	result: SkillSystem.SkillUseResult
) -> String:
	match  result:
		SkillSystem.SkillUseResult.OUT_OF_RANGE:
			return "Alvo fora do alcance da habilidade!"
		SkillSystem.SkillUseResult.INVALID_TARGET_CELL:
			return "Selecione uma célula válida!"
		SkillSystem.SkillUseResult.TARGET_CELL_OCCUPIED:
			return "Esta célula está ocupada!"
		SkillSystem.SkillUseResult.SKILL_NOT_ACCESSIBLE:
			return "Esta habilidade não está disponível para a unidade!"
		SkillSystem.SkillUseResult.INSUFFICIENT_MP:
			return "MP insuficiente!"
		SkillSystem.SkillUseResult.ALREADY_ACTED:
			return "Esta unidade já executou uma ação neste turno!"
		SkillSystem.SkillUseResult.WEAPON_REQUIRED:
			return "Esta habilidade exige uma arma!"
		SkillSystem.SkillUseResult.INCOMPATIBLE_WEAPON:
			return "A arma equipada é incompatível com esta habilidade!"
		SkillSystem.SkillUseResult.SHIELD_REQUIRED:
			return "Esta habilidade exige um escudo!"
		SkillSystem.SkillUseResult.INVALID_TARGET:
			return "Selecione um alvo válido!"
		SkillSystem.SkillUseResult.INVALID_TARGET_TYPE:
			return "Alvo incompatível com a habilidade!"
		SkillSystem.SkillUseResult.TARGET_INACTIVE:
			return "Esta unidade não pode receber a habilidade"
		SkillSystem.SkillUseResult.TARGET_NOT_INCAPACITATED:
			return "O alvo precisa estar incapacitado!"
		SkillSystem.SkillUseResult.UNIT_INACTIVE:
			return "Esta unidade não pode executar ações!"
		SkillSystem.SkillUseResult.STATUS_RESTRICTED:
			return "Esta habilidade está impedida por um efeito de status!"
		SkillSystem.SkillUseResult.LINE_OF_SIGHT_BLOCKED:
			return "A linha de visão da habilidade está obstruída!"
		SkillSystem.SkillUseResult.TRAJECTORY_BLOCKED:
			return "A trajetória da habilidade está obstruída!"
		SkillSystem.SkillUseResult.INVALID_TRAJECTORY:
			return "Trajetória incompatível com a habilidade!"
		SkillSystem.SkillUseResult.ELEVATION_BLOCKED:
			return "A diferença de altura impede a habilidade!"
		_:
			return "Não foi possível utilizar a habilidade!"

func get_attack_geometry_error_message(
	result: CombatGeometry.AttackValidation
) -> String:
	match result:
		CombatGeometry.AttackValidation.OUT_OF_RANGE:
			return "Alvo fora do alcance do ataque!"
		CombatGeometry.AttackValidation.LINE_OF_SIGHT_BLOCKED:
			return "A linha de visão está obstruída!"
		CombatGeometry.AttackValidation.TRAJECTORY_BLOCKED:
			return "A trajetória do ataque está obstruída!"
		CombatGeometry.AttackValidation.INVALID_CELL:
			return "Célula de ataque inválida!"
		CombatGeometry.AttackValidation.ELEVATION_BLOCKED:
			return "A diferença de altura impede o ataque!"
		_:
			return "Não foi possível realizar o ataque!"

func get_item_range_cells(
	unit: Unit,
	item: Consumable
) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	
	if unit == null or battle_grid == null:
		return cells
		
	for x in range(battle_grid.size.x):
		for y in range(battle_grid.size.y):
			var cell := Vector2i(x, y)
			
			var validation := ItemSystem.validate_item_geometry(
				item,
				unit.cell,
				cell,
				battle_grid
			)
			
			if validation == ItemSystem.ItemUseResult.SUCCESS:
				cells.append(cell)
				
	return cells

func get_valid_item_target_indices(
	user: Unit,
	item_id: String
) -> Array[int]:
	var valid_targets: Array[int] = []
	for index in range(units.size()):
		var target = units[index]
		var validation = ItemSystem.validate_item_execution(
			user,
			item_id,
			target,
			battle_supplies,
			battle_grid,
			units
		)
		
		if validation == ItemSystem.ItemUseResult.SUCCESS:
			valid_targets.append(index)
			
	return valid_targets

func draw_item_range() -> void:
	if not can_selected_unit_act():
		return
		
	var unit = units[selected_unit_index]
	
	var item = ItemDatabase.get_item(
		selected_item_id
	) as Consumable
	
	if item == null:
		return
		
	var range_cells = get_item_range_cells(unit, item)
	for cell in range_cells:
		queue_tile_overlay(
			cell,
			Color(0.10, 0.80, 0.75, 0.35),
			Color(0.10, 0.80, 0.75, 0.85),
			1.0
		)
		
	var valid_targets = get_valid_item_target_indices(
		unit, selected_item_id
	)
	for target_index in valid_targets:
		queue_tile_overlay(
			units[target_index].cell,
			Color(0.45, 1.0, 0.50, 0.60),
			Color(0.80, 1.0, 0.85, 1.0),
			2.0
		)

func get_item_use_error_message(
	result: ItemSystem.ItemUseResult
) -> String:
	match result:
		ItemSystem.ItemUseResult.OUT_OF_STOCK:
			return "Este item não está mais disponível!"
		ItemSystem.ItemUseResult.OUT_OF_RANGE:
			return "Alvo fora do alcance do item!"
		ItemSystem.ItemUseResult.INVALID_TARGET:
			return "Selecione um destinatário válido!"
		ItemSystem.ItemUseResult.INVALID_TARGET_TYPE:
			return "Destinatário incompatível com o item!"
		ItemSystem.ItemUseResult.TARGET_INACTIVE:
			return "Esta unidade não pode receber o item!"
		ItemSystem.ItemUseResult.TARGET_NOT_INCAPACITATED:
			return "O destinatário precisa estar incapacitado!"
		ItemSystem.ItemUseResult.NO_EFFECT:
			return "O item não produzirá efeito neste destinatário!"
		ItemSystem.ItemUseResult.ALREADY_ACTED:
			return "Esta unidade já executou uma ação!"
		ItemSystem.ItemUseResult.STATUS_RESTRICTED:
			return "A unidade está impedida de utilizar itens!"
		ItemSystem.ItemUseResult.TARGET_CELL_OCCUPIED:
			return "A célula precisa estar livre para a ressurreição!"
		ItemSystem.ItemUseResult.UNIT_INACTIVE:
			return "Esta unidade não pode executar ações!"
		ItemSystem.ItemUseResult.ELEVATION_BLOCKED:
			return "A diferença de altura impede a utilização do item!"
		ItemSystem.ItemUseResult.INVALID_TARGET_CELL:
			return "Célula de utilização inválida!"
		_:
			return "Não foi possível utilizar o item!"

func format_attack_range(unit: Unit) -> String:
	var min_range = unit.get_min_attack_range()
	var max_range = unit.get_max_attack_range()
	
	if min_range == max_range:
		return str(min_range)
	return "%d - %d" % [min_range, max_range]

func format_unit_attributes(unit: Unit) -> String:
	return ("STR: %d | MAG: %d | VIT: %d\nDEF: %d | RES: %d\nDEX: %d | SPD: %d" % [
		unit.get_attribute(Unit.ATTRIBUTE_STR),
		unit.get_attribute(Unit.ATTRIBUTE_MAG),
		unit.get_attribute(Unit.ATTRIBUTE_VIT),
		unit.get_attribute(Unit.ATTRIBUTE_DEF),
		unit.get_attribute(Unit.ATTRIBUTE_RES),
		unit.get_attribute(Unit.ATTRIBUTE_DEX),
		unit.get_attribute(Unit.ATTRIBUTE_SPD)
	])

func format_unit_statuses(unit: Unit) -> String:
	var lines: Array[String] = []

	lines.append("[b]Status[/b]")

	for instance in unit.get_active_statuses():
		if instance.is_expired():
			continue

		var status = instance.status
		var status_line: String = status.status_name
		var color: Color = get_status_color(status)

		if instance.stack_count > 1:
			status_line += " x%d" % instance.stack_count

		if instance.is_timed():
			if instance.remaining_turns == 1:
				status_line += " — 1 turno"
			else:
				status_line += " — %d turnos" % (
					instance.remaining_turns
				)
		else:
			status_line += " — Indefinido"

		lines.append(
			"[color=#%s]%s[/color]" % [
				color.to_html(false),
				status_line
			]
		)

	if lines.size() == 1:
		lines.append("Nenhum")

	return "\n".join(lines)

func draw_unit_statuses(unit: Unit) -> void:
	if not unit.is_active():
		return
		
	var colors: Array[Color] = []
	
	for instance in unit.get_active_statuses():
		if instance.is_expired():
			continue
			
		var color = get_status_color(instance.status)
		
		if not colors.has(color):
			colors.append(color)
			
	if colors.is_empty():
		return
	
	var center = grid_to_screen(unit.cell)
	var spacing: float = 10.0
	var radius: float = 3.5
	
	var total_width: float = (
		(colors.size() - 1) * spacing
	)
	
	for i in range(colors.size()):
		var position = center + Vector2(
			i * spacing - total_width / 2.0,
			-43.0
		)
		
		draw_circle(
			position,
			radius + 1.0,
			Color("#252525")
		)
		
		draw_circle(
			position,
			radius,
			colors[i]
		)

func _unhandled_input(event: InputEvent) -> void:
	if battle_ended:
		return
	
	if event.is_action_pressed("ui_cancel"):
		if battle_log_panel.visible:
			set_battle_log_visible(false)
			get_viewport().set_input_as_handled()
			return
			
		if (
			skill_panel.visible
			or item_panel.visible
			or current_action_mode != ActionMode.NONE
		):
			clear_action_selection()
			get_viewport().set_input_as_handled()
			return
		
		if current_action_mode == ActionMode.FACING:
			clear_action_selection()
			get_viewport().set_input_as_handled()
			return
	
	if current_action_mode == ActionMode.FACING:
		return
	
	if skill_panel.visible or item_panel.visible:
		return
	
	var previous_selected_index = selected_unit_index
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var mouse_pos = get_local_mouse_position()
			var cell = screen_to_grid(mouse_pos)
			
			if cell.x >= 0 and cell.x < MAP_WIDTH and cell.y >= 0 and cell.y < MAP_HEIGHT:
				if current_action_mode == ActionMode.MOVE:
					handle_move_selection(cell)
					return
				
				if current_action_mode == ActionMode.SKILL:
					handle_skill_target_selection(cell)
					return
				
				if current_action_mode == ActionMode.ITEM:
					handle_item_target_selection(cell)
					return
				
				selected_cell = cell
				
				var clicked_unit_index = get_unit_index_at_cell(cell)
				
				if current_action_mode == ActionMode.ATTACK:
					
					if clicked_unit_index == selected_unit_index:
						current_action_mode = ActionMode.NONE
						selected_unit_index = -1
						print("Modo de ataque cancelado!")						
					elif selected_unit_index == -1:
						log_battle("Selecione uma unidade aliada primeiro!", Color.YELLOW)						
					elif  not is_unit_active(selected_unit_index):
						log_battle("Esta unidade não pode executar ações!", Color.YELLOW)
					elif units[selected_unit_index].has_acted:
						log_battle("Esta unidade já executou uma ação neste turno!", Color.YELLOW)
					elif clicked_unit_index == -1:
						log_battle("Selecione uma unidade inimiga!", Color.YELLOW)
					else:
						var attacker = units[selected_unit_index]
						var target = units[clicked_unit_index]
						
						if target.team == attacker.team or target.team == Team.NEUTRAL:
							log_battle("Selecione uma unidade inimiga!", Color.YELLOW)
						elif not is_unit_active(clicked_unit_index):
							log_battle("Esta unidade não pode ser atacada!", Color.YELLOW)
						elif not attacker.can_perform_basic_attack():
							log_battle("Esta unidade está impedida de atacar!", Color.YELLOW, true)
						else:
							var validation = CombatGeometry.validate_basic_attack_geometry(
								attacker,
								attacker.cell,
								target.cell,
								battle_grid
							)
							
							if validation != CombatGeometry.AttackValidation.SUCCESS:
								log_battle(
									get_attack_geometry_error_message(validation),
									Color.YELLOW,
									true
								)
							else:
								attack(selected_unit_index, clicked_unit_index)
								attacker.has_acted = true
								current_action_mode = ActionMode.NONE				
				#MODO NORMAL: seleção e movimentação
				else:
					if clicked_unit_index != -1:
						#o clique foi em uma unidade
						var clicked_unit = units[clicked_unit_index]
					
						if clicked_unit_index == selected_unit_index:
							selected_unit_index = -1
						elif clicked_unit.team != current_turn_team:
							log_battle("Esta unidade não pertence à equipe do turno atual", Color.YELLOW)
						elif not is_unit_active(clicked_unit_index):
							log_battle("Esta unidade não pode ser selecionada!", Color.YELLOW)						
						else:
							selected_unit_index = clicked_unit_index
							
					else:
						selected_unit_index = -1
				
				if previous_selected_index != selected_unit_index:
					skill_panel.hide()
					item_panel.hide()
				
				update_unit_info()
				update_action_panel()
				queue_redraw()

func handle_move_selection(cell: Vector2i) -> void:
	if not can_select_unit_move():
		clear_action_selection()
		return
	
	var unit = units[selected_unit_index]
	
	if cell == unit.cell:
		log_battle("Selecione uma célula de destino diferente!", Color.YELLOW)
		return
	
	#Revalidação do estado atual da batalha
	movement_search_result = (
		MovementSystem.calculate_reachable_cells(
			unit, 
			unit.get_movement_range(),
			battle_grid,
			units
		)
	)
	
	if is_cell_occupied(cell):
		log_battle("Esta célula já está ocupada!", Color.YELLOW)
		return
	
	if not MovementSystem.can_traverse_cell(
		unit,
		cell,
		battle_grid,
		units
	):
		log_battle("Esta célula está bloqueada!", Color.YELLOW)
		return
	
	var path := movement_search_result.get_path_to(cell)
	
	if path.is_empty():
		log_battle("Destino fora do alcance ou sem caminho válido!", Color.YELLOW)
		return
	
	var movement_cost := movement_search_result.get_cost(cell)
	
	#Executando a movimentação
	unit.face_movement_path(path)
	unit.cell = cell
	unit.has_moved = true
	selected_cell = cell
	print(unit.unit_name, " se moveu para ", cell)
	
	print("Custo de movimento: ", movement_cost)
	print("Caminho: ", path)
	print("Orientação: ", FacingSystem.Direction.keys()[unit.facing])
	
	clear_action_selection()
	update_unit_info()
	queue_redraw()

func handle_skill_target_selection(cell: Vector2i) -> void:
	if not can_selected_unit_act():
		clear_action_selection()
		return
	
	var caster = units[selected_unit_index]
	
	var skill = SkillDatabase.get_skill(selected_skill_id)
	
	if skill == null:
		clear_action_selection()
		return
	
	var target:  SkillTarget
	
	if is_cell_target_skill(skill):
		target = SkillTarget.from_cell(cell)
	else:
		var target_index = get_skill_target_at_cell(caster, skill, cell)
		
		if target_index == -1:
			target_index = get_unit_index_at_cell(cell)
		
		if target_index == -1:
			log_battle("Selecione um alvo válido para a habilidade!", Color.YELLOW, true)
			return
		
		target = SkillTarget.from_unit(units[target_index])
	
	if requires_manual_skill_facing(skill):
		var validation := SkillSystem.validate_skill_use(
			caster,
			selected_skill_id
		)
		
		if validation == SkillSystem.SkillUseResult.SUCCESS:
			validation = SkillSystem.validate_skill_target(
				caster,
				target,
				skill,
				battle_grid,
				units
			)
			
		if validation != SkillSystem.SkillUseResult.SUCCESS:
			log_battle(
				get_skill_use_error_message(validation),
				Color.YELLOW,
				true
			)
			return
			
		begin_facing_selection(target)
		return
	execute_selected_skill(target)

func execute_selected_skill(
	target: SkillTarget
) -> bool:
	if not can_selected_unit_act():
		return false
		
	var caster := units[selected_unit_index]
	
	var result := SkillSystem.execute_skill_target(
		caster,
		selected_skill_id,
		target,
		battle_grid,
		units
	)
	
	if not result.was_executed():
		log_battle(
			get_skill_use_error_message(
				result.validation_result
			),
			Color.YELLOW,
			true
		)
		return false
	
	print_skill_execution_result(result)
	award_skill_experience(caster, result)
	clear_action_selection()
	update_unit_info()
	update_action_panel()
	check_game_over()
	check_victory()
	queue_redraw()

	return true

func handle_item_target_selection(cell: Vector2i) -> void:
	if not can_selected_unit_act():
		clear_action_selection()
		return
		
	var user = units[selected_unit_index]
	
	var validation = ItemSystem.validate_item_use(
		user,
		selected_item_id,
		battle_supplies
	)
	
	if validation != ItemSystem.ItemUseResult.SUCCESS:
		log_battle(
			get_item_use_error_message(validation),
			Color.YELLOW,
			true
		)
		
		clear_action_selection()
		return
		
	var failure: ItemSystem.ItemUseResult = (
		ItemSystem.ItemUseResult.INVALID_TARGET
	)
	
	for target in units:
		if target.cell != cell:
			continue
			
		validation = ItemSystem.validate_item_execution(
			user,
			selected_item_id,
			target,
			battle_supplies,
			battle_grid,
			units
		)
		
		if validation == ItemSystem.ItemUseResult.SUCCESS:
			var result = ItemSystem.execute_item(
				user,
				selected_item_id,
				target,
				battle_supplies,
				battle_grid,
				units
			)
			
			if not result.was_executed():
				
				log_battle(
					get_item_use_error_message(
						result.validation_result
					),
					Color.YELLOW,
					true
				)
				return
				
			print_item_execution_result(result)
			award_item_experience(user, result)
			clear_action_selection()
			update_unit_info()
			update_action_panel()
			check_game_over()
			check_victory()
			queue_redraw()
			return
			
		if (
			failure == ItemSystem.ItemUseResult.INVALID_TARGET
			or validation == ItemSystem.ItemUseResult.NO_EFFECT
		):
			failure = validation
			
	log_battle(
		get_item_use_error_message(failure),
		Color.YELLOW,
		true
	)

func print_skill_execution_result(
	result: SkillExecutionResult
) -> void:
	if not result.was_executed():
		return
	
	var message: String = ""
	
	var context = result.context
	
	if context.skill_target.is_cell_target():
		message = "%s utilizou %s" % [
			context.caster.unit_name,
			context.skill.skill_name
		]
	else:
		message = "%s utilizou %s sobre %s!" % [
			context.caster.unit_name,
			context.skill.skill_name,
			context.selected_target.unit_name
		]	
	
	log_battle(message, Color.LIGHT_BLUE, true)
	
	print_effect_execution_results(context)
	
	print("MP consumido: ", result.mp_spent)
	print(
		"MP restante: ",
		context.caster.mp,
		"/",
		context.caster.max_mp
		)

func print_item_execution_result(
	result: ItemExecutionResult
) -> void:
	if not result.was_executed():
		return
	
	var context = result.context
	
	var message = "%s utilizou %s sobre %s!" % [
		context.caster.unit_name,
		context.item.item_name,
		context.selected_target.unit_name
	]
	
	log_battle(message, Color.LIGHT_BLUE, true)
	
	print_effect_execution_results(context)
	
	message = "%s restantes nos suprimentos: %d" % [
		context.item.item_name,
		battle_supplies.get_quantity(context.item.id)
	]
	
	log_battle(message, Color.LIGHT_GRAY)

func print_effect_execution_results(
	context: EffectExecutionContext
) -> void:
	var message: String = ""
	
	var has_attempted_effect: bool = false
	
	for execution in context.effect_execution_results:
		for effect_result in execution.target_results:
			if effect_result.result_type == SkillEffectResult.ResultType.SKIPPED:
				continue
			
			has_attempted_effect = true
			
			var target_name = effect_result.target.unit_name
			
			match effect_result.result_type:
				SkillEffectResult.ResultType.MISSED:
					log_battle(
						"O efeito errou o %s!" % target_name, 
						Color.LIGHT_GRAY, 
						true
					)
				SkillEffectResult.ResultType.NO_EFFECT:
					log_battle(
						"Nenhum efeito sobre o %s." % target_name, 
						Color.YELLOW, 
						true
					)
				SkillEffectResult.ResultType.FAILED:
					log_battle(
						"O efeito falhou sobre o %s." % target_name, 
						Color.YELLOW, 
						true
					)
			
			if effect_result.damage_applied > 0:
				message = "%s sofreu %d pontos de dano" % [
					target_name,
					effect_result.damage_applied
				]
				log_battle(message, Color.ORANGE, true)
		
			if effect_result.hp_restored > 0:
				message = "%s recuperou %d HP!" % [
					target_name,
					effect_result.hp_restored
				]
				log_battle(message, Color.LIGHT_GREEN, true)
			
			if effect_result.mp_restored > 0:
				message = "%s recuperou %d MP!" % [
					target_name,
					effect_result.mp_restored
				]
				log_battle(message, Color.LIGHT_BLUE, true)
			
			if effect_result.incapacitated_target:
				message =  "%s foi incapacitado!" % target_name
				log_battle(message, Color.TOMATO, true)
		
			if effect_result.revived_target:
				message = "%s retornou ao combate!" % target_name
				log_battle(message, Color.LIGHT_GREEN, true)
			
			if effect_result.applied_status != null:
				var status_name = effect_result.applied_status.status_name
				
				match effect_result.status_application_result:
					StatusSystem.ApplyResult.APPLIED:
						message = "%s recebeu o efeito de %s!" % [
							target_name,
							status_name
						]
					
					StatusSystem.ApplyResult.REFRESHED:
						message = "O efeito de %s em %s foi renovado!" % [
							status_name,
							target_name
						]
					
					StatusSystem.ApplyResult.STACKED:
						message = "%s recebeu uma acumulaçaõ de %s!" % [
							target_name,
							status_name
						]
					
					StatusSystem.ApplyResult.EXTENDED:
						message = "O efeito de %s em %s foi prolongado!" % [
							status_name,
							target_name
						]
				log_battle(message, Color.LIGHT_BLUE, true)
				
			for status in effect_result.removed_statuses:
				message = "%s perdeu o efeito de %s!" % [
					target_name,
					status.status_name
				]
				log_battle(message, Color.LIGHT_BLUE, true)
			
	
	if not has_attempted_effect:
		log_battle(
		"Nenhum destinatário recebeu efeitos.",
		Color.LIGHT_GRAY, true
		)

func print_status_action_result(
	unit: Unit,
	result: StatusActionResult
) -> void:
	if result.damage_applied > 0:
		log_battle(
			"%s sofreu %d pontos de dano por %s!" % [
				unit.unit_name,
				result.damage_applied,
				result.status_name
			],
			Color.ORANGE,
			true
		)
	
	if result.hp_restored > 0:
		log_battle(
			"%s recuperou %d HP por %s!" % [
				unit.unit_name,
				result.hp_restored,
				result.status_name
			],
			Color.LIGHT_GREEN,
			true
		)
	
	if result.incapacitated:
		log_battle(
			unit.unit_name + " foi incapacitado!",
			Color.TOMATO,
			true
		)
		log_battle(
			"Tempo restante para %s: %d turnos!" % [
				unit.unit_name,
				unit.incapacitation_turns
			],
			Color.YELLOW,
			true
		)

func print_combat_forecast(forecast: CombatForecast) -> void:
	if forecast == null:
		print("Previsão inválida!")
		return
		
	print("Precisão: ", forecast.hit_chance, "%")
	print("Dano potencial: ", forecast.potential_damage)
	print("Dano esperado: %.2f" % forecast.expected_damage)
	print(
		"Chance de incapacitação: %.1f%%" % (
			forecast.incapacitation_probability * 100.0
		)
	)
	print("Contra-ataque possível? ",forecast.counterattack_possible)
	print(
		"Chance de contra-ataque: %.1f%%" % (
			forecast.counterattack_probability * 100.0
		)
	)
	print("Precisão do contra-ataque: ", forecast.counterattack_hit_chance,"%")
	print(
		"Dano esperado recebido: %.2f" % (
			forecast.expected_counterattack_damage
		)
	)

func print_ai_candidate(candidate: AIActionCandidate) -> void:
	if candidate == null:
		print("Nenhuma decisão válida!")
		return
	print(
		"Ação: ",
		AIActionCandidate.ActionType.keys()[candidate.action_type]
	)
	print("Destino: ", candidate.get_destination())
	print("Alvo: ", candidate.target_id)
	print("Custo: ", candidate.movement_cost)
	print("Utilidade: %.2f" % candidate.score)
	if candidate.forecast != null:
		print(
			"Posição de ataque: ",
			FacingSystem.AttackPosition.keys()[
				candidate.forecast.attack_position
			]
		)
		print(
			"Dano esperado: %.2f" % (
				candidate.forecast.expected_damage
			)
		)
		print(
			"Risco de dano: %.2f" % (
				candidate.forecast.expected_counterattack_damage
			)
		)

func print_exposure_forecast(
	forecast: AIExposureForecast
) -> void:
	if forecast == null:
		print("Previsão inválida!")
		return
		
	print("Ameaças: ", forecast.threat_count)
	print("Dano máximo: ", forecast.maximum_damage)
	print("Dano esperado: %.3f" % forecast.expected_damage)
	print("Chance de incapacitação: %.2f%%" % (
		forecast.incapacitation_probability * 100.0
	))
	for attacker_id in forecast.hit_chances:
		print(
			attacker_id,
			" | Precisão: ",
			forecast.hit_chances[attacker_id],
			"% | Dano: ",
			forecast.potential_damages[attacker_id],
			" | Origem: ",
			forecast.best_attack_positions[attacker_id]
		)

func update_unit_info(unit_index: int = -1):
	var index_to_display = selected_unit_index if unit_index == -1 else unit_index
	
	if index_to_display == -1:
		name_label.text = "Nenhuma unidade"
		team_label.text = "Equipe: —"
		hp_label.text = "HP: —"
		class_label.text = ""
		mp_label.text = ""
		weapon_label.text = ""
		attack_range_label.text = ""
		movement_range_label.text = ""
		class_power_label.text = ""
		attributes_label.text = ""
		global_level_label.text = ""
		class_level_label.text = ""
		experience_label.text = ""
		status_text.hide()
		return
	
	var unit = units[index_to_display]
	name_label.text = unit.unit_name
	
	match unit.team:
		Team.ALLIES:
			team_label.text = "Equipe: Aliados"
		Team.ENEMIES:
			team_label.text = "Equipe: Inimigos"
		Team.NEUTRAL:
			team_label.text = "Equipe: Neutros"
		_:
			team_label.text = "Equipe: Desconhecida"
	
	hp_label.text = "HP: %d / %d" % [unit.hp, unit.max_hp	]
	
	class_label.text = "Classe: " + unit.get_class_display_name()
	mp_label.text = "MP: %d / %d" % [unit.mp, unit.max_mp]
	weapon_label.text = "Arma: " + unit.get_weapon_display_name()
	attack_range_label.text = "Alcance: " + format_attack_range(unit)
	movement_range_label.text = "Movimentação: %d" % unit.get_movement_range()
	class_power_label.text = "Poder da classe: %d" % unit.get_class_attack_power()
	attributes_label.text = format_unit_attributes(unit)
	status_text.show()
	var status_text_formatado = format_unit_statuses(unit)
	if status_text.text != status_text_formatado:
		status_text.text = status_text_formatado
	
	if unit.has_class():
		global_level_label.text = "Nível Global: %d" % unit.global_level
		class_level_label.text = "Nível de Classe: %d" % unit.get_current_class_level()
		experience_label.text = "XP: %d / %d" % [
			unit.experience,
			unit.get_required_experience()
		]
	else:
		global_level_label.text = "Nível Global: -"
		class_level_label.text = "Nível de classe: -"
		experience_label.text = "XP: -"

func update_turn_info() -> void:
	if current_turn_team == Team.ALLIES:
		turn_label.text = "TURNO DOS ALIADOS"
	elif current_turn_team == Team.ENEMIES:
		turn_label.text = "TURNO DOS INIMIGOS"
	else:
		turn_label.text = "TURNO NEUTRO"	

func update_action_panel() -> void:
	var can_act = can_selected_unit_act()
	
	var selecting_target = is_target_selection_mode()
	
	new_turno_button.disabled = (
		battle_ended
		or current_turn_team != Team.ALLIES
		or current_action_mode == ActionMode.FACING
	)
	
	action_panel.visible = ( can_act and not selecting_target)
	
	move_button.disabled = not can_select_unit_move()
	attack_button.disabled = not can_selected_unit_attack()
	skills_button.disabled = not can_act
	wait_button.disabled = not can_act
	items_button.disabled = not can_selected_unit_use_items()
	
	if not can_act or selecting_target:
		skill_panel.hide()
		item_panel.hide()
		
		if current_action_mode == ActionMode.FACING:
			update_facing_panel_position()
			
		return
	
	var unit = units[selected_unit_index]
	
	skills_button.disabled = (
		unit.has_action_restriction(StatusEffect.ActionRestriction.TECHNIQUE)
		and unit.has_action_restriction(StatusEffect.ActionRestriction.MAGIC)
	)
	
	action_title_label.text = (
		"Ações - " + unit.unit_name
	)
	
	update_action_panel_position()
	
	if skill_panel.visible:
		update_skill_panel_position()
	elif item_panel.visible:
		update_item_panel_position()

func clear_action_selection() -> void:
	current_action_mode = ActionMode.NONE
	selected_skill_id = ""
	selected_item_id = ""
	movement_search_result = null
	pending_facing_skill_target = null
	
	skill_panel.hide()
	item_panel.hide()
	facing_panel.hide()
	
	update_action_panel()
	queue_redraw()

func finish_wait_action(
	unit: Unit
) -> void:
	unit.has_moved = true
	unit.has_acted = true
	
	log_battle(unit.unit_name+ " encerrou suas ações.")
	
	selected_unit_index = -1
	selected_cell = Vector2i(-1, -1)
	
	clear_action_selection()
	
	update_unit_info()
	update_action_panel()
	queue_redraw()

func requires_manual_skill_facing(
	skill: Skill
) -> bool:
	if skill == null:
		return false
	
	if skill.target_type == Skill.TargetType.SELF:
		return true
	
	if skill.area != null:
		if skill.area.origin == SkillArea.AreaOrigin.CASTER:
			return true
	
	return false


func is_cell_target_skill(skill: Skill) -> bool:
	if skill == null:
		return false
	
	return skill.target_type in [
		Skill.TargetType.EMPTY_CELL,
		Skill.TargetType.ANY_CELL
	]

func draw_movement_range() -> void:
	if not can_select_unit_move():
		return
	
	if movement_search_result == null:
		return
	
	# Destinos válidos
	for cell in movement_search_result.destinations:
		queue_tile_overlay(
			cell,
			Color(0.2, 0.7, 1.0, 0.25),
			Color(0.2, 0.7, 1.0, 0.85),
			2.0
		)
	# Células que podem ser atravessadas
	for cell in movement_search_result.costs.keys():
		if cell == movement_search_result.origin:
			continue
			
		if movement_search_result.can_end_at(cell):
			continue
			
		queue_tile_overlay(
			cell,
			Color(0.2, 0.7, 1.0, 0.05),
			Color(0.2, 0.7, 1.0, 0.85),
			2.0
		)
		
	draw_movement_path_preview()

func draw_movement_path_preview() -> void:
	if movement_search_result == null:
		return
		
	var path := movement_search_result.get_path_to(
		hovered_cell
	)
	
	if path.is_empty():
		return
		
	for i in range(1, path.size()):
		queue_tile_overlay(
			path[i],
			Color(1.0, 0.8, 0.25, 0.40),
			Color(1.0, 0.85, 0.35, 1.0),
			2.0
		)

func update_hovered_unit_info() -> void:
	if current_action_mode == ActionMode.FACING:
		update_unit_info()
		return
	
	var unit_index = get_unit_index_at_cell(hovered_cell)
	update_unit_info(unit_index)

func begin_team_status_turn(team: Team) -> void:
	for unit in units:
		if unit.team != team:
			continue
		
		var results = StatusSystem.begin_unit_turn(unit)
		
		for result in results:
			print_status_action_result(unit, result)

func end_team_status_turn(team: Team) -> void:
	for unit in units:
		if unit.team != team:
			continue
		
		var expirations = StatusSystem.end_unit_turn(unit)
		
		for expiration in expirations:
			log_battle(
				"%s: o efeito de  %s expirou!" % [
					unit.unit_name,
					expiration.instance.status.status_name
				],
				Color.LIGHT_BLUE
			)
			for result in expiration.action_results:
				print_status_action_result(unit, result)
		
	check_game_over()
	check_victory()

func reset_turn() ->void:
	if battle_ended:
		return

	if current_turn_team != Team.ALLIES:
		return
	
	end_team_status_turn(Team.ALLIES)
	
	if battle_ended:
		return
	
	print("Encerrando turno de Aliados!")
	start_turn(Team.ENEMIES)

func start_turn(team: Team) -> void:
	if battle_ended:
		return
	current_turn_team = team
	
	match current_turn_team:
		Team.ALLIES:
			log_battle("--- Turno dos Aliados ---", Color.LIGHT_BLUE)
		Team.ENEMIES:
			log_battle("--- Turno dos Inimigos ---", Color.SALMON)
	
	clear_action_selection()
	
	selected_unit_index = -1
	selected_cell = Vector2i(-1, -1)
	
	var message : String = ""
	
	for i in range(units.size()):
		if units[i].team == current_turn_team:
			units[i].has_moved = false
			units[i].has_acted = false
			
			if is_alive(i) and is_incapacitated(i):
				units[i].incapacitation_turns -= 1
				message = "%s possui %d turno(s) antes da morte!" % [
					units[i].unit_name,
					units[i].incapacitation_turns
				]
				log_battle(message, Color.YELLOW)
				
				if units[i].incapacitation_turns <= 0:
					units[i].is_alive = false
					units[i].clear_statuses()
					
					message = (
						units[i].unit_name + " morreu definitivamente!"
					)
					log_battle(message, Color.TOMATO)
			
	begin_team_status_turn(current_turn_team)
	check_game_over()
	check_victory()
	
	if battle_ended:
		return
	
	update_unit_info()
	update_turn_info()
	update_action_panel()
	queue_redraw()
	
	if current_turn_team == Team.ENEMIES:
		run_enemy_turn()

func initialize_ai_profiles() -> void:
	for unit in units:
		match unit.id:
			"enemy_01":
				unit.ai_profile = preload(
					"res://data/ai_profiles/aggressive.tres"
				)
			"enemy_02":
				unit.ai_profile = preload(
					"res://data/ai_profiles/defensive.tres"
				)
			"enemy_03":
				unit.ai_profile = preload(
					"res://data/ai_profiles/cautious.tres"
				)

func find_ai_target_index(target_id: String) -> int:
	for i in range(units.size()):
		if units[i].id == target_id:
			return i
	return -1

func execute_ai_candidate(
	actor_index: int,
	candidate: AIActionCandidate
) -> bool:
	if candidate == null or battle_ended:
		return false
		
	if actor_index < 0 or actor_index >= units.size():
		return false
		
	var actor := units[actor_index]
	
	if not actor.is_active() or actor.has_acted:
		return false
	
	if current_turn_team != actor.team:
		return false
		
	if candidate.actor_id != actor.id:
		return false
		
	if candidate.origin != actor.cell:
		return false
		
	var destination := candidate.get_destination()
	var target_index: int = -1
	# Validação do tipo de ação.
	match candidate.action_type:
		AIActionCandidate.ActionType.WAIT:
			if candidate.requires_movement():
				return false
		AIActionCandidate.ActionType.MOVE:
			if not candidate.requires_movement():
				return false
		AIActionCandidate.ActionType.BASIC_ATTACK:
			if not actor.can_perform_basic_attack():
				return false
			target_index = find_ai_target_index(
				candidate.target_id
			)
			if target_index == -1:
				return false
				
			var target := units[target_index]
			
			if not target.is_active():
				return false
				
			if not actor.is_enemy_of(target):
				return false
				
			if target.team != Team.ALLIES:
				return false
				
			var validation := (
				CombatGeometry.validate_basic_attack_geometry(
					actor,
					destination,
					target.cell,
					battle_grid
				)
			)
			if validation != CombatGeometry.AttackValidation.SUCCESS:
				return false
		_:
			return false
			
	# Validação do deslocamento planejado.
	var validated_path: Array[Vector2i] = []
	
	if candidate.requires_movement():
		if actor.has_moved:
			return false
			
		if not actor.can_perform_movement():
			return false
			
		var movement_result := (
			MovementSystem.calculate_reachable_cells(
				actor,
				actor.get_movement_range(),
				battle_grid,
				units
			)
		)
		
		validated_path = movement_result.get_path_to(
			destination
		)
		
		if validated_path.is_empty():
			return false
			
		if validated_path != candidate.path:
			return false
			
		if movement_result.get_cost(destination) != candidate.movement_cost:
			return false
	# Execução do deslocamento.
	if candidate.requires_movement():
		actor.face_movement_path(validated_path)
		actor.cell = destination
		actor.has_moved = true
		print(
			actor.unit_name,
			" se moveu para ",
			destination
		)
		print("Custo de movimento: ", candidate.movement_cost)
		print("Caminho: ", validated_path)
		print(
			"Orientação: ",
			FacingSystem.Direction.keys()[actor.facing]
		)
	# Execução da ação.
	match candidate.action_type:
		AIActionCandidate.ActionType.BASIC_ATTACK:
			attack(actor_index, target_index)
		AIActionCandidate.ActionType.WAIT, \
		AIActionCandidate.ActionType.MOVE:
			actor.facing = candidate.final_facing
			print(
				actor.unit_name,
				" aguardou voltado para ",
				FacingSystem.Direction.keys()[actor.facing]
			)
	
	actor.has_acted = true
	
	queue_redraw()
	return true

func execute_tactical_enemy_turn(
	enemy_index: int
) -> bool:
	var enemy := units[enemy_index]
	
	if not enemy.is_active() or enemy.has_acted:
		return false
		
	# Geração das decisões.
	var candidates := TacticalAI.generate_candidates(
		enemy,
		battle_grid,
		units,
		Team.ALLIES
	)
	
	# Avaliação das decisões.
	TacticalAI.score_candidates(
		enemy,
		candidates,
		units,
		battle_grid,
		COUNTERATTACK_CHANCE
	)
	
	TacticalAI.score_approach_candidates(
		enemy,
		candidates,
		units,
		battle_grid,
		Team.ALLIES,
		TacticalAI.resolve_profile(enemy)
	)
	
	var best_without_exposure := TacticalAI.choose_best_candidate(candidates)
	
	if best_without_exposure != null:
		print("--- Melhor decisão antes da exposição ---")
		print_ai_candidate(best_without_exposure)
	
	TacticalAI.score_exposure_candidates(
		enemy,
		candidates,
		units,
		battle_grid,
		Team.ALLIES,
		TacticalAI.resolve_profile(enemy)
	)
	
	if best_without_exposure != null:
		print("--- Decisão anterior após avaliar exposição ---")
		print_ai_candidate(best_without_exposure)
		print("Dano por exposição: %.2f" % (
			best_without_exposure.exposure_expected_damage
		))
		print("Risco de incapacitação: %.2f%%" % (
			best_without_exposure.exposure_incapacitation_probability
			* 100.0
		))
		print("Penalidade: %.2f" % (
			best_without_exposure.exposure_penalty
		))
	
	# Verificação de oportunidades ofensivas.
	var has_attack_candidate: bool = false
	for candidate in candidates:
		if candidate == null or candidate.score == -INF:
			continue
		if candidate.action_type == AIActionCandidate.ActionType.BASIC_ATTACK:
			has_attack_candidate = true
			break
			
	# Fallback temporário para a IA anterior.
	if not has_attack_candidate and enemy.can_perform_basic_attack():
		print(
			"[IA] ", enemy.unit_name,
			": sem oportunidade ofensiva imediata."
		)
		print("[IA] Avaliando aproximação estratégica.")

	# Seleção da melhor decisão.
	var best := TacticalAI.choose_best_candidate(
		candidates
	)
	
	if best == null:
		return false
	
	if best.action_type == AIActionCandidate.ActionType.WAIT:
		var offensive_candidates: Array[AIActionCandidate] = []
		for candidate in candidates:
			if candidate == null:
				continue
			if candidate.action_type != AIActionCandidate.ActionType.BASIC_ATTACK:
				continue
			if candidate.score == -INF:
				continue
			offensive_candidates.append(candidate)
		var best_attack := TacticalAI.choose_best_candidate(
			offensive_candidates
		)
		if best_attack != null:
			print("--- Melhor ataque descartado ---")
			print_ai_candidate(best_attack)
			print(
				"Utilidade de aguardar: %.2f" % best.score
			)
	
	var profile := TacticalAI.resolve_profile(enemy)
	print("================================")
	print("[Utility AI] ", enemy.unit_name)
	print("Perfil: ", profile.display_name)
	print("Candidatos avaliados: ", candidates.size())
	print(
		"Ação escolhida: ",
		AIActionCandidate.ActionType.keys()[best.action_type]
	)
	print("Destino: ", best.get_destination())
	print("Alvo: ", best.target_id)
	print("Utilidade: %.2f" % best.score)

	if best.forecast != null:
		print(
			"Posição de ataque: ",
			FacingSystem.AttackPosition.keys()[
				best.forecast.attack_position
			]
		)
		print(
			"Dano esperado: %.2f" % (
				best.forecast.expected_damage
			)
		)
		print(
			"Risco de dano: %.2f" % (
				best.forecast.expected_counterattack_damage
			)
		)		
		
	print("Dano esperado por exposição: %.2f" % (
		best.exposure_expected_damage
	))
	print("Risco de incapacitação por exposição: %.2f%%" % (
		best.exposure_incapacitation_probability * 100.0
	))
	print("Penalidade por exposição: %.2f" % (
		best.exposure_penalty
	))	
	print("Utilidade sem exposição: %.2f" % (
		best.score + best.exposure_penalty
	))
	
	print("Progresso estratégico: ", best.approach_progress)
	print("Utilidade estratégica: %.2f" % best.approach_utility)	
		
	print("================================")
	
	return execute_ai_candidate(
		enemy_index,
		best
	)

func run_enemy_turn() ->void:
	if battle_ended:
		return
	print("Iniciando turno dos inimigos")
	
	for i in range(units.size()):
		if units[i].team == Team.ENEMIES and is_unit_active(i):
			var enemy = units[i]
			
			if use_tactical_ai:
				if execute_tactical_enemy_turn(i):
					if battle_ended:
						return
					continue
			
			var target_index = find_nearest_ally(enemy.cell)
						
			if target_index != -1:
				#inimigo escolhe o alvo
				var target = units[target_index]
				print(
					enemy.unit_name,
					" escolheu ",
					target.unit_name,
					" como alvo!"
				)
				# Busca uma posição dentro do alcance da arma
				if (
					enemy.can_perform_movement()
					and not enemy.has_moved
					and not enemy.has_acted
				):
					var movement_result := (
						MovementSystem.calculate_reachable_cells(
							enemy,
							enemy.get_movement_range(),
							battle_grid,
							units
						)
					)
					var destination := find_best_move(enemy, target.cell, movement_result)
					
					if destination != enemy.cell:
						var path := movement_result.get_path_to(
							destination
						)
						
						if not path.is_empty():							
							var movement_cost := movement_result.get_cost(
								destination
							)
							
							enemy.face_movement_path(path)
							enemy.cell = destination
							enemy.has_moved = true
							
							print(
								enemy.unit_name,
								" se moveu para ",
								destination
							)
							print("Custo de movimento: ", movement_cost)
							print("Caminho: ", path)
							print("Orientação: ", FacingSystem.Direction.keys()[enemy.facing])
					
				if not enemy.can_perform_basic_attack():
					print(enemy.unit_name," está impedido de atacar!")
				elif can_attack(enemy, target):
					print(enemy.unit_name, " está ao alcance do ataque!")
					attack(i, target_index)
					if battle_ended:
						return
				else:
					var validation := (
						CombatGeometry.validate_basic_attack_geometry(
							enemy,
							enemy.cell,
							target.cell,
							battle_grid
						)
					)
					
					print(
						enemy.unit_name,
						": ",
						get_attack_geometry_error_message(validation)
					)
			else:
				print(enemy.unit_name, " não encontrou aliados!")	
	
	print("Turno dos inimigos concluído!")
	
	end_team_status_turn(Team.ENEMIES)
	
	if battle_ended:
		return
	
	start_turn(Team.ALLIES)

func find_nearest_ally(enemy_cell: Vector2i) -> int:
	var nearest_ally_index = -1
	var shortest_distance = 999999
	
	for i in range(units.size()):
		if units[i].team == Team.ALLIES and is_unit_active(i):
			var ally_cell : Vector2i = units[i].cell
			var distance = grid_distance(enemy_cell, ally_cell)
			
			if distance < shortest_distance:
				shortest_distance = distance
				nearest_ally_index = i
	
	return nearest_ally_index

func find_best_move(
	enemy: Unit,
	target_cell: Vector2i,
	movement_result: MovementSearchResult
) -> Vector2i:
	var origin := enemy.cell
	
	if not enemy.is_active():
		return origin
	
	if enemy.has_moved or enemy.has_acted:
		return origin
	
	if not enemy.can_perform_movement():
		return origin
		
	if movement_result == null:
		return origin
	
	# Verifica se já existe uma posição válida de ataque.
	if (
		CombatGeometry.validate_basic_attack_geometry(
			enemy,
			origin,
			target_cell,
			battle_grid
		)
		== CombatGeometry.AttackValidation.SUCCESS
	):
		return origin
	
	# Procura uma posição alternativa de ataque.
	var best_attack_cell := origin
	var best_attack_cost: int = 2147483647
	
	for candidate_cell in movement_result.destinations:
		var validation := (
			CombatGeometry.validate_basic_attack_geometry(
				enemy,
				candidate_cell,
				target_cell,
				battle_grid
			)
		)
		
		if validation != CombatGeometry.AttackValidation.SUCCESS:
			continue
			
		var candidate_cost := movement_result.get_cost(
			candidate_cell
		)
		
		if candidate_cost < best_attack_cost:
			best_attack_cost = candidate_cost
			best_attack_cell = candidate_cell
		
	if best_attack_cell != origin:
		return best_attack_cell
	
	var min_range := enemy.get_min_attack_range()
	var max_range := enemy.get_max_attack_range()
	
	var distance := grid_distance(
		origin,
		target_cell
	)
	
	var best_gap := absi(
		distance - clampi(distance, min_range, max_range)
	)
	
	var best_cell := origin
	var best_cost: int = 0
	
	# Já está ao alcance do alvo
	if best_gap == 0:
		return origin
		
	for candidate_cell in movement_result.destinations:
		var candidate_distance := grid_distance(
			candidate_cell,
			target_cell
		)
		
		var candidate_gap := absi(
			candidate_distance - clampi(
				candidate_distance,
				min_range,
				max_range
			)
		)
		
		var candidate_cost := movement_result.get_cost(
			candidate_cell
		)
		
		if (
			candidate_gap < best_gap
			or (
				candidate_gap == best_gap
				and candidate_cost < best_cost
			)
		):
			best_gap = candidate_gap
			best_cell = candidate_cell
			best_cost = candidate_cost
	
	return best_cell

func can_attack(attacker: Unit, target: Unit) -> bool:
	if attacker == null or target == null:
		return false
	
	if not attacker.can_perform_basic_attack():
		return false
	
	if not target.is_active():
		return false
	
	return (
		CombatGeometry.validate_basic_attack_geometry(
			attacker,
			attacker.cell,
			target.cell,
			battle_grid
		)
		== CombatGeometry.AttackValidation.SUCCESS
	)

func can_selected_unit_act() -> bool:
	if battle_ended:
		return false
	
	if current_turn_team != Team.ALLIES:
		return false
	
	if selected_unit_index < 0:
		return false
	
	if selected_unit_index >= units.size():
		return false
	
	var unit = units[selected_unit_index]
	 
	return ( 
		unit.team == current_turn_team 
		and unit.is_active()
		and not unit.has_acted
		)

func can_selected_unit_use_items() -> bool:
	if not can_selected_unit_act():
		return false
	var unit = units[selected_unit_index]
	for item_id in battle_supplies.get_item_ids():
		if ItemSystem.can_use_item(
			unit, item_id, battle_supplies
		):
			return true
	return false

func can_select_unit_move() -> bool:
	if not can_selected_unit_act():
		return false
	
	var unit = units[selected_unit_index]
	
	return (
		not unit.has_moved
		and unit.can_perform_movement()
	)

func can_selected_unit_attack() -> bool:
	if not can_selected_unit_act():
		return false

	var unit = units[selected_unit_index]

	return unit.can_perform_basic_attack()

func attack(attacker_index:int, target_index: int) -> void:
	if not is_unit_active(attacker_index):
		return
	
	if not is_unit_active(target_index):
		return
	
	var  attacker = units[attacker_index]
	var target = units[target_index]
	var counterattack_performed: bool = false
	var message : String = ""
	
	if not can_attack(attacker, target):
		return
	
	#Orientação do atacante
	attacker.face_cell(target.cell)
	
	var counterattack_position_allowed = CombatGeometry.is_counterattack_position_allowed(
		attacker,
		target
	)
	
	#Ataque inicial		
	var attacker_result: AttackResult = resolve_attack_damage(attacker_index, target_index)
	var defender_result: AttackResult = AttackResult.MISSED
	
	# Contra-ataque
	if is_unit_active(target_index) and can_attack(target, attacker):
		if not counterattack_position_allowed:
			print(
				"[Contra-ataque] ", target.unit_name,
				": impedido por ataque pela retaguarda!"
			)
		elif roll_to_counterattack():
			counterattack_performed = true
			message = (target.unit_name + " realizou um contra-ataque!")
			log_battle(message, Color.WHITE, true)
			defender_result = resolve_counterattack_damage(
				target_index,
				attacker_index
			)
	
	#Ataque adicional por velocidade
	if is_unit_active(attacker_index) and is_unit_active(target_index):
		if (
			attacker.has_speed_advantage(target)
			and can_attack(attacker, target)
		):
			message = attacker.unit_name + " realizou um ataque adicional!"
			log_battle(message, Color.WHITE, true)
			attacker_result = merge_attack_results(
				attacker_result,
				resolve_counterattack_damage(attacker_index, target_index) 				
				)			
		elif (
			counterattack_performed 
			and target.has_speed_advantage(attacker)
			and can_attack(target, attacker)
		):
			message = target.unit_name + " realizou um ataque adicional!"
			log_battle(message, Color.WHITE, true)
			defender_result = merge_attack_results(defender_result, resolve_attack_damage(target_index, attacker_index))
	
	#Distribuição de experiência
	award_attack_experience(attacker, attacker_result)
	if counterattack_performed:
		award_attack_experience(target, defender_result, true)
	
	#finalização do combate
	update_unit_info(target_index)
	check_game_over()
	check_victory()

func is_alive(unit_index: int) -> bool:
	return units[unit_index].is_alive

func is_incapacitated(unit_index: int) -> bool:
	return units[unit_index].is_incapacitated

func is_unit_active(unit_index: int) -> bool:
	return units[unit_index].is_active()	

func is_target_selection_mode() -> bool:
	return current_action_mode in [
		ActionMode.ATTACK,
		ActionMode.SKILL,
		ActionMode.MOVE,
		ActionMode.ITEM,
		ActionMode.FACING
	]

func roll_to_hit(
	attacker: Unit,
	defender: Unit
) -> bool:
	var hit_chance = CombatGeometry.calculate_hit_chance(
		attacker,
		defender,
		attacker.get_weapon_damage_type(),
		battle_grid
	)
	print(
		"[Precisão] ", attacker.unit_name,
		" -> ", defender.unit_name,
		": ",hit_chance, "%"
	)
	var roll = randi_range(1, 100)
	
	return roll <= hit_chance

func roll_to_counterattack()-> bool:
	var roll = randi_range(1, 100)
	return roll <= COUNTERATTACK_CHANCE

func resolve_attack_damage(attacker_index: int, target_index: int) -> AttackResult:
	var attacker = units[attacker_index]
	var target = units[target_index]
	var result : AttackResult = AttackResult.MISSED
	var message: String = ""
	
	if roll_to_hit(attacker, target):
		var damage = attacker.calculate_attack_damage(target)
		var damage_applied = target.take_damage(damage, attacker.get_weapon_damage_type())
		
		if damage_applied > 0:
			result = AttackResult.DAMAGED
			message = "%s atacou %s causando %d pontos de dano!" % [
				attacker.unit_name,
				target.unit_name,
				damage_applied
			]
			log_battle(message, Color.ORANGE, true)
		else:
			result = AttackResult.NO_DAMAGE
			message = "%s atacou %s, mas não causou dano!" % [
				attacker.unit_name,
				target.unit_name
			]
			log_battle(message, Color.LIGHT_GRAY, true)
		
		if damage_applied > 0 and target.is_incapacitated:
			result = AttackResult.INCAPACITATED
			log_battle(target.unit_name + " foi incapacitado!", Color.RED, true)
			message = (
				"Tempo restante para "+
				target.unit_name + ": " +
				str(target.incapacitation_turns) +
				" turnos!"
			)
			log_battle(message, Color.YELLOW,true)
			
	else:
		message = (
			attacker.unit_name +
			" atacou "+
			target.unit_name +
			", mas errou o ataque!"
		)
		log_battle(message, Color.LIGHT_GRAY, true)
	return result

func resolve_counterattack_damage(
	attacker_index: int,
	target_index: int
) -> AttackResult:
	var attacker := units[attacker_index]
	var target := units[target_index]
	
	# Preserva a orientação anterior.
	var previous_facing := attacker.facing
	
	print(
		"[Contra-ataque] Orientação original: ",
		FacingSystem.Direction.keys()[previous_facing]
	)
	
	# Direciona-se temporariamente ao adversário.
	attacker.face_cell(target.cell)
	
	print(
		"[Contra-ataque] Orientação temporária: ",
		FacingSystem.Direction.keys()[attacker.facing]
	)
	
	# Resolve o contra-ataque.
	var result := resolve_attack_damage(
		attacker_index,
		target_index
	)
	
	# Restaura a orientação anterior.
	attacker.facing = previous_facing
	
	print(
		"[Contra-ataque] Orientação restaurada: ",
		FacingSystem.Direction.keys()[attacker.facing]
	)
	
	return result

func get_attack_range_cells(unit: Unit) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	
	if unit == null or battle_grid == null:
		return cells
	
	for x in range(battle_grid.size.x):
		for y in range(battle_grid.size.y):
			var cell = Vector2i(x,y)
			
			var validation = CombatGeometry.validate_basic_attack_geometry(
				unit,
				unit.cell,
				cell,
				battle_grid
			)
			
			if validation == CombatGeometry.AttackValidation.SUCCESS:
				cells.append(cell)
	
	return cells

func merge_attack_results(
	first_result: AttackResult,
	second_result: AttackResult
) -> AttackResult:
	if second_result > first_result:
		return second_result
	return first_result

func award_attack_experience(
	unit: Unit,
	result: AttackResult,
	is_counterattack: bool = false
) -> void:
	if not unit.has_class():
		return
	
	var successful:bool = (
		result == AttackResult.DAMAGED
		or result == AttackResult.INCAPACITATED
	)
	
	var incapacitated_target: bool = (
		result == AttackResult.INCAPACITATED
	)
	
	var reward = ExperienceSystem.calculate_attack_experience(
		successful,
		incapacitated_target,
		is_counterattack
	)
	award_experience(unit, reward)

func award_skill_experience(
	unit: Unit,
	result: SkillExecutionResult
) -> void:
	var reward = ExperienceSystem.calculate_skill_experience(result)
	award_experience(unit, reward)

func award_item_experience(
	unit: Unit,
	result: ItemExecutionResult
) -> void:
	
	var reward = ExperienceSystem.calculate_item_experience(
		result
	)
	
	award_experience(unit, reward)


func award_experience(unit: Unit, reward: int) -> void:
	if not unit.has_class():
		return
	
	if reward <= 0:
		return
	
	var message: String = ""
	
	var levels_gained = unit.gain_experience(reward)
	message = unit.unit_name + " recebeu " + str(reward) + " XP!"
	log_battle(message, Color.LIGHT_YELLOW, true)
	
	if levels_gained > 0:
		message = "%s subiu %d nível(is)! Nível atual: %d" % [
			unit.unit_name,
			levels_gained,
			unit.global_level
		]
		log_battle(message, Color.GOLD, true)

func log_battle(
	message: String,
	color: Color = Color.WHITE,
	notify: bool = false
) -> void:
	print(message)
	battle_log_panel.add_message(message, color)
	
	if notify:
		batlle_notification_panel.add_notification(message, color)

func check_game_over()-> void:
	if battle_ended: 
		return
	
	var active_allies = 0
	
	for i in range(units.size()):
		if units[i].team == Team.ALLIES and is_unit_active(i):
			active_allies += 1
	
	if active_allies == 0:
		battle_ended = true
		clear_action_selection()
		selected_unit_index = -1
		selected_cell = Vector2i(-1,-1)
		
		new_turno_button.disabled = true
		attack_button.disabled = true
		
		log_battle("================================")
		log_battle("GAME OVER!", Color.RED)
		log_battle("Todos os aliados foram derrotados!")
		log_battle("================================")
		
		battle_result_panel.show_defeat()
		
		update_unit_info()
		update_action_panel()
		queue_redraw()

func check_victory()-> void:
	if battle_ended:
		return
		
	var active_enemies = 0
	
	for i in range(units.size()):
		if units[i].team == Team.ENEMIES and is_unit_active(i):
			active_enemies += 1
	
	if active_enemies == 0:
		battle_ended = true
		clear_action_selection()
		selected_unit_index = -1
		selected_cell = Vector2i(-1,-1)
		
		new_turno_button.disabled = true
		attack_button.disabled = true
		
		log_battle("================================")
		log_battle("VITÓRIA!", Color.GOLD)
		log_battle("Todos os inimigos foram derrotados!")
		log_battle("================================")
		
		battle_result_panel.show_victory()
		
		update_unit_info()
		update_action_panel()
		queue_redraw()
	
func test_tactical_ai_candidates() -> void:

	var origin := Vector2i(1, 1)

	var movement_path: Array[Vector2i] = [
		Vector2i(1, 1),
		Vector2i(2, 1)
	]

	var wait_candidate := AIActionCandidate.new(
		"enemy_01",
		AIActionCandidate.ActionType.WAIT,
		origin,
		[origin],
		0,
		FacingSystem.Direction.SOUTH
	)

	var move_candidate := AIActionCandidate.new(
		"enemy_01",
		AIActionCandidate.ActionType.MOVE,
		origin,
		movement_path,
		1,
		FacingSystem.Direction.EAST
	)

	var attack_candidate := AIActionCandidate.new(
		"enemy_01",
		AIActionCandidate.ActionType.BASIC_ATTACK,
		origin,
		[
			Vector2i(1, 1),
			Vector2i(2, 1),
			Vector2i(3, 1)
		],
		2,
		FacingSystem.Direction.EAST,
		"hero"
	)

	wait_candidate.score = 0.0
	move_candidate.score = 5.0
	attack_candidate.score = 10.0

	var candidates: Array[AIActionCandidate] = [
		wait_candidate,
		move_candidate,
		attack_candidate
	]

	print("--- Representação das decisões ---")

	for candidate in candidates:
		print(
			AIActionCandidate.ActionType.keys()[candidate.action_type],
			" | Destino: ", candidate.get_destination(),
			" | Movimento: ", candidate.requires_movement(),
			" | Custo: ", candidate.movement_cost,
			" | Utilidade: ", candidate.score
		)

	print("--- Seleção por utilidade ---")

	var best := TacticalAI.choose_best_candidate(candidates)

	print(
		"Melhor ação: ",
		AIActionCandidate.ActionType.keys()[best.action_type]
	)

	print("Alvo: ", best.target_id)
	print("Destino: ", best.get_destination())

	print("--- Desempate por custo de movimento ---")

	attack_candidate.score = 5.0

	best = TacticalAI.choose_best_candidate(candidates)

	print(
		"Melhor ação: ",
		AIActionCandidate.ActionType.keys()[best.action_type]
	)

	print("Custo: ", best.movement_cost)

	print("--- Preservação do caminho ---")

	movement_path.clear()

	print("Caminho original: ", movement_path)
	print("Caminho do candidato: ", move_candidate.path)

	print("--- Ausência de candidatos ---")

	var empty_candidates: Array[AIActionCandidate] = []

	print(
		"Resultado nulo? ",
		TacticalAI.choose_best_candidate(empty_candidates) == null
	)

func test_tactical_ai_generation() -> void:

	var test_grid := BattleGrid.new(
		Vector2i(5, 4),
		TerrainDatabase.get_terrain("plain")
	)

	test_grid.set_terrain(
		Vector2i(0, 1),
		TerrainDatabase.get_terrain("wall")
	)

	var actor := Unit.new(
		"executor",
		"Executor",
		Team.ENEMIES,
		Vector2i(1, 1)
	)

	actor.equipped_weapon = (
		ItemDatabase.get_item("short_sword") as Weapon
	)

	var target_a := Unit.new(
		"target_a",
		"Alvo A",
		Team.ALLIES,
		Vector2i(2, 1)
	)

	var target_b := Unit.new(
		"target_b",
		"Alvo B",
		Team.ALLIES,
		Vector2i(3, 2)
	)

	var blocker := Unit.new(
		"blocker",
		"Goblin aliado",
		Team.ENEMIES,
		Vector2i(1, 0)
	)

	var fallen := Unit.new(
		"fallen",
		"Incapacitado",
		Team.ALLIES,
		Vector2i(0, 2)
	)

	fallen.take_damage(fallen.hp)

	var test_units: Array[Unit] = [
		actor,
		target_a,
		target_b,
		blocker,
		fallen
	]

	var candidates := TacticalAI.generate_candidates(
		actor,
		test_grid,
		test_units,
		Team.ALLIES
	)

	var wait_count: int = 0
	var stationary_attack: bool = false
	var moving_attack: bool = false
	var attacks_a: bool = false
	var attacks_b: bool = false
	var invalid_destination: bool = false
	var invalid_target: bool = false
	var fallen_destination: bool = false

	for candidate in candidates:

		var destination := candidate.get_destination()

		if candidate.action_type == AIActionCandidate.ActionType.WAIT:
			wait_count += 1

		if candidate.action_type == AIActionCandidate.ActionType.BASIC_ATTACK:

			if candidate.requires_movement():
				moving_attack = true
			else:
				stationary_attack = true

			if candidate.target_id == target_a.id:
				attacks_a = true

			if candidate.target_id == target_b.id:
				attacks_b = true

			if candidate.target_id in [blocker.id, fallen.id]:
				invalid_target = true

		if destination in [
			Vector2i(0, 1),
			blocker.cell,
			target_a.cell,
			target_b.cell
		]:
			invalid_destination = true

		if destination == fallen.cell:
			fallen_destination = true

	print("--- Geração de candidatos ---")
	print("Total de candidatos: ", candidates.size())
	print("Orientações de espera: ", wait_count)
	print("Ataque sem movimento? ", stationary_attack)
	print("Ataque após movimento? ", moving_attack)
	print("Ataque contra alvo A? ", attacks_a)
	print("Ataque contra alvo B? ", attacks_b)

	print("--- Restrições ---")
	print("Destino inválido? ", invalid_destination)
	print("Alvo inválido? ", invalid_target)
	print("Célula do incapacitado disponível? ", fallen_destination)

	print("--- Preservação do estado ---")
	print("Posição: ", actor.cell)
	print("HP: ", actor.hp)
	print("Movimento consumido? ", actor.has_moved)
	print("Ação consumida? ", actor.has_acted)
	print(
		"Orientação: ",
		FacingSystem.Direction.keys()[actor.facing]
	)

	print("--- Movimento já consumido ---")

	actor.has_moved = true

	candidates = TacticalAI.generate_candidates(
		actor,
		test_grid,
		test_units,
		Team.ALLIES
	)

	print("Candidatos restantes: ", candidates.size())

	var movement_generated: bool = false

	for candidate in candidates:
		if candidate.requires_movement():
			movement_generated = true

	print("Gerou movimento? ", movement_generated)

	print("--- Ação já consumida ---")

	actor.has_acted = true

	candidates = TacticalAI.generate_candidates(
		actor,
		test_grid,
		test_units,
		Team.ALLIES
	)

	print("Candidatos restantes: ", candidates.size())

func test_hypothetical_combat() -> void:

	var test_grid := BattleGrid.new(
		Vector2i(5, 5),
		TerrainDatabase.get_terrain("plain")
	)

	var attacker := Unit.new(
		"attacker",
		"Executor",
		Team.ENEMIES,
		Vector2i(0, 0)
	)

	var target := Unit.new(
		"target",
		"Defensor",
		Team.ALLIES,
		Vector2i(2, 2)
	)

	attacker.facing = FacingSystem.Direction.SOUTH
	target.facing = FacingSystem.Direction.NORTH

	var positions: Dictionary = {
		"Frontal": Vector2i(2, 1),
		"Lateral": Vector2i(1, 2),
		"Retaguarda": Vector2i(2, 3)
	}

	print("--- Precisão hipotética ---")

	for position_name in positions:

		var origin: Vector2i = positions[position_name]

		var chance := CombatGeometry.calculate_hit_chance_at(
			attacker,
			target,
			origin,
			target.cell,
			target.facing,
			Weapon.DamageType.PHYSICAL,
			test_grid
		)

		print(position_name, ": ", chance)

	print("--- Elevação hipotética ---")

	test_grid.set_elevation(Vector2i(1, 2), 1)

	print(
		"Lateral elevada: ",
		CombatGeometry.calculate_hit_chance_at(
			attacker,
			target,
			Vector2i(1, 2),
			target.cell,
			target.facing,
			Weapon.DamageType.PHYSICAL,
			test_grid
		)
	)

	print(
		"Ataque mágico: ",
		CombatGeometry.calculate_hit_chance_at(
			attacker,
			target,
			Vector2i(1, 2),
			target.cell,
			target.facing,
			Weapon.DamageType.MAGICAL,
			test_grid
		)
	)

	test_grid.set_elevation(Vector2i(1, 2), 0)

	print("--- Contra-ataques hipotéticos ---")

	for position_name in positions:

		var origin: Vector2i = positions[position_name]

		var attack_position := CombatGeometry.get_attack_position_at(
			origin,
			target.cell,
			target.facing
		)

		print(
			position_name, ": ",
			CombatGeometry.is_counterattack_allowed_for_position(
				attack_position
			)
		)

	print("--- Precisão do contra-ataque ---")

	print(
		"Orientação original do executor: ",
		CombatGeometry.calculate_hit_chance_at(
			target,
			attacker,
			target.cell,
			Vector2i(1, 2),
			attacker.facing,
			Weapon.DamageType.PHYSICAL,
			test_grid
		)
	)

	print(
		"Orientação prevista após atacar: ",
		CombatGeometry.calculate_hit_chance_at(
			target,
			attacker,
			target.cell,
			Vector2i(1, 2),
			FacingSystem.Direction.EAST,
			Weapon.DamageType.PHYSICAL,
			test_grid
		)
	)

	print("--- Compatibilidade ---")

	var real_chance := CombatGeometry.calculate_hit_chance(
		attacker,
		target,
		Weapon.DamageType.PHYSICAL,
		test_grid
	)

	var simulated_chance := CombatGeometry.calculate_hit_chance_at(
		attacker,
		target,
		attacker.cell,
		target.cell,
		target.facing,
		Weapon.DamageType.PHYSICAL,
		test_grid
	)

	print("Resultados equivalentes? ", real_chance == simulated_chance)

	print("--- Preservação do estado ---")

	print("Posição do executor: ", attacker.cell)
	print("HP do executor: ", attacker.hp)
	print("HP do defensor: ", target.hp)

	print(
		"Orientação do executor: ",
		FacingSystem.Direction.keys()[attacker.facing]
	)

	print(
		"Orientação do defensor: ",
		FacingSystem.Direction.keys()[target.facing]
	)

	print("Movimento consumido? ", attacker.has_moved)
	print("Ação consumida? ", attacker.has_acted)

func test_combat_forecast() -> void:

	var test_grid := BattleGrid.new(
		Vector2i(5, 5),
		TerrainDatabase.get_terrain("plain")
	)

	var attacker := Unit.new(
		"attacker",
		"Executor",
		Team.ENEMIES,
		Vector2i(0, 0)
	)

	var target := Unit.new(
		"target",
		"Defensor",
		Team.ALLIES,
		Vector2i(2, 2)
	)

	attacker.equipped_weapon = (
		ItemDatabase.get_item("short_sword") as Weapon
	)

	target.equipped_weapon = (
		ItemDatabase.get_item("short_sword") as Weapon
	)

	attacker.facing = FacingSystem.Direction.SOUTH
	target.facing = FacingSystem.Direction.NORTH

	print("--- Ataque frontal ---")

	var forecast := CombatForecastSystem.forecast_basic_attack(
		attacker,
		target,
		Vector2i(2, 1),
		FacingSystem.Direction.SOUTH,
		test_grid,
		COUNTERATTACK_CHANCE
	)

	print_combat_forecast(forecast)

	print("--- Ataque lateral ---")

	forecast = CombatForecastSystem.forecast_basic_attack(
		attacker,
		target,
		Vector2i(1, 2),
		FacingSystem.Direction.EAST,
		test_grid,
		COUNTERATTACK_CHANCE
	)

	print_combat_forecast(forecast)

	print("--- Ataque pela retaguarda ---")

	forecast = CombatForecastSystem.forecast_basic_attack(
		attacker,
		target,
		Vector2i(2, 3),
		FacingSystem.Direction.NORTH,
		test_grid,
		COUNTERATTACK_CHANCE
	)

	print_combat_forecast(forecast)

	print("--- Alvo com 1 HP ---")

	target.hp = 1

	forecast = CombatForecastSystem.forecast_basic_attack(
		attacker,
		target,
		Vector2i(1, 2),
		FacingSystem.Direction.EAST,
		test_grid,
		COUNTERATTACK_CHANCE
	)

	print_combat_forecast(forecast)

	print("--- Ataque fora do alcance ---")

	forecast = CombatForecastSystem.forecast_basic_attack(
		attacker,
		target,
		Vector2i(0, 0),
		FacingSystem.Direction.EAST,
		test_grid,
		COUNTERATTACK_CHANCE
	)

	print("Previsão inválida? ", forecast == null)

	print("--- Preservação do estado ---")
	print("Posição do executor: ", attacker.cell)
	print("HP do executor: ", attacker.hp)
	print("HP do defensor: ", target.hp)
	print("Movimento consumido? ", attacker.has_moved)
	print("Ação consumida? ", attacker.has_acted)

	print(
		"Orientação do executor: ",
		FacingSystem.Direction.keys()[attacker.facing]
	)

func test_tactical_ai_utility() -> void:

	var test_grid := BattleGrid.new(
		Vector2i(5, 5),
		TerrainDatabase.get_terrain("plain")
	)

	var actor := Unit.new(
		"executor",
		"Executor",
		Team.ENEMIES,
		Vector2i(1, 2)
	)

	var target := Unit.new(
		"target",
		"Defensor",
		Team.ALLIES,
		Vector2i(2, 2)
	)

	actor.equipped_weapon = (
		ItemDatabase.get_item("short_sword") as Weapon
	)

	target.equipped_weapon = (
		ItemDatabase.get_item("short_sword") as Weapon
	)

	target.facing = FacingSystem.Direction.NORTH

	var test_units: Array[Unit] = [
		actor,
		target
	]

	var candidates := TacticalAI.generate_candidates(
		actor,
		test_grid,
		test_units,
		Team.ALLIES
	)

	TacticalAI.score_candidates(
		actor,
		candidates,
		test_units,
		test_grid,
		COUNTERATTACK_CHANCE
	)

	print("--- Avaliação das decisões ofensivas ---")

	for candidate in candidates:

		if candidate.action_type != AIActionCandidate.ActionType.BASIC_ATTACK:
			continue

		if candidate.forecast == null:
			continue

		print(
			"Destino: ", candidate.get_destination(),
			" | Posição: ",
			FacingSystem.AttackPosition.keys()[
				candidate.forecast.attack_position
			],
			" | Custo: ", candidate.movement_cost,
			" | Utilidade: %.2f" % candidate.score
		)

	print("--- Melhor decisão ---")

	var best := TacticalAI.choose_best_candidate(candidates)

	print_ai_candidate(best)

	print("--- Defensor com 1 HP ---")

	target.hp = 1

	TacticalAI.score_candidates(
		actor,
		candidates,
		test_units,
		test_grid,
		COUNTERATTACK_CHANCE
	)

	best = TacticalAI.choose_best_candidate(candidates)

	print_ai_candidate(best)

	print("--- Preservação do estado ---")

	print("Posição: ", actor.cell)
	print("HP do executor: ", actor.hp)
	print("HP do defensor: ", target.hp)
	print("Movimento consumido? ", actor.has_moved)
	print("Ação consumida? ", actor.has_acted)

	print("--- Alvo incapacitado após geração ---")

	target.take_damage(target.hp)

	TacticalAI.score_candidates(
		actor,
		candidates,
		test_units,
		test_grid,
		COUNTERATTACK_CHANCE
	)

	best = TacticalAI.choose_best_candidate(candidates)

	print_ai_candidate(best)

func test_ai_behavior_profiles() -> void:

	var test_grid := BattleGrid.new(
		Vector2i(5, 5),
		TerrainDatabase.get_terrain("plain")
	)

	var actor := Unit.new(
		"executor",
		"Executor",
		Team.ENEMIES,
		Vector2i(1, 2)
	)

	var target := Unit.new(
		"target",
		"Defensor",
		Team.ALLIES,
		Vector2i(2, 2)
	)

	actor.equipped_weapon = (
		ItemDatabase.get_item("short_sword") as Weapon
	)

	target.equipped_weapon = (
		ItemDatabase.get_item("short_sword") as Weapon
	)

	target.facing = FacingSystem.Direction.NORTH

	var test_units: Array[Unit] = [
		actor,
		target
	]

	var candidates := TacticalAI.generate_candidates(
		actor,
		test_grid,
		test_units,
		Team.ALLIES
	)

	var profiles: Array[AIBehaviorProfile] = [
		load("res://data/ai_profiles/balanced.tres") as AIBehaviorProfile,
		load("res://data/ai_profiles/aggressive.tres") as AIBehaviorProfile,
		load("res://data/ai_profiles/cautious.tres") as AIBehaviorProfile,
		load("res://data/ai_profiles/opportunist.tres") as AIBehaviorProfile,
		load("res://data/ai_profiles/defensive.tres") as AIBehaviorProfile
	]

	print("--- Perfis comportamentais ---")

	for profile in profiles:

		if profile == null:
			print("Perfil inválido!")
			continue

		actor.ai_profile = profile

		TacticalAI.score_candidates(
			actor,
			candidates,
			test_units,
			test_grid,
			COUNTERATTACK_CHANCE
		)

		var best := TacticalAI.choose_best_candidate(candidates)

		print("--- ", profile.display_name, " ---")

		print_ai_candidate(best)

	print("--- Perfil padrão ---")

	actor.ai_profile = null

	TacticalAI.score_candidates(
		actor,
		candidates,
		test_units,
		test_grid,
		COUNTERATTACK_CHANCE
	)

	var best := TacticalAI.choose_best_candidate(candidates)

	print_ai_candidate(best)

	print("--- Preservação do estado ---")
	print("Posição: ", actor.cell)
	print("HP: ", actor.hp)
	print("Movimento consumido? ", actor.has_moved)
	print("Ação consumida? ", actor.has_acted)
	
func test_ai_approach() -> void:
	var grid := BattleGrid.new(
		Vector2i(5, 4),
		TerrainDatabase.get_terrain("plain")
	)

	var wall := TerrainDatabase.get_terrain("wall")

	for y in range(3):
		grid.set_terrain(Vector2i(1, y), wall)

	var actor := Unit.new(
		"actor",
		"Goblin",
		Team.ENEMIES,
		Vector2i(0, 1)
	)

	var target := Unit.new(
		"target",
		"Defensor",
		Team.ALLIES,
		Vector2i(3, 1)
	)

	var ally := Unit.new(
		"ally",
		"Outro Goblin",
		Team.ENEMIES,
		Vector2i(1, 3)
	)

	var test_units: Array[Unit] = [
		actor,
		target,
		ally
	]

	var costs := AIApproachSystem.calculate_approach_costs(
		actor,
		grid,
		test_units,
		Team.ALLIES
	)

	print("--- Aproximação estratégica ---")
	print("Custo da origem: ", costs.get(actor.cell, -1))
	print("Custo após desvio: ", costs.get(Vector2i(0, 2), -1))
	print("Posição de ataque: ", costs.get(Vector2i(2, 1), -1))
	print("Custo da parede: ", costs.get(Vector2i(1, 1), -1))
	print("Custo da célula inimiga: ", costs.get(target.cell, -1))

	print("--- Passagem por aliados ---")
	print("Custo da célula aliada: ", costs.get(ally.cell, -1))
	print("Aliado é destino válido? ",
		MovementSystem.can_end_movement(
			actor,
			ally.cell,
			grid,
			test_units
		)
	)

	print("--- Rota bloqueada ---")
	grid.set_terrain(Vector2i(0, 3), wall)

	costs = AIApproachSystem.calculate_approach_costs(
		actor,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Custo da origem: ", costs.get(actor.cell, -1))

	print("--- Preservação do estado ---")
	print("Posição: ", actor.cell)
	print("Movimento consumido? ", actor.has_moved)
	print("Ação consumida? ", actor.has_acted)
	print("HP do alvo: ", target.hp)

func test_ai_approach_elevation() -> void:
	var grid := BattleGrid.new(
		Vector2i(4, 1),
		TerrainDatabase.get_terrain("plain")
	)

	var actor := Unit.new(
		"actor",
		"Goblin",
		Team.ENEMIES,
		Vector2i(0, 0)
	)

	var target := Unit.new(
		"target",
		"Defensor",
		Team.ALLIES,
		Vector2i(3, 0)
	)

	var test_units: Array[Unit] = [actor, target]

	grid.set_terrain(
		Vector2i(1, 0),
		TerrainDatabase.get_terrain("forest")
	)

	for x in range(1, 4):
		grid.set_elevation(Vector2i(x, 0), 1)

	print("--- Aproximação com subida ---")

	var costs := AIApproachSystem.calculate_approach_costs(
		actor,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Custo da origem: ", costs.get(actor.cell, -1))

	print("--- Aproximação com descida ---")

	grid.set_elevation(Vector2i(0, 0), 2)

	costs = AIApproachSystem.calculate_approach_costs(
		actor,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Custo da origem: ", costs.get(actor.cell, -1))

	print("--- Elevação intransponível ---")

	grid.set_elevation(Vector2i(0, 0), 3)

	costs = AIApproachSystem.calculate_approach_costs(
		actor,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Custo da origem: ", costs.get(actor.cell, -1))

	print("--- Ausência de alvos ativos ---")
	target.take_damage(target.hp)

	costs = AIApproachSystem.calculate_approach_costs(
		actor,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Campo vazio? ", costs.is_empty())

func test_ai_strategic_movement() -> void:
	var grid := BattleGrid.new(
		Vector2i(5, 4),
		TerrainDatabase.get_terrain("plain")
	)

	var wall := TerrainDatabase.get_terrain("wall")

	for y in range(3):
		grid.set_terrain(Vector2i(1, y), wall)

	var actor := Unit.new(
		"actor",
		"Goblin",
		Team.ENEMIES,
		Vector2i(0, 1)
	)

	var target := Unit.new(
		"target",
		"Defensor",
		Team.ALLIES,
		Vector2i(3, 1)
	)

	var test_units: Array[Unit] = [actor, target]
	var profile := AIBehaviorProfile.new()

	profile.movement_cost_weight = 0.25
	profile.approach_weight = 1.0

	var candidates := TacticalAI.generate_candidates(
		actor,
		grid,
		test_units,
		Team.ALLIES
	)

	TacticalAI.score_candidates(
		actor,
		candidates,
		test_units,
		grid,
		50,
		profile
	)

	print("--- Avaliação convencional ---")

	var best := TacticalAI.choose_best_candidate(
		candidates
	)

	print_ai_candidate(best)

	TacticalAI.score_approach_candidates(
		actor,
		candidates,
		test_units,
		grid,
		Team.ALLIES,
		profile
	)

	print("--- Avaliação estratégica ---")

	best = TacticalAI.choose_best_candidate(
		candidates
	)

	print_ai_candidate(best)
	print("Caminho: ", best.path)

	print("--- Movimento contrário ao objetivo ---")

	for candidate in candidates:
		if candidate.get_destination() == Vector2i(0, 0):
			print("Utilidade: %.2f" % candidate.score)
			break

	print("--- Objetivo inalcançável ---")

	grid.set_terrain(Vector2i(0, 3), wall)

	candidates = TacticalAI.generate_candidates(
		actor,
		grid,
		test_units,
		Team.ALLIES
	)

	TacticalAI.score_candidates(
		actor,
		candidates,
		test_units,
		grid,
		50,
		profile
	)

	TacticalAI.score_approach_candidates(
		actor,
		candidates,
		test_units,
		grid,
		Team.ALLIES,
		profile
	)

	best = TacticalAI.choose_best_candidate(
		candidates
	)

	print_ai_candidate(best)

	print("--- Preservação do estado ---")
	print("Posição: ", actor.cell)
	print("HP: ", actor.hp)
	print("Movimento consumido? ", actor.has_moved)
	print("Ação consumida? ", actor.has_acted)
	

func test_ai_immediate_threats() -> void:
	var grid := BattleGrid.new(
		Vector2i(7, 5),
		TerrainDatabase.get_terrain("plain")
	)

	var actor := Unit.new(
		"actor",
		"Goblin",
		Team.ENEMIES,
		Vector2i(2, 2)
	)

	var fighter := Unit.new(
		"fighter",
		"Fighter",
		Team.ALLIES,
		Vector2i(2, 1)
	)

	var archer := Unit.new(
		"archer",
		"Archer",
		Team.ALLIES,
		Vector2i(5, 2)
	)

	var friendly := Unit.new(
		"friendly",
		"Outro Goblin",
		Team.ENEMIES,
		Vector2i(2, 3)
	)

	var neutral := Unit.new(
		"neutral",
		"Neutro",
		Team.NEUTRAL,
		Vector2i(1, 2)
	)

	fighter.equipped_weapon = (
		ItemDatabase.get_item("short_sword") as Weapon
	)

	archer.equipped_weapon = (
		ItemDatabase.get_item("long_bow") as Weapon
	)

	var test_units: Array[Unit] = [
		actor,
		fighter,
		archer,
		friendly,
		neutral
	]

	print("--- Ameaças na posição original ---")

	var threats := AIThreatSystem.get_immediate_threats(
		actor,
		actor.cell,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Total de ameaças: ", threats.size())

	for threat in threats:
		print("Ameaça: ", threat.unit_name)

	print("--- Posições hipotéticas ---")

	var positions: Array[Vector2i] = [
		Vector2i(3, 2),
		Vector2i(4, 2),
		Vector2i(1, 3),
		Vector2i(-1, 0)
	]

	for position in positions:
		threats = AIThreatSystem.get_immediate_threats(
			actor,
			position,
			grid,
			test_units,
			Team.ALLIES
		)

		print(position, " | Ameaças: ", threats.size())

	print("--- Obstáculos ---")

	grid.set_terrain(
		Vector2i(4, 2),
		TerrainDatabase.get_terrain("wall")
	)

	threats = AIThreatSystem.get_immediate_threats(
		actor,
		actor.cell,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Parede sem elevação: ", threats.size())

	grid.set_elevation(Vector2i(4, 2), 2)

	threats = AIThreatSystem.get_immediate_threats(
		actor,
		actor.cell,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Parede elevada: ", threats.size())

	grid.set_terrain(
		Vector2i(4, 2),
		TerrainDatabase.get_terrain("plain")
	)

	grid.set_elevation(Vector2i(4, 2), 0)

	print("--- Restrição de altura ---")

	grid.set_elevation(actor.cell, 2)

	threats = AIThreatSystem.get_immediate_threats(
		actor,
		actor.cell,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Fighter representa ameaça? ", threats.has(fighter))
	print("Archer representa ameaça? ", threats.has(archer))

	grid.set_elevation(actor.cell, 0)

	print("--- Ações consumidas ---")

	archer.has_acted = true
	archer.has_moved = true

	threats = AIThreatSystem.get_immediate_threats(
		actor,
		actor.cell,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Archer representa ameaça? ", threats.has(archer))

	print("--- Restrição por status ---")

	StatusSystem.apply_status(
		fighter,
		StatusDatabase.get_status("stun")
	)

	threats = AIThreatSystem.get_immediate_threats(
		actor,
		actor.cell,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Fighter representa ameaça? ", threats.has(fighter))
	print("Total de ameaças: ", threats.size())

	print("--- Unidade incapacitada ---")

	archer.take_damage(archer.hp)

	threats = AIThreatSystem.get_immediate_threats(
		actor,
		actor.cell,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Archer representa ameaça? ", threats.has(archer))
	print("Total de ameaças: ", threats.size())

	print("--- Preservação do estado ---")
	print("Posição do Goblin: ", actor.cell)
	print("HP do Goblin: ", actor.hp)
	print("Orientação: ",
		FacingSystem.Direction.keys()[actor.facing]
	)
	print("Movimento consumido? ", actor.has_moved)
	print("Ação consumida? ", actor.has_acted)
	print("Posição do Archer: ", archer.cell)
	print("Ação do Archer permanece consumida? ", archer.has_acted)
	
func test_ai_potential_threats() -> void:
	var grid := BattleGrid.new(
		Vector2i(7, 1),
		TerrainDatabase.get_terrain("plain")
	)

	var actor := Unit.new(
		"actor",
		"Goblin",
		Team.ENEMIES,
		Vector2i(2, 0)
	)

	var fighter := Unit.new(
		"fighter",
		"Fighter",
		Team.ALLIES,
		Vector2i(0, 0)
	)

	fighter.equipped_weapon = (
		ItemDatabase.get_item("short_sword") as Weapon
	)

	var test_units: Array[Unit] = [actor, fighter]
	var target_position := Vector2i(4, 0)

	print("--- Ocupação convencional ---")

	var movement := MovementSystem.calculate_reachable_cells(
		fighter,
		6,
		grid,
		test_units
	)

	print("Célula original do Goblin alcançável? ",
		movement.is_reachable(actor.cell)
	)

	print("--- Ocupação hipotética ---")

	var position_overrides: Dictionary[Unit, Vector2i] = {}
	position_overrides[actor] = target_position

	movement = MovementSystem.calculate_reachable_cells(
		fighter,
		6,
		grid,
		test_units,
		position_overrides
	)

	print("Célula original do Goblin alcançável? ",
		movement.is_reachable(actor.cell)
	)
	print("Posição hipotética alcançável? ",
		movement.is_reachable(target_position)
	)
	print("Célula após o Goblin alcançável? ",
		movement.is_reachable(Vector2i(5, 0))
	)
	print("Caminho até posição de ataque: ",
		movement.get_path_to(Vector2i(3, 0))
	)

	print("--- Ameaça imediata ---")

	var threats := AIThreatSystem.get_immediate_threats(
		actor,
		target_position,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Total: ", threats.size())

	print("--- Ameaça potencial ---")

	threats = AIThreatSystem.get_potential_threats(
		actor,
		target_position,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Total: ", threats.size())

	var attack_positions := AIThreatSystem.get_potential_attack_positions(
		fighter,
		actor,
		target_position,
		grid,
		test_units
	)

	print("Posições de ataque: ", attack_positions)

	print("--- Fora do alcance potencial ---")

	threats = AIThreatSystem.get_potential_threats(
		actor,
		Vector2i(5, 0),
		grid,
		test_units,
		Team.ALLIES
	)

	print("Total: ", threats.size())

	print("--- Obstáculo bloqueando aproximação ---")

	grid.set_terrain(
		Vector2i(1, 0),
		TerrainDatabase.get_terrain("wall")
	)

	threats = AIThreatSystem.get_potential_threats(
		actor,
		target_position,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Total: ", threats.size())

	grid.set_terrain(
		Vector2i(1, 0),
		TerrainDatabase.get_terrain("plain")
	)

	print("--- Flags de ação e movimento ---")

	fighter.has_acted = true
	fighter.has_moved = true

	threats = AIThreatSystem.get_potential_threats(
		actor,
		target_position,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Total: ", threats.size())

	print("--- Adversário enraizado ---")

	StatusSystem.apply_status(
		fighter,
		StatusDatabase.get_status("root")
	)

	threats = AIThreatSystem.get_potential_threats(
		actor,
		target_position,
		grid,
		test_units,
		Team.ALLIES
	)

	print("Ameaça após movimento: ", threats.size())

	threats = AIThreatSystem.get_potential_threats(
		actor,
		Vector2i(1, 0),
		grid,
		test_units,
		Team.ALLIES
	)

	print("Ameaça sem movimento: ", threats.size())

	print("--- Preservação do estado ---")
	print("Posição do Goblin: ", actor.cell)
	print("Posição do Fighter: ", fighter.cell)
	print("HP do Goblin: ", actor.hp)
	print("HP do Fighter: ", fighter.hp)
	print("Ação do Fighter consumida? ", fighter.has_acted)
	print("Movimento do Fighter consumido? ", fighter.has_moved)

func test_ai_exposure_forecast() -> void:
	var grid := BattleGrid.new(
		Vector2i(5, 1),
		TerrainDatabase.get_terrain("plain")
	)

	var actor := Unit.new(
		"actor",
		"Goblin",
		Team.ENEMIES,
		Vector2i(2, 0)
	)

	var fighter_a := Unit.new(
		"fighter_a",
		"Fighter A",
		Team.ALLIES,
		Vector2i(0, 0),
		{
			Unit.ATTRIBUTE_STR: 9
		}
	)

	var fighter_b := Unit.new(
		"fighter_b",
		"Fighter B",
		Team.ALLIES,
		Vector2i(4, 0),
		{
			Unit.ATTRIBUTE_STR: 9
		}
	)

	var test_units: Array[Unit] = [
		actor,
		fighter_a,
		fighter_b
	]

	actor.facing = FacingSystem.Direction.WEST

	print("--- Exposição com HP completo ---")

	var forecast := AIThreatSystem.forecast_exposure(
		actor,
		actor.cell,
		actor.facing,
		grid,
		test_units,
		Team.ALLIES
	)

	print_exposure_forecast(forecast)

	print("--- Goblin com 6 HP ---")

	actor.hp = 6

	forecast = AIThreatSystem.forecast_exposure(
		actor,
		actor.cell,
		actor.facing,
		grid,
		test_units,
		Team.ALLIES
	)

	print_exposure_forecast(forecast)

	print("--- Goblin com 4 HP ---")

	actor.hp = 4

	forecast = AIThreatSystem.forecast_exposure(
		actor,
		actor.cell,
		actor.facing,
		grid,
		test_units,
		Team.ALLIES
	)

	print_exposure_forecast(forecast)

	print("--- Uma única ameaça ---")

	actor.hp = 6

	StatusSystem.apply_status(
		fighter_b,
		StatusDatabase.get_status("stun")
	)

	forecast = AIThreatSystem.forecast_exposure(
		actor,
		actor.cell,
		actor.facing,
		grid,
		test_units,
		Team.ALLIES
	)

	print_exposure_forecast(forecast)

	print("--- Ausência de ameaças ---")

	StatusSystem.apply_status(
		fighter_a,
		StatusDatabase.get_status("stun")
	)

	forecast = AIThreatSystem.forecast_exposure(
		actor,
		actor.cell,
		actor.facing,
		grid,
		test_units,
		Team.ALLIES
	)

	print_exposure_forecast(forecast)

	print("--- Preservação do estado ---")
	print("Posição do Goblin: ", actor.cell)
	print("HP do Goblin: ", actor.hp)
	print("Orientação: ",
		FacingSystem.Direction.keys()[actor.facing]
	)
	print("Movimento consumido? ", actor.has_moved)
	print("Ação consumida? ", actor.has_acted)
	print("Posição do Fighter A: ", fighter_a.cell)
	print("Posição do Fighter B: ", fighter_b.cell)

func test_ai_exposure_positions() -> void:
	var grid := BattleGrid.new(
		Vector2i(5, 5),
		TerrainDatabase.get_terrain("plain")
	)

	var actor := Unit.new(
		"actor",
		"Goblin",
		Team.ENEMIES,
		Vector2i(2, 2)
	)

	var fighter := Unit.new(
		"fighter",
		"Fighter",
		Team.ALLIES,
		Vector2i(1, 2),
		{
			Unit.ATTRIBUTE_STR: 9
		}
	)

	var test_units: Array[Unit] = [
		actor,
		fighter
	]

	var attack_positions := AIThreatSystem.get_potential_attack_positions(
		fighter,
		actor,
		actor.cell,
		grid,
		test_units
	)

	print("--- Múltiplas posições de ataque ---")
	print("Posições disponíveis: ", attack_positions)

	print("--- Defensor orientado para WEST ---")

	var forecast := AIThreatSystem.forecast_exposure(
		actor,
		actor.cell,
		FacingSystem.Direction.WEST,
		grid,
		test_units,
		Team.ALLIES
	)

	print_exposure_forecast(forecast)

	print("--- Defensor orientado para EAST ---")

	forecast = AIThreatSystem.forecast_exposure(
		actor,
		actor.cell,
		FacingSystem.Direction.EAST,
		grid,
		test_units,
		Team.ALLIES
	)

	print_exposure_forecast(forecast)

	print("--- Preservação da orientação ---")
	print("Orientação real: ",
		FacingSystem.Direction.keys()[actor.facing]
	)

func test_ai_exposure_scoring() -> void:
	var grid := BattleGrid.new(
		Vector2i(7, 1),
		TerrainDatabase.get_terrain("plain")
	)

	var actor := Unit.new(
		"actor",
		"Goblin",
		Team.ENEMIES,
		Vector2i(4, 0)
	)

	var fighter := Unit.new(
		"fighter",
		"Fighter",
		Team.ALLIES,
		Vector2i(0, 0),
		{
			Unit.ATTRIBUTE_STR: 9
		}
	)

	actor.hp = 4
	actor.facing = FacingSystem.Direction.WEST

	var test_units: Array[Unit] = [actor, fighter]

	var profile := AIBehaviorProfile.new()

	profile.movement_cost_weight = 0.25
	profile.exposure_damage_weight = 1.0
	profile.exposure_incapacitation_weight = 4.0

	var candidates := TacticalAI.generate_candidates(
		actor,
		grid,
		test_units,
		Team.ALLIES
	)

	TacticalAI.score_candidates(
		actor,
		candidates,
		test_units,
		grid,
		50,
		profile
	)

	TacticalAI.score_approach_candidates(
		actor,
		candidates,
		test_units,
		grid,
		Team.ALLIES,
		profile
	)

	print("--- Sem avaliação de exposição ---")

	var best := TacticalAI.choose_best_candidate(
		candidates
	)

	print_ai_candidate(best)

	TacticalAI.score_exposure_candidates(
		actor,
		candidates,
		test_units,
		grid,
		Team.ALLIES,
		profile
	)

	print("--- Avaliação das orientações de espera ---")

	for candidate in candidates:
		if candidate.action_type != AIActionCandidate.ActionType.WAIT:
			continue

		print(
			FacingSystem.Direction.keys()[candidate.final_facing],
			" | Exposição: %.2f" % candidate.exposure_expected_damage,
			" | Incapacitação: %.2f%%" % (
				candidate.exposure_incapacitation_probability * 100.0
			),
			" | Utilidade: %.2f" % candidate.score
		)

	print("--- Melhor decisão após avaliar exposição ---")

	best = TacticalAI.choose_best_candidate(
		candidates
	)

	print_ai_candidate(best)

	print("Dano por exposição: %.2f" % (
		best.exposure_expected_damage
	))

	print("Chance de incapacitação: %.2f%%" % (
		best.exposure_incapacitation_probability * 100.0
	))

	print("--- Preservação do estado ---")
	print("Posição: ", actor.cell)
	print("HP: ", actor.hp)
	print("Movimento consumido? ", actor.has_moved)
	print("Ação consumida? ", actor.has_acted)

func test_ai_exposure_target_defeat() -> void:
	var grid := BattleGrid.new(
		Vector2i(2, 1),
		TerrainDatabase.get_terrain("plain")
	)

	var actor := Unit.new(
		"actor",
		"Goblin",
		Team.ENEMIES,
		Vector2i(0, 0),
		{
			Unit.ATTRIBUTE_STR: 9
		}
	)

	var target := Unit.new(
		"target",
		"Fighter",
		Team.ALLIES,
		Vector2i(1, 0),
		{
			Unit.ATTRIBUTE_STR: 9
		}
	)

	actor.hp = 4
	actor.facing = FacingSystem.Direction.EAST

	target.hp = 1
	target.facing = FacingSystem.Direction.WEST

	var test_units: Array[Unit] = [actor, target]
	var profile := AIBehaviorProfile.new()

	profile.exposure_damage_weight = 1.0
	profile.exposure_incapacitation_weight = 4.0

	var candidates := TacticalAI.generate_candidates(
		actor,
		grid,
		test_units,
		Team.ALLIES
	)

	TacticalAI.score_candidates(
		actor,
		candidates,
		test_units,
		grid,
		50,
		profile
	)

	TacticalAI.score_exposure_candidates(
		actor,
		candidates,
		test_units,
		grid,
		Team.ALLIES,
		profile
	)

	print("--- Exposição sem atacar ---")

	for candidate in candidates:
		if candidate.action_type != AIActionCandidate.ActionType.WAIT:
			continue

		if candidate.final_facing != FacingSystem.Direction.EAST:
			continue

		print("Dano esperado: %.3f" % (
			candidate.exposure_expected_damage
		))

		print("Chance de incapacitação: %.2f%%" % (
			candidate.exposure_incapacitation_probability * 100.0
		))

		print("Penalidade: %.2f" % candidate.exposure_penalty)

	print("--- Exposição após atacar ---")

	for candidate in candidates:
		if candidate.action_type != AIActionCandidate.ActionType.BASIC_ATTACK:
			continue

		print("Chance de eliminar ameaça: %.2f%%" % (
			candidate.forecast.incapacitation_probability * 100.0
		))

		print("Dano esperado: %.3f" % (
			candidate.exposure_expected_damage
		))

		print("Chance de incapacitação: %.2f%%" % (
			candidate.exposure_incapacitation_probability * 100.0
		))

		print("Penalidade: %.2f" % candidate.exposure_penalty)

	print("--- Preservação do estado ---")
	print("HP do Goblin: ", actor.hp)
	print("HP do alvo: ", target.hp)

func test_ai_distributed_exposure() -> void:
	var grid := BattleGrid.new(
		Vector2i(5, 3),
		TerrainDatabase.get_terrain("plain")
	)

	var actor := Unit.new(
		"actor",
		"Goblin A",
		Team.ENEMIES,
		Vector2i(1, 1)
	)

	var ally := Unit.new(
		"ally",
		"Goblin B",
		Team.ENEMIES,
		Vector2i(3, 1)
	)

	var fighter := Unit.new(
		"fighter",
		"Fighter",
		Team.ALLIES,
		Vector2i(2, 1),
		{
			Unit.ATTRIBUTE_STR: 9
		}
	)

	actor.hp = 4
	actor.facing = FacingSystem.Direction.EAST

	var test_units: Array[Unit] = [
		actor,
		ally,
		fighter
	]

	StatusSystem.apply_status(
		fighter,
		StatusDatabase.get_status("root")
	)

	print("--- Exposição concentrada ---")

	var forecast := AIThreatSystem.forecast_exposure(
		actor,
		actor.cell,
		actor.facing,
		grid,
		test_units,
		Team.ALLIES
	)

	print_exposure_forecast(forecast)

	print("--- Exposição distribuída ---")

	forecast = AIThreatSystem.forecast_exposure(
		actor,
		actor.cell,
		actor.facing,
		grid,
		test_units,
		Team.ALLIES,
		true
	)

	print_exposure_forecast(forecast)

	print("--- Aliado incapacitado ---")

	ally.take_damage(ally.hp)

	forecast = AIThreatSystem.forecast_exposure(
		actor,
		actor.cell,
		actor.facing,
		grid,
		test_units,
		Team.ALLIES,
		true
	)

	print_exposure_forecast(forecast)

func test_ai_approach_continuity() -> void:
	var grid := BattleGrid.new(
		Vector2i(7, 1),
		TerrainDatabase.get_terrain("plain")
	)

	var actor := Unit.new(
		"actor",
		"Goblin",
		Team.ENEMIES,
		Vector2i(4, 0),
		{
			Unit.ATTRIBUTE_STR: 9
		}
	)

	var target := Unit.new(
		"target",
		"Fighter",
		Team.ALLIES,
		Vector2i(1, 0)
	)

	var test_units: Array[Unit] = [actor, target]

	var profile := AIBehaviorProfile.new()
	profile.approach_weight = 1.0

	var candidates := TacticalAI.generate_candidates(
		actor,
		grid,
		test_units,
		Team.ALLIES
	)

	TacticalAI.score_candidates(
		actor,
		candidates,
		test_units,
		grid,
		50,
		profile
	)

	TacticalAI.score_approach_candidates(
		actor,
		candidates,
		test_units,
		grid,
		Team.ALLIES,
		profile
	)

	print("--- Continuidade estratégica ---")

	for candidate in candidates:
		if candidate.action_type == AIActionCandidate.ActionType.BASIC_ATTACK:
			print("Ataque disponível: ", candidate.target_id)
			print("Progresso do ataque: ", candidate.approach_progress)
			print("Benefício do ataque: ", candidate.approach_utility)
			break

	print("--- Aproximação sem atacar ---")

	for candidate in candidates:
		if candidate.action_type != AIActionCandidate.ActionType.MOVE:
			continue

		if candidate.get_destination() == Vector2i(3, 0):
			print("Progresso: ", candidate.approach_progress)
			print("Utilidade estratégica: ", candidate.approach_utility)
			break

	print("--- Afastamento ---")

	for candidate in candidates:
		if candidate.action_type != AIActionCandidate.ActionType.MOVE:
			continue

		if candidate.get_destination() == Vector2i(5, 0):
			print("Progresso: ", candidate.approach_progress)
			print("Utilidade estratégica: ", candidate.approach_utility)
			break

	print("--- Unidade gravemente ferida ---")

	actor.hp = 4

	TacticalAI.score_candidates(
		actor,
		candidates,
		test_units,
		grid,
		50,
		profile
	)

	TacticalAI.score_approach_candidates(
		actor,
		candidates,
		test_units,
		grid,
		Team.ALLIES,
		profile
	)

	for candidate in candidates:
		if candidate.action_type != AIActionCandidate.ActionType.MOVE:
			continue

		if candidate.get_destination() == Vector2i(5, 0):
			print("Progresso: ", candidate.approach_progress)
			print("Utilidade estratégica: %.2f" % candidate.approach_utility)
			break

	print("--- Preservação do estado ---")
	print("Posição: ", actor.cell)
	print("HP: ", actor.hp)
	print("Movimento consumido? ", actor.has_moved)
	print("Ação consumida? ", actor.has_acted)
