class_name Msg
extends RefCounted

# 엔진이 돌려주는 결과와 뉴스 문구. 엔진은 번역 키와 값만 다루고, 문장은 여기서 만든다.
# 값이 "@"로 시작하면 번역 키로 보고 한 번 더 번역한다(도시·화물 이름 등).

static func ok(code: String, args: Array = [], extra: Dictionary = {}) -> Dictionary:
	var res: Dictionary = {"ok": true, "code": code, "args": args, "message": text(code, args)}
	res.merge(extra)
	return res


static func fail(code: String, args: Array = []) -> Dictionary:
	return {"ok": false, "code": code, "args": args, "message": text(code, args)}


static func text(code: String, args: Array = []) -> String:
	var template: String = String(TranslationServer.translate(code))
	if template == code:
		return code if args.is_empty() else "%s %s" % [code, str(args)]
	if args.is_empty():
		return template
	var shown: Array = []
	for a: Variant in args:
		if a is String and (a as String).begins_with("@"):
			shown.append(String(TranslationServer.translate((a as String).substr(1))))
		else:
			shown.append(a)
	return template % shown


# 금액 표시. 1,000 미만은 그대로, 그 위는 K·M으로 줄인다.
static func money(n: int) -> String:
	var sign_txt: String = "-" if n < 0 else ""
	var v: int = absi(n)
	if v >= 10000000:
		return "%s$%.1fM" % [sign_txt, float(v) / 1000000.0]
	if v >= 1000000:
		return "%s$%.2fM" % [sign_txt, float(v) / 1000000.0]
	if v >= 1000:
		return "%s$%dK" % [sign_txt, roundi(float(v) / 1000.0)]
	return "%s$%d" % [sign_txt, v]
