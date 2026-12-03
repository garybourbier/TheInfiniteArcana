class_name ModSemver
extends RefCounted

## Semver minimal pour les mods (mission 0019) : lecture, comparaison et
## intervalle. Les versions courtes ("1.0") sont acceptées et complétées en
## 1.0.0 : les manifestes de mods écrits à la main les utilisent.
##
## Une préversion (2.0.0-beta) ne satisfait un intervalle que si celui-ci la
## nomme : c'est la règle npm, et c'est ce qui fait que ">=1.0.0 <2.0.0"
## retient 1.1.0 et non 2.0.0-beta.

const _VERSION := "^(\\d+)(?:\\.(\\d+))?(?:\\.(\\d+))?(?:-([0-9A-Za-z.-]+))?(?:\\+[0-9A-Za-z.-]+)?$"

static func parse(text: String) -> Dictionary:
	var regex := RegEx.new()
	if regex.compile(_VERSION) != OK:
		return {}
	var found := regex.search(text.strip_edges())
	if found == null:
		return {}
	var prerelease: Array = []
	var suffix := found.get_string(4)
	if not suffix.is_empty():
		prerelease = suffix.split(".")
	return {
		"major": int(found.get_string(1)),
		"minor": int(found.get_string(2)) if not found.get_string(2).is_empty() else 0,
		"patch": int(found.get_string(3)) if not found.get_string(3).is_empty() else 0,
		"prerelease": prerelease,
		"text": text.strip_edges(),
	}

static func is_valid(text: String) -> bool:
	return not parse(text).is_empty()

## < 0 si a précède b, 0 si égales, > 0 sinon.
static func compare(a: String, b: String) -> int:
	var pa := parse(a)
	var pb := parse(b)
	if pa.is_empty() or pb.is_empty():
		return 0
	for key in ["major", "minor", "patch"]:
		var va := int(pa[key])
		var vb := int(pb[key])
		if va != vb:
			return 1 if va > vb else -1
	var pre_a: Array = pa["prerelease"]
	var pre_b: Array = pb["prerelease"]
	if pre_a.is_empty() and pre_b.is_empty():
		return 0
	# Une version finale passe devant sa préversion.
	if pre_a.is_empty():
		return 1
	if pre_b.is_empty():
		return -1
	for i in mini(pre_a.size(), pre_b.size()):
		var x := str(pre_a[i])
		var y := str(pre_b[i])
		if x == y:
			continue
		var x_num := x.is_valid_int()
		var y_num := y.is_valid_int()
		if x_num and y_num:
			return 1 if int(x) > int(y) else -1
		if x_num:
			return -1
		if y_num:
			return 1
		return 1 if x > y else -1
	if pre_a.size() == pre_b.size():
		return 0
	return 1 if pre_a.size() > pre_b.size() else -1

## Intervalle simple : ">=1.0.0 <2.0.0", "=1.2.3", "1.2.3" ou "*".
static func satisfies(version: String, range_text: String) -> bool:
	var parsed := parse(version)
	if parsed.is_empty():
		return false
	var text := range_text.strip_edges()
	if text.is_empty() or text == "*":
		return true
	if not (parsed["prerelease"] as Array).is_empty() and not text.contains("-"):
		return false
	var regex := RegEx.new()
	if regex.compile("^(>=|<=|>|<|=)?\\s*(\\S+)$") != OK:
		return false
	for part in text.split(" ", false):
		var found := regex.search(part)
		if found == null:
			return false
		var op := found.get_string(1)
		var target := found.get_string(2)
		if not is_valid(target):
			return false
		var cmp := compare(version, target)
		if op == ">=":
			if cmp < 0:
				return false
		elif op == ">":
			if cmp <= 0:
				return false
		elif op == "<=":
			if cmp > 0:
				return false
		elif op == "<":
			if cmp >= 0:
				return false
		elif cmp != 0:
			return false
	return true
