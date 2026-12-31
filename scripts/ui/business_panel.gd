class_name BusinessPanel
extends RefCounted

# 사업부 화면. 모든 장은 [1단 한 줄 답 → 2단 할 수 있는 일 → 3단 자세한 숫자] 차례와 단일 으뜸 단추 규칙을 따른다.

# 기능별 아이콘 중복을 줄여 한눈에 구별되게 배정한다(UX-18)
const POWER: Array = [["lab", "wrench"], ["staff", "goal"]]
const PAGES: Array = [["trade", "ship"], ["mfg", "plant"], ["bank", "save"], ["stock", "company"], ["goods", "station"]]


static func _t(k: String) -> String:
	return String(TranslationServer.translate(k))


static func _l(ko: String, en: String) -> String:
	return ko if TranslationServer.get_locale().begins_with("ko") else en


static func _signed(v: int) -> String:
	return ("+" if v > 0 else "") + Msg.money(v)


static func _do(hud: HudController, cmd: Dictionary) -> Callable:
	return func() -> void: hud.command(cmd)


static func fill(hud: HudController, out: VBoxContainer) -> void:
	if hud.biz_page == "":
		_front(hud, out)
		return
	match hud.biz_page:
		"lab": _lab(hud, out)
		"staff": _staff(hud, out)
		"trade": _trade(hud, out)
		"mfg": _mfg(hud, out)
		"bank": _bank(hud, out)
		"stock": _stock(hud, out)
		"goods": _goods(hud, out)


