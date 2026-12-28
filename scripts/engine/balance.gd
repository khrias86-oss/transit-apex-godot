class_name Balance
extends RefCounted

# 밸런스 숫자는 모두 여기서 고친다. 콘텐츠 목록(화물·차량·산업)은 game_data.gd에 있다.

# ----- 건설 -----
const UNDO_DEPTH: int = 15
const UNDO_GRACE_TICKS: int = 30        # 이 안에 되돌리면 전액 환불(3일)
const UNDO_LATE_REFUND: float = 0.75    # 그 뒤 환불 비율
const MAX_BRIDGE_SPAN: int = 8
