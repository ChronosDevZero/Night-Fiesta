class_name BalloonChoiceItem
extends Label
## View-only choice row for DialogueResponsesMenu. Accept goes through InputService.


## Addon writes this for failed responses; we only dim the row.
var disabled: bool = false:
	set(value):
		disabled = value
		modulate.a = 0.45 if disabled else 1.0


## When present, the addon sets this instead of [member text].
var response: Variant = null:
	set(value):
		response = value
		if value is DialogueResponse:
			text = (value as DialogueResponse).text
