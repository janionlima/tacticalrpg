class_name skillPanel
extends PanelContainer

signal skill_selected(skill_id: String)
signal  selection_cancelled

@onready var title_label: Label = $SkillVBox/TitleLabel
@onready var skill_scroll: ScrollContainer = $SkillVBox/SkillScroll
@onready var skill_list: VBoxContainer = $SkillVBox/SkillScroll/SkillList
@onready var cancel_button: Button = $SkillVBox/CancelButton

func _ready() -> void:
	cancel_button.pressed.connect(_on_cancel_pressed)
	hide()

func clear_skill_list() -> void:
	for child in skill_list.get_children():
		skill_list.remove_child(child)
		child.queue_free()
	
func show_skills(unit: Unit) -> void:
	clear_skill_list()
	if unit == null:
		hide()
		return
	
	title_label.text = "Habilidades - "+ unit.unit_name
	var skill_ids = unit.get_accessible_skill_ids()
	for skill_id in skill_ids:
		var skill = SkillDatabase.get_skill(skill_id)
		if skill == null:
			return
		if skill.category != Skill.SkillCategory.ACTIVE:
			continue
		var button = Button.new()
		button.text = "%s (%d MP)" %[
			skill.skill_name,
			skill.mp_cost
		]
		button.tooltip_text = skill.description
		button.disabled = not SkillSystem.can_use_skill(unit, skill_id)
		button.pressed.connect(_on_skill_pressed.bind(skill_id))
		skill_list.add_child(button)
	
	if skill_list.get_child_count() == 0:
		var empty_label = Label.new()
		empty_label.text = "Nenhuma habilidade ativa."
		skill_list.add_child(empty_label)
	
	show()
	skill_scroll.set_deferred("scroll_vertical", 0)

func _on_skill_pressed(skill_id: String) -> void:
	skill_selected.emit(skill_id)

func _on_cancel_pressed() -> void:
	hide()
	selection_cancelled.emit()
