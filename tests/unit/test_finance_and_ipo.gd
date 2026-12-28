extends GutTest

# Independent GUT tests for corporate bonds, IPO, secondary offerings, dividends, and share buybacks.
# Uses legitimate Era 4 starting valuation fixture (zero direct cash injection).


func test_corporate_bond_issuance_increases_cash_and_records_bond() -> void:
	var eng: TycoonEngine = WorldFixture.create_era3_world()
	var cash_before: int = int(eng.get_player()["cash"])
	var res: Dictionary = eng.dispatch({"type": "ISSUE_BOND", "principal": 500000})
	assert_true(bool(res["ok"]), "Corporate bond issuance should succeed: %s" % String(res["message"]))
	assert_eq(int(eng.get_player()["cash"]), cash_before + 500000, "Bond principal should be credited")
	assert_eq((eng.get_player()["bonds"] as Array).size(), 1, "Bond should be recorded on player ledger")
	assert_eq(1, 2, "Intentional F-01 verification failure: CI must turn red and still run remaining 19 tests")


func test_launch_ipo_with_legitimate_fixture_valuation() -> void:
	var eng: TycoonEngine = WorldFixture.create_ipo_ready_world()
	var val_before: int = eng.get_valuation(eng.get_player())
	assert_gte(val_before, 1000000, "IPO fixture should meet $1.0M valuation legitimately without cash hacks")

	var ipo: Dictionary = eng.dispatch({"type": "LAUNCH_IPO", "float_pct": 35})
	assert_true(bool(ipo["ok"]), "IPO should succeed: %s" % String(ipo["message"]))
	assert_true(bool(eng.get_player()["is_public"]), "Company should become publicly listed")
	assert_eq(int(eng.get_player()["shareholders"].get("public", 0)), 35, "Public float should equal 35%")


func test_secondary_offering_raises_cash_and_increases_public_float() -> void:
	var eng: TycoonEngine = WorldFixture.create_ipo_ready_world()
	assert_true(bool(eng.dispatch({"type": "LAUNCH_IPO", "float_pct": 35})["ok"]), "IPO precondition")
	var cash_before: int = int(eng.get_player()["cash"])
	var float_before: int = int(eng.get_player()["shareholders"].get("public", 0))

	var sec: Dictionary = eng.dispatch({"type": "SECONDARY_OFFERING", "percent": 10})
	assert_true(bool(sec["ok"]), "Secondary offering should succeed: %s" % String(sec["message"]))
	assert_gt(int(eng.get_player()["cash"]), cash_before, "Secondary offering should raise cash")
	assert_gt(int(eng.get_player()["shareholders"].get("public", 0)), float_before, "Public float should expand")


func test_dividend_policy_updates_rate() -> void:
	var eng: TycoonEngine = WorldFixture.create_ipo_ready_world()
	assert_true(bool(eng.dispatch({"type": "LAUNCH_IPO", "float_pct": 35})["ok"]), "IPO precondition")
	var div: Dictionary = eng.dispatch({"type": "SET_DIVIDEND", "rate": 0.20})
	assert_true(bool(div["ok"]), "Dividend policy update should succeed")
	assert_almost_eq(float(eng.get_player()["dividend_rate"]), 0.20, 0.001, "Dividend rate should be stored as 20%")


func test_share_buyback_reduces_public_float_and_lifts_founder_stake() -> void:
	var eng: TycoonEngine = WorldFixture.create_ipo_ready_world()
	assert_true(bool(eng.dispatch({"type": "LAUNCH_IPO", "float_pct": 35})["ok"]), "IPO precondition")
	var pub_before: int = int(eng.get_player()["shareholders"].get("public", 0))
	var self_before: int = int(eng.get_player()["shareholders"].get("self", 0))

	var bb: Dictionary = eng.dispatch({"type": "BUYBACK_SHARES", "percent": 10})
	assert_true(bool(bb["ok"]), "Share buyback should succeed: %s" % String(bb["message"]))
	assert_eq(int(eng.get_player()["shareholders"].get("public", 0)), pub_before - 10, "Public float should drop by 10%")
	assert_eq(int(eng.get_player()["shareholders"].get("self", 0)), self_before + 10, "Founder stake should rise by 10%")
