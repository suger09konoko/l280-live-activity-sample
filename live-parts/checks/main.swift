// L-322 fixed checks for the lock-screen layout rules (no device needed).
// Build & run (macOS or Linux):
//   swiftc -D STATUS_DISPLAY_CHECK LiveBridgeKit/ActivityAttributes.swift checks/main.swift -o display-check && ./display-check
// Exit code 0 = all passed.

import Foundation

var failures = 0
var passed = 0
func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok { passed += 1; print("PASS \(name)") }
    else { failures += 1; print("FAIL \(name) \(detail())") }
}
func snap(_ state: String = "live", w: Int = 0, r: Int = 0, s: Int = 0, latest: String? = nil, seq: Int = 1) -> StatusWorkSnapshot {
    StatusWorkSnapshot(seq: seq, at: 0, state: state, waiting: w, running: r, stopped: s, latest: latest)
}

// ① 0件の項目は隠れる
do {
    let d = StatusLiveDisplay.make(snap(w: 0, r: 3, s: 0, latest: "A"), isStale: false)
    check("zero: waiting 0 -> no big line", d.headline == nil, "\(d)")
    check("zero: stopped 0 -> only 動作中", d.details == ["動作中 3"], "\(d.details)")
    let d2 = StatusLiveDisplay.make(snap(w: 2, r: 0, s: 0), isStale: false)
    check("zero: running/stopped 0 -> no small line", d2.detailLine == nil, "\(d2)")
    check("zero: running 0 -> no latest line", d2.latest == nil, "\(d2)")
    let d3 = StatusLiveDisplay.make(snap(w: 0, r: 0, s: 4), isStale: false)
    check("zero: only 止まり", d3.headline == nil && d3.details == ["止まり 4"], "\(d3)")
    let d4 = StatusLiveDisplay.make(snap("empty"), isStale: false)
    check("zero: all 0 -> placeholder only", d4.headline == nil && d4.details.isEmpty && d4.latest == nil
          && d4.placeholder == StatusLiveDisplay.emptyText, "\(d4)")
    let d5 = StatusLiveDisplay.make(snap(w: 1, r: 1, s: 1, latest: "X"), isStale: false)
    check("zero: no placeholder when something shows", d5.placeholder == nil, "\(d5)")
    check("small line order and separator", d5.detailLine == "動作中 1 ・ 止まり 1", "\(String(describing: d5.detailLine))")
    check("latest line text", d5.latest == "最新：X", "\(String(describing: d5.latest))")
}

// ② stale で全体が薄くなり文言が出る
do {
    for (label, s, flag) in [("state stale", snap("stale", w: 5, r: 10), false),
                             ("state offline", snap("offline"), false),
                             ("iOS isStale", snap("live", w: 5, r: 10), true)] {
        let d = StatusLiveDisplay.make(s, isStale: flag)
        check("stale(\(label)): dimmed", d.dimmed, "\(d)")
        check("stale(\(label)): notice", d.notice == "更新が止まっています", "\(String(describing: d.notice))")
    }
    let live = StatusLiveDisplay.make(snap("live", w: 5, r: 10), isStale: false)
    check("live: not dimmed, no notice", !live.dimmed && live.notice == nil, "\(live)")
    let staleKeeps = StatusLiveDisplay.make(snap("stale", w: 5, r: 10, latest: "Y"), isStale: false)
    check("stale keeps counts (only faded)", staleKeeps.headline == "判断待ち 5件" && staleKeeps.details == ["動作中 10"], "\(staleKeeps)")
    check("stale opacity is a fade (0<x<1)", StatusLiveStyle.staleOpacity > 0 && StatusLiveStyle.staleOpacity < 1)
    check("stale after 10 min (L-308 contract)", StatusLiveStyle.staleAfterSeconds == 600)
}

// ③ 判断待ちが大きい表示
do {
    let d = StatusLiveDisplay.make(snap(w: 5, r: 10, s: 0, latest: "note公開"), isStale: false)
    check("big: headline text", d.headline == "判断待ち 5件", "\(String(describing: d.headline))")
    check("big: headline > 2x small", StatusLiveStyle.headlineSize >= StatusLiveStyle.detailSize * 2)
    check("big: latest is the smallest/bottom", StatusLiveStyle.latestSize <= StatusLiveStyle.detailSize)
}

// 受け取り（壊れた JSON・古い seq）
do {
    let good = #"{"v":1,"seq":7,"at":"2026-12-13T08:00:00.000Z","state":"live","waiting":5,"running":10,"stopped":0,"latest":"note公開：試し売り","latestId":"L-1","registryAgeMin":2}"#
    let p = StatusWorkSnapshot.parse(json: good)
    check("parse: contract v1", p?.seq == 7 && p?.waiting == 5 && p?.running == 10 && p?.latest == "note公開：試し売り", "\(String(describing: p))")
    check("parse: at as epoch", p?.at == 1_797_148_800, "\(String(describing: p?.at))")
    let nullLatest = #"{"v":1,"seq":1,"at":"2026-12-13T08:00:00Z","state":"empty","waiting":0,"running":0,"stopped":0,"latest":null}"#
    check("parse: latest null", StatusWorkSnapshot.parse(json: nullLatest)?.latest == nil && StatusWorkSnapshot.parse(json: nullLatest) != nil)
    for bad in ["", "not json", "[]", #"{"v":2,"seq":1,"state":"live","waiting":0,"running":0,"stopped":0}"#,
                #"{"v":1,"seq":1,"state":"weird","waiting":0,"running":0,"stopped":0}"#,
                #"{"v":1,"seq":1,"state":"live","waiting":"5","running":0,"stopped":0}"#,
                #"{"v":1,"seq":1,"state":"live","waiting":1.5,"running":0,"stopped":0}"#] {
        check("parse: rejects \(bad.prefix(30))", StatusWorkSnapshot.parse(json: bad) == nil)
    }
    var g = StatusSeqGate()
    check("seq: first accepted", g.accept(3))
    check("seq: same dropped", !g.accept(3))
    check("seq: older dropped", !g.accept(2))
    check("seq: newer accepted", g.accept(4))
    g.reset()
    check("seq: after start reset, low seq accepted", g.accept(0))
}

print("\(passed) passed, \(failures) failed")
exit(failures == 0 ? 0 : 1)