static func _front(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var lab: Dictionary = Ext.data(eng, "lab")
	var staff_d: Dictionary = Ext.data(eng, "staff")
	var trade_d: Dictionary = Ext.data(eng, "trade")
	var bank_d: Dictionary = Ext.data(eng, "bank")
	var goods_d: Dictionary = Ext.data(eng, "goods")
	var side: int = int(eng.get_player()["report"].get("side", 0))
	var assets_sum: int = int(Ext.MODULES["bank"].worth(eng)) + int(Ext.MODULES["stock"].worth(eng)) + int(Ext.MODULES["goods"].worth(eng))

	# 1단: 한 줄 답
	var verdict: String = _l("부속 사업 순수익 %s", "Side net %s last month") % _signed(side) if side != 0 else _l("운송이 본업입니다", "Transport comes first")
	var detail: String = _l("부속 사업 자산 %s · 부속 사업은 맡겨 두어도 됩니다.", "Side assets %s · Side businesses can run themselves.") % Msg.money(assets_sum)
	out.add_child(UiKit.summary_card(verdict, detail, UiKit.signed_tone(float(side)) if side != 0 else UiKit.SKY, "plant"))

	# 2단: 회사의 힘 + 부속 사업 타일
	var facts: Dictionary = {
		"lab": _t("UI_LAB_SUM") % [(lab["done"] as Array).size() + (lab["common"] as Array).size(), Ext.MODULES["lab"].TECHS.size()],
		"staff": _t("UI_STAFF_SUM") % (staff_d["seats"] as Dictionary).size(),
		"trade": _t("UI_TRADE_SUM") % [(trade_d["active"] as Array).size(), int(trade_d["done"])],
		"mfg": _t("UI_MFG_SUM") % Ext.MODULES["mfg"].plants(eng).size(),
		"bank": Msg.money(int(bank_d["capital"])) if bank_d["open"] else _t("UI_BANK_NONE"),
		"stock": Msg.money(Ext.MODULES["stock"].value(eng)),
		"goods": _t("UI_GOODS_SUM") % [Ext.MODULES["goods"].held(goods_d), int(goods_d["stores"]) * 20]
	}
	for part: Array in [["UI_BIZ_RUN", POWER], ["UI_BIZ_SIDE", PAGES]]:
		out.add_child(UiKit.section_head(_t(part[0])))
		var tiles: Array = []
		for p: Array in part[1]:
			tiles.append(UiKit.tile(_t("UI_BIZ_" + String(p[0]).to_upper()), facts[p[0]], p[1], func() -> void: hud.open_business(p[0])))
		out.add_child(UiKit.grid(2, tiles))

	# 3단: 요약 숫자
	out.add_child(UiKit.card([
		UiKit.stat(_t("UI_SIDE_INCOME"), _signed(side), UiKit.signed_tone(float(side))),
		UiKit.stat(_t("UI_SIDE_BIZ"), Msg.money(assets_sum), UiKit.GOLD if assets_sum > 0 else UiKit.DIM)
	]))


# ===== 무역 (UX-11: 선행 조건 바로 해결 + 단일 으뜸 단추 + 우리말 단위) =====
static func _trade(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var d: Dictionary = Ext.data(eng, "trade")
	var now: int = Ext.month_no(eng)
	var has_gate: bool = not Ext.MODULES["trade"].gates(eng).is_empty()
	var active: Array = (d["active"] as Array).duplicate()
	active.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["until"]) < int(b["until"]))
	var urgent: bool = active.any(func(o: Dictionary) -> bool: return int(o["until"]) - now <= 3)

	# 1단: 한 줄 답
	if not has_gate:
		out.add_child(UiKit.summary_card(_l("항구나 공항이 없어 수출할 수 없습니다", "Build a port or airport to export"), _t("UI_TRADE_HELP"), UiKit.BAD, "alert"))
		# 선행 조건 해결 단추 1개만 으뜸으로 둔다(UX-11)
		var gate_acts: Array = [UiKit.button(_l("항구 짓기", "Build port"), func() -> void: hud.start_tool("station:port"), "Primary", "ship", true)]
		if int(eng.state["era"]) >= 2:
			gate_acts.append(UiKit.button(_l("공항 짓기", "Build airport"), func() -> void: hud.start_tool("station:airport"), "", "plane", true))
		out.add_child(UiKit.row(gate_acts, UiKit.SP_2))
	elif active.is_empty():
		out.add_child(UiKit.summary_card(_l("진행 중인 수출 계약이 없습니다", "No active export contracts"), _l("완료 %d건 · 아래 주문에서 계약을 고르세요.", "%d completed · Sign an order below.") % int(d["done"]), UiKit.SKY, "ship"))
	else:
		var verdict: String = _l("마감 임박 수출 계약이 있습니다", "Export deadline approaching") if urgent else _l("수출 계약 %d건 진행 중", "%d active export contract(s)") % active.size()
		out.add_child(UiKit.summary_card(verdict, _l("완료 %d건 · 누적 수입 +%s", "%d done · Earned +%s") % [int(d["done"]), Msg.money(int(d["earned"]))], UiKit.BAD if urgent else UiKit.GOOD, "alert" if urgent else "ship"))

	# 2단: 진행 중인 계약(마감 임박 순)
	for o: Dictionary in active:
		var left_mo: int = int(o["until"]) - now
		var bar := ProgressBar.new()
		bar.max_value = o["qty"]
		bar.value = o["got"]
		bar.show_percentage = false
		bar.custom_minimum_size.y = UiKit.SP_1
		var pair: Array = Ext.MODULES["trade"].nearest_source(eng, o["cargo"])
		var rows: Array = [
			UiKit.row([UiKit.label("%s · %s" % [Names.t(Ext.MODULES["trade"].PARTNERS[o["who"]]["name"]), Names.cargo(o["cargo"])], "Strong", true), UiKit.badge(_t("UI_MONTHS") % left_mo, UiKit.BAD if left_mo <= 3 else UiKit.SKY)], UiKit.SP_2),
			UiKit.stat("%d / %d" % [int(o["got"]), int(o["qty"])], "%d%%" % roundi(100.0 * float(o["got"]) / maxf(1.0, float(o["qty"]))), UiKit.SKY),
			bar,
			UiKit.stat(_t("UI_REWARD"), "+" + Msg.money(int(o["reward"])), UiKit.GOLD)]
		if not pair.is_empty():
			var ind: Dictionary = pair[0]
			var gate: Dictionary = pair[1]
			rows.append(UiKit.stat(_t("UI_TRADE_FROM"), Names.industry(ind)))
			if not GoalHint._runs(ind):
				rows.append(UiKit.alert_strip(_t("UI_TRADE_IDLE") % ", ".join((ind["accepts"] as Array).map(func(c: String) -> String: return Names.cargo(c))), UiKit.GOLD))
			rows.append(UiKit.button(_t("UI_TRADE_LINK"), func() -> void: hud.link_requested.emit(Vector2i(ind["x"], ind["y"]), Vector2i(gate["x"], gate["y"])), "", "line", true))
		out.add_child(UiKit.card(rows))

	# 3단: 들어온 주문 — 카드가 여러 개이므로 으뜸 단추를 중복 쓰지 않고, 조건 미충족 시 비활성화한다(UX-11)
	out.add_child(UiKit.section_head(_t("UI_OFFERS")))
	var full_slots: bool = active.size() >= 4
	if full_slots:
		out.add_child(UiKit.alert_strip(_l("동시에 진행할 수 있는 계약(최대 4건)이 꽉 찼습니다.", "Maximum 4 active contracts reached."), UiKit.GOLD))
	if (d["offers"] as Array).is_empty():
		out.add_child(UiKit.empty(_t("UI_NO_OFFERS"), _t("UI_TRADE_HELP")))
	for o: Dictionary in d["offers"]:
		var sign_btn: Button = UiKit.button(_t("UI_SIGN"), _do(hud, {"type": "TRADE_SIGN", "offer": int(o["id"])}), "", "", true)
		sign_btn.disabled = (not has_gate) or full_slots
		var unit_str: String = _l("개당 $%.0f", "$%.0f each") % float(o["unit"])
		var card_items: Array = [
			UiKit.label("%s · %s ×%d" % [Names.t(Ext.MODULES["trade"].PARTNERS[o["who"]]["name"]), Names.cargo(o["cargo"]), int(o["qty"])], "Strong", true),
			UiKit.stat(_t("UI_DEADLINE"), _t("UI_MONTHS") % int(o["months"])),
			UiKit.stat(_t("UI_REWARD"), "%s + %s" % [Msg.money(int(o["reward"])), unit_str], UiKit.GOLD),
			UiKit.stat(_t("UI_TRUST"), "%d / 10" % int(d["trust"].get(o["who"], 0))),
			sign_btn
		]
		out.add_child(UiKit.locked_card(card_items) if sign_btn.disabled else UiKit.card(card_items))


