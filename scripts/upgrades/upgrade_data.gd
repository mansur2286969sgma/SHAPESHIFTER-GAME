class_name UpgradeData
extends Resource

## Data definition for a single form upgrade.

@export var id: String = ""
@export var form_id: String = "human"
@export var title: String = "Upgrade"
@export_multiline var description: String = ""
@export var cost: int = 2
@export var ability_flag: String = ""
## Skill tree placement: branch 0 = Fighting, 1 = Tricks, 2 = the capstone under both
@export var branch: int = 0
@export var tier: int = 0
## Skills that must be learned first
@export var requires: Array = []
