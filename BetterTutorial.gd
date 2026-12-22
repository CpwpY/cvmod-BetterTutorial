extends Node
## BetterTutorial aux script: label the five appended tutorial cards in 闯关模式.

const TITLES := {
	"Tutor01_BasicOps": "22 基础操作",
	"Tutor02_BasicSkills": "23 基础技巧",
	"Tutor03_Control": "24 进阶·控点",
	"Tutor04_Adapt": "25 进阶·应变",
	"Tutor05_Clutch": "26 进阶·硬仗",
}

func apply(_mod_root: String) -> void:
	set_process(true)

func reset() -> void:
	set_process(false)

func _process(_delta: float) -> void:
	var root := get_tree().root if is_inside_tree() else null
	if root == null:
		return
	var targets: Array = root.find_children("*", "Control", true, false)
	for n in targets:
		if n == null or not is_instance_valid(n):
			continue
		if not ("level_res" in n):
			continue
		var lr = n.get("level_res")
		if lr == null:
			continue
		var rid := str(lr.resource_name)
		if not TITLES.has(rid):
			continue
		var btn = n.get_node_or_null("%Button")
		if btn and btn.text != TITLES[rid]:
			btn.text = TITLES[rid]
		var tip := "BetterTutorial｜%s\n教学关（本地中文）\n首通 1★；不计正式战绩" % TITLES[rid]
		if btn and btn.tooltip_text != tip:
			btn.tooltip_text = tip
