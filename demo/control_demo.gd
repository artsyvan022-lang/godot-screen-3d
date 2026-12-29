extends Control

@onready var bg: ColorRect = $ColorRect
@onready var label: Label = $VBoxContainer/Label
@onready var btn: Button = $VBoxContainer/Button
@onready var slider: HSlider = $VBoxContainer/HSlider
@onready var color_btn: ColorPickerButton = $VBoxContainer/ColorPickerButton

var clicks := 0

func _ready() -> void:
	btn.pressed.connect(func():
		clicks += 1
		label.text = "Clicks: %d | Slider: %d" % [clicks, int(slider.value)]
	)
	slider.value_changed.connect(func(val):
		label.text = "Clicks: %d | Slider: %d" % [clicks, int(val)]
	)
	color_btn.color_changed.connect(func(new_color):
		bg.color = new_color
	)
