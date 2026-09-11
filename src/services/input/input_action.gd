class_name InputAction
extends GateAction
## One dispatch row: [member input_kinds], phase, callable target.
## Callable signature: [code]func(inputs: Dictionary)[/code] — keys [enum Enums.InputKind], values [InputValue].


var input_kinds: Array[int] = []
var callable: Callable = Callable()
