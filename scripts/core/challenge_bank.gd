class_name ChallengeBank
extends RefCounted


static func generate_round_operator(rng: RandomNumberGenerator, round_number: int) -> Dictionary:
	var max_type := 1 if round_number <= 2 else 3
	var op_type := rng.randi_range(0, max_type)
	var c1 := rng.randi_range(2, 4)
	var c2 := rng.randi_range(1, 4)
	var c3 := rng.randi_range(-6, 6)
	if op_type == 2:
		c1 = rng.randi_range(1, 4)
		c2 = rng.randi_range(1, 4)
		c3 = 0
	elif op_type == 3:
		c1 = rng.randi_range(1, 4) * (1 if rng.randi_range(0, 1) == 0 else -1)
		c2 = rng.randi_range(1, 9)
		c3 = 0
	var op := {
		"type": op_type,
		"c1": c1,
		"c2": c2,
		"c3": c3,
		"formula": "",
	}
	op["formula"] = format_operator(op)
	return op


static func format_operator(op: Dictionary) -> String:
	var t := int(op.get("type", 0))
	var c1 := int(op.get("c1", 2))
	var c2 := int(op.get("c2", 1))
	var c3 := int(op.get("c3", 0))
	var a_term := "a" if c1 == 1 else "%da" % c1
	var b_term := "b" if c2 == 1 else "%db" % c2
	match t:
		0:
			return "a ⋄ b = %s + %s%s" % [a_term, b_term, _fmt_const(c3)]
		1:
			return "a ⋄ b = %s − %s%s" % [a_term, b_term, _fmt_const(c3)]
		2:
			return "a ⋄ b = a × b + %s − %s" % [a_term, b_term]
		3:
			var inner := "b + %d" % c1 if c1 >= 0 else "b − %d" % absi(c1)
			return "a ⋄ b = a × (%s) − %d" % [inner, c2]
		_:
			return "a ⋄ b = %s + %s%s" % [a_term, b_term, _fmt_const(c3)]


static func _fmt_const(val: int) -> String:
	if val == 0:
		return ""
	return " + %d" % val if val > 0 else " − %d" % absi(val)


static func eval_operator(op: Dictionary, a: int, b: int) -> int:
	var t := int(op.get("type", 0))
	var c1 := int(op.get("c1", 2))
	var c2 := int(op.get("c2", 1))
	var c3 := int(op.get("c3", 0))
	match t:
		0:
			return c1 * a + c2 * b + c3
		1:
			return c1 * a - c2 * b + c3
		2:
			return a * b + c1 * a - c2 * b
		3:
			return a * (b + c1) - c2
		_:
			return c1 * a + c2 * b + c3


static func generate_problem(
	rng: RandomNumberGenerator,
	round_number: int,
	round_op: Dictionary
) -> Dictionary:
	var op := round_op if not round_op.is_empty() else generate_round_operator(rng, round_number)
	var bucket := rng.randi_range(0, 99)
	if bucket < 40:
		return _gen_operator_problem(rng, round_number, op)
	if bucket < 60:
		return _gen_sequence_problem(rng, round_number)
	if bucket < 80:
		return _gen_modular_problem(rng, round_number)
	return _gen_linear_problem(rng, round_number)


