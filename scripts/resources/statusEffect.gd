class_name StatusEffect
extends Resource

enum StatusNature{
	POSITIVE,
	NEGATIVE,
	NEUTRAL
}

enum DurationMode{
	TIMED,
	INDEFINITE
}

enum StackingPolicy{
	IGNORE,
	REFRESH,
	STACK,
	EXTEND
}

enum ActionRestriction {
	MOVEMENT = 1,
	BASIC_ATTACK = 2,
	TECHNIQUE = 4,
	MAGIC = 8,
	WEAPON_SKILL = 16,
	ITEM = 32
}

enum RemovalTrigger {
	ON_PHYSICAL_DAMAGE = 1,
	ON_MAGICAL_DAMAGE = 2,
	ON_ANY_DAMAGE = 4
}

@export_category("Identification")

@export var id: String = ""
@export var status_name: String = ""
@export_multiline var description: String = ""

@export var nature: StatusNature = StatusNature.NEUTRAL

@export_category("Duration")

@export var duration_mode: DurationMode = DurationMode.TIMED

@export_range(1,99) var default_duration: int = 3


@export_category("Stacking")

@export var stacking_policy: StackingPolicy = StackingPolicy.REFRESH

@export_range(1,99) var max_stacks: int = 1

@export_category("Removal")

@export var removable: bool = true

@export var persists_on_incapacitation: bool = false

@export_flags(
	"On Physical Damage:1",
	"On Magical Damage:2",
	"On Any Damage:4"
)
var removal_triggers: int = 0

@export_category("Actions")

@export_flags(
	"Movement:1",
	"Basic Attack:2",
	"Technique:4",
	"Magic:8",
	"Weapon Skill:16",
	"Item:32"
)
var action_restrictions: int = 0

@export var attribute_modifiers: Dictionary[String, int] = {}

@export var turn_start_actions: Array[StatusEffectAction] = []

@export var expiration_actions: Array[StatusEffectAction] = []
