class_name OpenHeap
extends RefCounted

# 길찾기용 최소 힙. 값이 같으면 먼저 넣은 것이 먼저 나와 결과가 늘 같다.
var _f := PackedFloat64Array()
var _n := PackedInt32Array()
var _seq := PackedInt32Array()
var _count: int = 0


func is_empty() -> bool:
	return _f.is_empty()


func push(f: float, node: int) -> void:
	var i: int = _f.size()
	_f.append(f)
	_n.append(node)
	_seq.append(_count)
	var s: int = _count
	_count += 1
	while i > 0:
		var p: int = (i - 1) >> 1
		if _f[p] <= f:
			break
		_f[i] = _f[p]; _n[i] = _n[p]; _seq[i] = _seq[p]
		i = p
	_f[i] = f; _n[i] = node; _seq[i] = s


func pop() -> int:
	var top: int = _n[0]
	var last: int = _f.size() - 1
	var f: float = _f[last]
	var node: int = _n[last]
	var s: int = _seq[last]
	_f.resize(last); _n.resize(last); _seq.resize(last)
	if last == 0:
		return top
	var i: int = 0
	while true:
		var c: int = i * 2 + 1
		if c >= last:
			break
		if c + 1 < last and (_f[c + 1] < _f[c] or (_f[c + 1] == _f[c] and _seq[c + 1] < _seq[c])):
			c += 1
		if _f[c] > f or (_f[c] == f and _seq[c] > s):
			break
		_f[i] = _f[c]; _n[i] = _n[c]; _seq[i] = _seq[c]
		i = c
	_f[i] = f; _n[i] = node; _seq[i] = s
	return top