static func _gen_operator_problem(
	rng: RandomNumberGenerator,
	round_number: int,
	op: Dictionary
) -> Dictionary:
	if round_number >= 3:
		for _attempt in range(24):
			var a := rng.randi_range(1, 6)
			var b := rng.randi_range(1, 6)
			var c := rng.randi_range(1, 6)
			var nested_left := rng.randi_range(0, 1) == 0
			var ans := eval_operator(op, eval_operator(op, a, b), c) if nested_left else eval_operator(op, a, eval_operator(op, b, c))
			if absi(ans) <= 250:
				var expr := "(%d ⋄ %d) ⋄ %d = ?" % [a, b, c] if nested_left else "%d ⋄ (%d ⋄ %d) = ?" % [a, b, c]
				return {
					"category_key": "Binary Operator",
					"prompt_key": "Evaluate the expression:",
					"expression": expr,
					"answer": ans,
					"uses_round_op": true,
				}
	var lo := -3 if round_number >= 2 else 1
	var hi := 9
	var x := rng.randi_range(lo, hi)
	var y := rng.randi_range(lo, hi)
	var ans_single := eval_operator(op, x, y)
	if absi(ans_single) > 999:
		x = rng.randi_range(1, 5)
		y = rng.randi_range(1, 5)
		ans_single = eval_operator(op, x, y)
	var y_str := "(%d)" % y if y < 0 else "%d" % y
	return {
		"category_key": "Binary Operator",
		"prompt_key": "Evaluate the expression:",
		"expression": "%d ⋄ %s = ?" % [x, y_str],
		"answer": ans_single,
		"uses_round_op": true,
	}


static func _gen_sequence_problem(rng: RandomNumberGenerator, round_number: int) -> Dictionary:
	var mode := rng.randi_range(0, 1 if round_number <= 2 else 2)
	var terms: Array[int] = []
	var ans := 0
	if mode == 0:
		var start := rng.randi_range(-8, 18)
		var diff := rng.randi_range(3, 13) * (1 if rng.randi_range(0, 1) == 0 else -1)
		for i in range(4):
			terms.append(start + i * diff)
		ans = start + 4 * diff
	elif mode == 1:
		var v := rng.randi_range(1, 9)
		var d := rng.randi_range(2, 6)
		var dd := rng.randi_range(2, 5)
		for _i in range(4):
			terms.append(v)
			v += d
			d += dd
		ans = v
	else:
		var a := rng.randi_range(1, 6)
		var b := rng.randi_range(2, 8)
		var shift := rng.randi_range(-2, 3)
		terms = [a, b]
		for _i in range(2):
			var nxt := terms[-1] + terms[-2] + shift
			terms.append(nxt)
		ans = terms[-1] + terms[-2] + shift
	var parts: Array[String] = []
	for t in terms:
		parts.append(str(t))
	parts.append("?")
	return {
		"category_key": "Sequence",
		"prompt_key": "Find the next term:",
		"expression": ", ".join(parts),
		"answer": ans,
		"uses_round_op": false,
	}


static func _gen_modular_problem(rng: RandomNumberGenerator, round_number: int) -> Dictionary:
	var mods := [5, 7, 9, 11, 13]
	var m: int = mods[rng.randi_range(0, 2 if round_number <= 2 else mods.size() - 1)]
	var a := rng.randi_range(4, 16)
	var b := rng.randi_range(3, 14)
	var c := rng.randi_range(-10, 18)
	var ans := posmod(a * b + c, m)
	var expr := "(%d × %d%s) mod %d = ?" % [a, b, _fmt_const(c), m]
	return {
		"category_key": "Modular Arithmetic",
		"prompt_key": "Find the remainder (0 to m − 1):",
		"expression": expr,
		"answer": ans,
		"uses_round_op": false,
	}


static func _gen_linear_problem(rng: RandomNumberGenerator, round_number: int) -> Dictionary:
	var x := rng.randi_range(2, 16) * (1 if round_number == 1 or rng.randi_range(0, 1) == 0 else -1)
	var k := rng.randi_range(2, 9)
	var b := rng.randi_range(-14, 14)
	if b == 0:
		b = 5
	var rhs := k * x + b
	var expr := "%dx%s = %d" % [k, _fmt_const(b), rhs]
	return {
		"category_key": "Quick Proof",
		"prompt_key": "Solve for the integer x:",
		"expression": expr,
		"answer": x,
		"uses_round_op": false,
	}


static func check_answer(problem: Dictionary, raw_input: String) -> bool:
	var s := raw_input.strip_edges()
	if s.begins_with("−"):
		s = "-" + s.substr(1)
	if s.is_empty():
		return false
	var re := RegEx.create_from_string("^-?\\d+$")
	if re.search(s) == null:
		return false
	return int(s) == int(problem.get("answer", 0))