# ===== 제조와 기술 (UX-11, UX-31: 빈 화면 다음 행동 동선 추가) =====
static func _mfg(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var mfg: GDScript = Ext.MODULES["mfg"]
	var d: Dictionary = Ext.data(eng, "mfg")
	var plants: Array = mfg.plants(eng)
	if plants.is_empty():
		out.add_child(UiKit.summary_card(_l("보유 중인 내 공장이 없습니다", "You own no plants yet"), _t("UI_MFG_HELP"), UiKit.GOLD, "plant"))
		out.add_child(UiKit.empty(_t("UI_MFG_NONE"), _l("공장을 직접 세우거나, 지도에서 기존 공장의 지분 50% 이상을 사세요.", "Fund a new plant or buy 50%+ stake in an existing plant on the map."), _tr_or("UI_NEW_PLANT", "공장 세우기"), func() -> void:
			hud.build_page = "plant"
			hud.open_tab = ""
			hud.toggle_panel("build")))
		var all_ind: Array = eng.state["industries"]
		if not all_ind.is_empty():
			var sample: Dictionary = all_ind[0]
			var pos := Vector2(sample["x"], sample["y"])
			out.add_child(UiKit.button(_l("지도에서 공장 찾아보기 (%s)", "Find a plant on map (%s)") % Names.industry(sample), func() -> void:
				hud.minimap_jump_requested.emit(pos)
				hud.close_panel(), "", "map", true))
		return

	var job: Dictionary = d["job"]
	var unlinked: int = plants.filter(func(ind: Dictionary) -> bool: return mfg.chain(eng, ind) == 0).size()
	var verdict: String = _l("내 공장 %d곳 운영 중", "%d owned plant(s)") % plants.size()
	var detail: String = _l("기술 개발 중: %s (%d개월 남음)", "Researching %s (%d mo left)") % [_t("RND_" + String(job["branch"]).to_upper()), int(job["left"])] if not job.is_empty() else (_l("가치사슬 미연결 공장 %d곳", "%d plant(s) not linked in a chain") % unlinked if unlinked > 0 else _t("UI_MFG_HELP"))
	out.add_child(UiKit.summary_card(verdict, detail, UiKit.GOOD if unlinked == 0 else UiKit.SKY, "plant"))

	# 2단: 기술 개발(할 수 있는 일)
	out.add_child(UiKit.section_head(_t("UI_RND")))
	out.add_child(UiKit.button(_t("UI_RND_AUTO_ON") if d["auto"] else _t("UI_RND_AUTO_OFF"), _do(hud, {"type": "RND_AUTO", "on": not d["auto"]}), "On" if d["auto"] else "", "", true))
	var cash: int = int(eng.get_player()["cash"])
	for b: String in mfg.BRANCH:
		var lv: int = mfg.level(eng, b)
		var items: Array = [UiKit.stat(_t("RND_" + b.to_upper()), "%d / %d" % [lv, mfg.TOP]), UiKit.label(_t("RND_%s_B" % b.to_upper()) % roundi(float(mfg.BRANCH[b]["step"]) * 100.0), "Dim", true)]
		if job.get("branch", "") == b:
			items.append(UiKit.stat(_t("UI_RND_NOW"), _t("UI_MONTHS") % int(job["left"]), UiKit.SKY))
		elif lv < mfg.TOP and job.is_empty() and not d["auto"]:
			var cost: int = mfg.cost_of(eng, b)
			var start_btn: Button = UiKit.button(_t("UI_RND_START") % Msg.money(cost), _do(hud, {"type": "RND_START", "branch": b}), "", "", true)
			start_btn.disabled = cash < cost
			items.append(start_btn)
		out.add_child(UiKit.card(items))

	# 3단: 내 공장 목록(가치사슬이 이어지지 않은 공장을 먼저)
	out.add_child(UiKit.section_head(_t("UI_B_PLANTS")))
	var sorted_plants: Array = plants.duplicate()
	sorted_plants.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return mfg.chain(eng, a) < mfg.chain(eng, b))
	for ind: Dictionary in sorted_plants:
		var c: int = mfg.chain(eng, ind)
		out.add_child(UiKit.card([
			UiKit.label("%s  Lv.%d" % [Names.industry(ind), int(ind["level"])], "Strong"),
			UiKit.stat(_t("UI_CHAIN"), (_t("UI_CHAIN_N") % [c, roundi((float(mfg.profit_mult(eng, ind)) - 1.0) * 100.0)]) if c > 0 else _t("UI_CHAIN_0"), UiKit.GOOD if c > 0 else UiKit.GOLD),
			UiKit.button(_t("UI_SHOW"), func() -> void:
				hud.minimap_jump_requested.emit(Vector2(ind["x"], ind["y"]))
				hud.close_panel(), "", "map", true)]))


