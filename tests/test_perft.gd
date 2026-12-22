extends SceneTree

## Deep headless perft suite for standard chess reference positions.

const POSITIONS := [
	["startpos", "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", 4, 197281],
	["kiwipete", "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", 3, 97862],
	["pos3", "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", 4, 43238],
	["pos4", "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", 3, 9467],
	["pos5", "rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8", 3, 62379],
	["pos6", "r4rk1/1pp1qppp/p1np1n2/2b1p1B1/2B1P1b1/P1NP1N2/1PP1QPPP/R4RK1 w - - 0 10", 3, 89890],
]


func _init() -> void:
	var failures := 0
	for entry in POSITIONS:
		var name: String = entry[0]
		var fen: String = entry[1]
		var depth: int = entry[2]
		var expected: int = entry[3]
		var engine := ChessEngine.new(fen)
		var start := Time.get_ticks_msec()
		var nodes := engine.perft(depth)
		var elapsed := Time.get_ticks_msec() - start
		var ok: bool = nodes == expected
		if not ok:
			failures += 1
		print("%s depth %d: %d (expected %d) %s [%d ms]" % [
			name, depth, nodes, expected, "OK" if ok else "FAIL", elapsed
		])
	print("PERFT FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