# ===== 은행 =====
static func _bank(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var d: Dictionary = Ext.data(eng, "bank")
	var bank: GDScript = Ext.MODULES["bank"]
	var me: Dictionary = eng.get_player()
	var worth: int = eng.get_valuation(me)
	var cash: int = int(me["cash"])
	if not d["open"]:
		var open_cost: int = bank.LICENCE + bank.START_CAPITAL
		var can_open: bool = worth >= bank.MIN_WORTH and cash >= open_cost
		out.add_child(UiKit.summary_card(_l("은행 설립 가능", "Ready to open bank") if can_open else _l("아직 은행을 열 수 없습니다", "Bank requirements not met"), _t("UI_BANK_HELP"), UiKit.GOOD if can_open else UiKit.GOLD, "save"))
		if worth < bank.MIN_WORTH:
			out.add_child(UiKit.alert_strip(_l("순자산이 %s 더 필요합니다.", "Need %s more net worth.") % Msg.money(bank.MIN_WORTH - worth), UiKit.GOLD))
		elif cash < open_cost:
			out.add_child(UiKit.alert_strip(_l("설립 자금이 %s 모자랍니다.", "Short by %s in cash.") % Msg.money(open_cost - cash), UiKit.BAD))
		var open_btn: Button = UiKit.button(_t("UI_BANK_OPEN") % Msg.money(open_cost), _do(hud, {"type": "BANK_OPEN"}), "Primary" if can_open else "", "", true)
		open_btn.disabled = not can_open
		out.add_child(open_btn)
		out.add_child(UiKit.card([
			UiKit.stat(_t("UI_BANK_NEED"), "%s / %s" % [Msg.money(worth), Msg.money(bank.MIN_WORTH)], UiKit.GOOD if worth >= bank.MIN_WORTH else UiKit.BAD),
			UiKit.stat(_t("UI_FIRM_CASH"), "%s / %s" % [Msg.money(cash), Msg.money(open_cost)], UiKit.GOOD if cash >= open_cost else UiKit.BAD)
		]))
		return

	var last: Dictionary = d["last"]
	var net: int = int(last.get("net", 0))
	var bad_runs: int = int(d.get("runs", 0))
	# 1단: 한 줄 답
	if bad_runs > 0 or net < 0:
		out.add_child(UiKit.summary_card(_l("은행 수익 주의 · 지난달 %s", "Bank caution · %s last month") % _signed(net), _l("부실 대출이 늘었습니다. 안전한 대출 태도로 낮춰 보세요.", "Bad loans are rising. Consider switching to Safe policy."), UiKit.BAD, "alert"))
	else:
		out.add_child(UiKit.summary_card(_l("은행 운영 중 · 자본 %s", "Bank open · Capital %s") % Msg.money(int(d["capital"])), _l("지난달 순이익 %s · 태도 %s", "Last month %s · Policy %s") % [_signed(net), _t("BANK_" + String(d["stance"]).to_upper())], UiKit.GOOD if net > 0 else UiKit.SKY, "save"))

	# 2단: 대출 태도와 자본 조정
	var row: Array = []
	for s: String in ["safe", "even", "bold"]:
		row.append(UiKit.button(_t("BANK_" + s.to_upper()), _do(hud, {"type": "BANK_POLICY", "stance": s}), "On" if d["stance"] == s else "", "", true))
	var add_btn: Button = UiKit.button(_t("UI_BANK_ADD"), _do(hud, {"type": "BANK_CAPITAL", "amount": 500000}), "", "", true)
	add_btn.disabled = cash < 500000
	var min_cap: int = maxi(bank.START_CAPITAL / 2, int(float(d["loans"]) * bank.CAPITAL_RATIO))
	var take_btn: Button = UiKit.button(_t("UI_BANK_TAKE"), _do(hud, {"type": "BANK_CAPITAL", "amount": -500000}), "", "", true)
	take_btn.disabled = int(d["capital"]) - 500000 < min_cap
	out.add_child(UiKit.card([
		UiKit.label(_t("UI_BANK_STANCE"), "Head"),
		UiKit.row(row, UiKit.SP_2),
		UiKit.row([add_btn, take_btn], UiKit.SP_2)
	]))

	# 3단: 자세한 숫자
	out.add_child(UiKit.card([
		UiKit.stat(_t("UI_BANK_CAP"), Msg.money(int(d["capital"]))),
		UiKit.stat(_t("UI_BANK_DEP"), Msg.money(int(d["deposits"]))),
		UiKit.stat(_t("UI_BANK_LOANS"), Msg.money(int(d["loans"])))
	]))
	if not last.is_empty():
		out.add_child(UiKit.card([
			UiKit.stat(_t("UI_BANK_INC"), "+" + Msg.money(int(last["income"])), UiKit.GOOD),
			UiKit.stat(_t("UI_BANK_BAD"), "-" + Msg.money(int(last["bad"])), UiKit.BAD),
			UiKit.stat(_t("UI_NET"), _signed(net), UiKit.signed_tone(float(net)))
		]))


# ===== 주식 (UX-11: 예상 금액 표기 + 보유 0이면 매도 비활성) =====
static func _stock(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var sm: GDScript = Ext.MODULES["stock"]
	var d: Dictionary = Ext.data(eng, "stock")
	var me: Dictionary = eng.get_player()
	var cash: int = int(me["cash"])
	var held_val: int = sm.value(eng)
	var avail_room: int = sm.room(eng, me)
	var realized: int = int(d["profit"])
	var unrealized: int = 0
	for sym: String in d["own"]:
		unrealized += int(float(d["own"][sym]["qty"]) * float(d["price"][sym]) - float(d["own"][sym]["cost"]))

	# 1단: 한 줄 답
	var verdict: String = _l("보유 주식 %s · 평가 손익 %s", "Shares %s · Unrealized %s") % [Msg.money(held_val), _signed(unrealized)] if held_val > 0 else _l("보유 중인 주식이 없습니다", "No shares held yet")
	var detail: String = _l("실현 손익 %s · 투자 가능 한도 %s", "Realized %s · Room %s") % [_signed(realized), Msg.money(avail_room)]
	out.add_child(UiKit.summary_card(verdict, detail, UiKit.signed_tone(float(unrealized + realized)) if (held_val > 0 or realized != 0) else UiKit.SKY, "company"))

	# 2단: 요약 카드
	out.add_child(UiKit.card([
		UiKit.stat(_t("UI_STOCK_VALUE"), Msg.money(held_val)),
		UiKit.stat(_t("UI_STOCK_PROFIT"), _signed(realized), UiKit.signed_tone(float(realized))),
		UiKit.stat(_t("UI_STOCK_ROOM"), Msg.money(avail_room))
	]))

	# 3단: 종목별 거래(보유 종목 먼저 보여 주고, 단추에 예상 금액 표기 + 보유 0 매도 비활성)
	var syms: Array = sm.FIRMS.keys()
	syms.sort_custom(func(a: String, b: String) -> bool:
		var ha: int = int((d["own"].get(a, {}) as Dictionary).get("qty", 0))
		var hb: int = int((d["own"].get(b, {}) as Dictionary).get("qty", 0))
		if (ha > 0) != (hb > 0):
			return ha > 0
		return a < b)
	for s: String in syms:
		var price: float = float(d["price"][s])
		var hist: Array = d["log"][s]
		var past: float = float(hist[maxi(0, hist.size() - 13)])
		var ch: float = (price / maxf(0.01, past) - 1.0) * 100.0
		var own: Dictionary = d["own"].get(s, {"qty": 0, "cost": 0.0})
		var held_qty: int = int(own["qty"])
		var step: int = maxi(10, roundi(50000.0 / maxf(0.01, price) / 10.0) * 10)
		var buy_cost: int = ceili(float(step) * price * (1.0 + sm.FEE))
		var sell_qty: int = mini(step, held_qty)
		var sell_get: int = int(float(sell_qty) * price * (1.0 - sm.FEE))
		var line := Sparkline.new()
		line.values = hist
		line.custom_minimum_size = Vector2(0, 34)
		var items: Array = [
			UiKit.stat(Names.t(sm.FIRMS[s]["name"]), "$%.2f" % price),
			UiKit.stat(_t("SEC_" + String(sm.FIRMS[s]["sector"]).to_upper()), "%+.1f%%" % ch, UiKit.GOOD if ch >= 0.0 else UiKit.BAD),
			line
		]
		if held_qty > 0:
			var pl: int = int(float(held_qty) * price - float(own["cost"]))
			items.append(UiKit.stat(_t("UI_HOLD") % held_qty, _signed(pl), UiKit.signed_tone(float(pl))))
		var buy_btn: Button = UiKit.button("+%d (%s)" % [step, Msg.money(buy_cost)], _do(hud, {"type": "STOCK_TRADE", "sym": s, "qty": step}), "", "", true)
		buy_btn.disabled = cash < buy_cost or int(float(step) * price) > avail_room
		var sell_lbl: String = "-%d (%s)" % [sell_qty, Msg.money(sell_get)] if held_qty > 0 else "-%d" % step
		var sell_btn: Button = UiKit.button(sell_lbl, _do(hud, {"type": "STOCK_TRADE", "sym": s, "qty": -step}), "", "", true)
		sell_btn.disabled = held_qty <= 0
		items.append(UiKit.row([buy_btn, sell_btn], UiKit.SP_2))
		out.add_child(UiKit.card(items))


# ===== 상품 거래 =====
static func _goods(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var desk: GDScript = Ext.MODULES["goods"]
	var d: Dictionary = Ext.data(eng, "goods")
	var cash: int = int(eng.get_player()["cash"])
	var held_n: int = desk.held(d)
	var cap: int = int(d["stores"]) * desk.STORE_SIZE
	var store_cost: int = desk.STORE_COST * int(d["stores"])

	# 1단: 한 줄 답
	var verdict: String = _l("창고 %d / %d 묶음 사용 중", "Storage %d / %d lots used") % [held_n, cap]
	var detail: String = _l("창고가 가득 찼습니다. 팔거나 창고를 늘리세요.", "Storage is full. Sell stock or expand storage.") if held_n >= cap else _t("UI_GOODS_HELP")
	out.add_child(UiKit.summary_card(verdict, detail, UiKit.GOLD if held_n >= cap else UiKit.SKY, "station"))

	# 2단: 창고 늘리기
	var expand_btn: Button = UiKit.button(_t("UI_GOODS_MORE") % Msg.money(store_cost), _do(hud, {"type": "GOODS_STORE"}), "", "", true)
	expand_btn.disabled = cash < store_cost
	out.add_child(UiKit.card([
		UiKit.meter(_t("UI_GOODS_STORE"), float(held_n), float(maxi(1, cap)), "%d / %d" % [held_n, cap], UiKit.GOLD if held_n >= cap else UiKit.SKY),
		expand_btn
	]))

	# 3단: 화물별 거래(보유 중이거나 시세가 싼 화물을 먼저 보여 준다)
	var opts: Array = desk.options(eng)
	opts.sort_custom(func(a: String, b: String) -> bool:
		var ha: int = int((d["own"].get(a, {}) as Dictionary).get("lots", 0))
		var hb: int = int((d["own"].get(b, {}) as Dictionary).get("lots", 0))
		if (ha > 0) != (hb > 0):
			return ha > 0
		return float(eng.state["market_mult"].get(a, 1.0)) < float(eng.state["market_mult"].get(b, 1.0)))
	for c: String in opts:
		var m: float = float(eng.state["market_mult"].get(c, 1.0))
		var unit: float = desk.price(eng, c)
		var own: Dictionary = d["own"].get(c, {"lots": 0, "cost": 0.0})
		var lots_held: int = int(own["lots"])
		var line := Sparkline.new()
		line.values = (d["log"] as Dictionary).get(c, [m])
		line.custom_minimum_size = Vector2(0, 30)
		var level_txt: String = "%d%%" % roundi(m * 100.0)
		if m < 0.95:
			level_txt += _l(" (저가)", " (Low)")
		elif m > 1.05:
			level_txt += _l(" (고가)", " (High)")
		var items: Array = [
			UiKit.stat(Names.cargo(c), Msg.money(int(unit))),
			UiKit.stat(_t("UI_GOODS_LEVEL"), level_txt, UiKit.GOOD if m < 0.95 else (UiKit.BAD if m > 1.05 else UiKit.TEXT)),
			line
		]
		if lots_held > 0:
			var pl: int = int(float(lots_held) * unit - float(own["cost"]))
			items.append(UiKit.stat(_t("UI_HOLD") % lots_held, _signed(pl), UiKit.signed_tone(float(pl))))
		var cost1: int = ceili(unit * (1.0 + desk.SPREAD))
		var cost5: int = ceili(unit * 5.0 * (1.0 + desk.SPREAD))
		var b1: Button = UiKit.button("+1", _do(hud, {"type": "GOODS_TRADE", "cargo": c, "lots": 1}), "", "", true)
		b1.disabled = held_n + 1 > cap or cash < cost1
		var b5: Button = UiKit.button("+5", _do(hud, {"type": "GOODS_TRADE", "cargo": c, "lots": 5}), "", "", true)
		b5.disabled = held_n + 5 > cap or cash < cost5
		var bs: Button = UiKit.button(_l("전량 팔기", "Sell all") if lots_held > 0 else _t("UI_SELL"), _do(hud, {"type": "GOODS_TRADE", "cargo": c, "lots": -1000}), "", "", true)
		bs.disabled = lots_held <= 0
		items.append(UiKit.row([b1, b5, bs], UiKit.SP_2))
		out.add_child(UiKit.card(items))


# ===== 연구소와 임원 =====
# "여객 운임 +3%"처럼 효과를 사람이 읽는 말로. 이로우면 초록(파랑), 해로우면 빨강(주황)
static func _fx(fx: Dictionary) -> Array:
	var out: Array = []
	for k: String in fx:
		var pct: float = (float(fx[k]) - 1.0) * 100.0
		if absf(pct) < 0.05:
			continue
		var good: bool = (pct > 0.0) == (k in ["speed", "fare_pax", "fare_freight", "growth", "repair"])
		out.append(UiKit.stat(_t("FX_" + k.to_upper()), "✓" if k == "repair" else ("%+.0f%%" % pct if absf(pct - roundf(pct)) < 0.05 else "%+.1f%%" % pct), UiKit.GOOD if good else UiKit.BAD))
	return out


static func _lab(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var lab: GDScript = Ext.MODULES["lab"]
	var d: Dictionary = Ext.data(eng, "lab")
	var job: Dictionary = d["job"]
	var done_n: int = (d["done"] as Array).size() + (d["common"] as Array).size()
	var total_n: int = lab.TECHS.size()

	# 1단: 한 줄 답
	if not job.is_empty():
		var rec_now: Dictionary = lab.TECHS[job["tech"]]
		out.add_child(UiKit.summary_card(_l("연구 중: %s", "Researching: %s") % Names.t(rec_now["name"]), _l("%s · 전체 %d / %d 완료", "%s · %d / %d complete") % [_t("UI_MONTHS") % int(job["left"]), done_n, total_n], UiKit.SKY, "wrench"))
	else:
		out.add_child(UiKit.summary_card(_t("UI_LAB_SUM") % [done_n, total_n], _t("UI_LAB_HELP"), UiKit.GOOD if done_n >= total_n else UiKit.GOLD, "wrench"))

	# 2단: 자동 연구 토글 + 갈래별 다음 기술(목록에 여러 단추가 있으므로 일반 강조 유지)
	out.add_child(UiKit.button(_t("UI_LAB_AUTO_ON") if d["auto"] else _t("UI_LAB_AUTO_OFF"), _do(hud, {"type": "LAB_AUTO", "on": not d["auto"]}), "On" if d["auto"] else "", "", true))
	var cash: int = int(eng.get_player()["cash"])
	for b: String in lab.BRANCHES:
		var line: Array = lab.line(b)
		var got: int = line.filter(func(t: String) -> bool: return lab.known(d, t)).size()
		out.add_child(UiKit.stat(_t("UI_LAB_" + b.to_upper()), "●".repeat(got) + "○".repeat(line.size() - got), UiKit.SKY))
		var tech: String = lab.next_of(d, b)
		if tech == "":
			out.add_child(UiKit.card([UiKit.label(_t("UI_LAB_ALL"), "Dim", true)]))
			continue
		var rec: Dictionary = lab.TECHS[tech]
		var items: Array = [UiKit.stat(Names.t(rec["name"]), str(int(rec["year"])), UiKit.DIM), UiKit.label(Names.t(String(rec["name"]) + " · about"), "Dim", true)]
		items.append_array(_fx(rec["fx"]))
		var early: bool = int(eng.state["year"]) < int(rec["year"])
		if job.get("tech", "") == tech:
			var bar := ProgressBar.new()
			bar.max_value = job["all"]
			bar.value = int(job["all"]) - int(job["left"])
			bar.show_percentage = false
			bar.custom_minimum_size.y = UiKit.SP_1
			items.append(UiKit.stat(_t("UI_LAB_NOW"), _t("UI_MONTHS") % int(job["left"]), UiKit.SKY))
			items.append(bar)
			out.add_child(UiKit.card(items))
		else:
			var cost: int = lab.cost_of(eng, tech)
			var go: Button = UiKit.button(_t("UI_LAB_FROM") % int(rec["year"]) if early else _t("UI_LAB_GO") % [Msg.money(cost), lab.months_of(eng, tech)], _do(hud, {"type": "LAB_START", "tech": tech}), "", "", true)
			go.disabled = early or not job.is_empty() or cash < cost
			items.append(go)
			out.add_child(UiKit.locked_card(items) if early else UiKit.card(items))

	# 3단: 누적 효과
	if not (d["fx"] as Dictionary).is_empty():
		out.add_child(UiKit.section_head(_t("UI_LAB_TOTAL")))
		out.add_child(UiKit.card(_fx(d["fx"])))


static func _person(eng: TycoonEngine, p: Dictionary, title: String) -> Array:
	var staff: GDScript = Ext.MODULES["staff"]
	var face: Portrait = Portrait.make("staff:%d" % int(p["who"]), 60)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var words: VBoxContainer = UiKit.col([UiKit.label(Names.t(staff.PEOPLE[p["who"]]), "Strong"), UiKit.label(title, "Dim"), UiKit.label("★".repeat(int(p["skill"])) + "☆".repeat(5 - int(p["skill"])) + "  " + _t("TRAIT_" + String(p["trait"]).to_upper()), "Dim")], UiKit.SP_1)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var items: Array = [UiKit.row([face, words], UiKit.SP_2)]
	items.append_array(_fx(staff.effects(p)))
	items.append(UiKit.stat(_t("UI_STAFF_PAY"), "-" + Msg.money(staff.pay_of(eng, p)), UiKit.GOLD))
	return items


static func _staff(hud: HudController, out: VBoxContainer) -> void:
	var eng: TycoonEngine = hud.engine
	var staff: GDScript = Ext.MODULES["staff"]
	var d: Dictionary = Ext.data(eng, "staff")
	var seats: Dictionary = d["seats"]
	var pay_sum: int = 0
	var expiring: int = 0
	for seat: String in seats:
		var p: Dictionary = seats[seat]
		pay_sum += int(staff.pay_of(eng, p))
		if int(p["left"]) <= 3 and not d["auto"]:
			expiring += 1

	# 1단: 한 줄 답
	if expiring > 0:
		out.add_child(UiKit.summary_card(_l("임원 %d명 계약 만료 임박", "%d contract(s) expiring soon") % expiring, _l("월급 합계 -%s · 아래에서 계약을 연장하세요.", "Monthly payroll -%s · Renew below.") % Msg.money(pay_sum), UiKit.BAD, "alert"))
	elif seats.is_empty():
		out.add_child(UiKit.summary_card(_l("임원이 아직 없습니다 (0 / 4)", "No executives hired (0 / 4)"), _t("UI_STAFF_HELP"), UiKit.SKY, "goal"))
	else:
		out.add_child(UiKit.summary_card(_t("UI_STAFF_SUM") % seats.size(), _l("월급 합계 -%s · %s", "Monthly payroll -%s · %s") % [Msg.money(pay_sum), _t("UI_STAFF_AUTO_ON" if d["auto"] else "UI_STAFF_AUTO_OFF")], UiKit.GOOD, "goal"))

	# 2단: 자동 연장 + 현재 임원(만료 임박 먼저)
	out.add_child(UiKit.button(_t("UI_STAFF_AUTO_ON") if d["auto"] else _t("UI_STAFF_AUTO_OFF"), _do(hud, {"type": "STAFF_AUTO", "on": not d["auto"]}), "On" if d["auto"] else "", "", true))
	var seat_order: Array = staff.SEATS.keys()
	seat_order.sort_custom(func(a: String, b: String) -> bool:
		var ha: bool = seats.has(a)
		var hb: bool = seats.has(b)
		if ha != hb:
			return ha
		if ha and hb:
			return int(seats[a]["left"]) < int(seats[b]["left"])
		return a < b)
	for seat: String in seat_order:
		var title: String = _t("SEAT_" + seat.to_upper())
		if not seats.has(seat):
			out.add_child(UiKit.locked_card([UiKit.stat(title, _t("UI_STAFF_NONE"), UiKit.DIM_LOCKED)]))
			continue
		var p: Dictionary = seats[seat]
		var items: Array = _person(eng, p, title)
		var urgent: bool = int(p["left"]) <= 3 and not d["auto"]
		items.append(UiKit.stat(_t("UI_STAFF_LEFT"), _t("UI_MONTHS") % int(p["left"]), UiKit.BAD if urgent else UiKit.TEXT))
		var sev_pay: String = Msg.money(staff.pay_of(eng, p) * 3)
		var who_name: String = Names.t(staff.PEOPLE[p["who"]])
		var acts: Array = [UiKit.button(_t("UI_STAFF_FIRE"), func() -> void: hud.ask(_t("UI_STAFF_FIRE"), _l("%s 임원을 내보내면 퇴직금 %s가 듭니다.", "Letting %s go costs %s in severance.") % [who_name, sev_pay], {"type": "STAFF_FIRE", "seat": seat}, "Danger"), "", "", true)]
		if int(p["left"]) <= 6 and not d["auto"]:
			acts.push_front(UiKit.button(_t("UI_STAFF_RENEW"), _do(hud, {"type": "STAFF_RENEW", "seat": seat}), "Primary" if urgent else "On", "", true))
		items.append(UiKit.row(acts, UiKit.SP_2))
		out.add_child(UiKit.card(items))

	# 3단: 지원자(여러 카드이므로 일반 단추 유지, 자금 부족 시 비활성)
	out.add_child(UiKit.section_head(_t("UI_STAFF_FIND")))
	var cash: int = int(eng.get_player()["cash"])
	for p: Dictionary in d["pool"]:
		var fee: int = staff.pay_of(eng, p) * 2
		var items: Array = _person(eng, p, _t("SEAT_" + String(p["seat"]).to_upper()))
		var hire_btn: Button = UiKit.button(_t("UI_STAFF_SWAP" if seats.has(p["seat"]) else "UI_STAFF_HIRE") % Msg.money(fee), _do(hud, {"type": "STAFF_HIRE", "person": int(p["id"])}), "", "", true)
		hire_btn.disabled = cash < fee
		items.append(hire_btn)
		out.add_child(UiKit.card(items))
	out.add_child(UiKit.label(_t("UI_STAFF_NEXT"), "Dim", true))


static func _tr_or(key: String, fallback: String) -> String:
	var s: String = _t(key)
	return fallback if s == key else s
