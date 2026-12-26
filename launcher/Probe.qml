import QtQuick
import Quickshell
import Quickshell.Io
import "AppSearch.js" as Search

ShellRoot {
    id: root
    property var live: DesktopEntries.applications.values
    property var apps: []
    property var hidden: JSON.parse(Quickshell.env("HIDDEN_IDS"))
    property var tests: ["", "c", "co", "cod", "code", "codex", "chr", "term", "ff",
                         "web browser", "  WEB  browser ", "zzzxq", "é", "git", "g h", "abcde", "abcdef"]
    property var cases: [[""], ["c", "co", "cod", "code", "codex"], ["web browser"]]
    property var samples: []
    property int test: 0
    property int scenario: 0
    property int batch: -5
    property int step: 0
    property int size: 50
    property real startTime
    property real jsTime
    property bool synthetic: true
    property bool checking: true

    function blocked(e) { return hidden[e.id] === true }
    function send(q) { worker.write(JSON.stringify(q) + "\n") }
    function load() {
        send(apps.map(e => ({
            id:e.id || "", name:e.name || "", generic:e.genericName || "",
            comment:e.comment || "", keywords:Search.keywordText(e),
            hidden:!!e.noDisplay || blocked(e)
        })))
    }
    function verify(data) {
        const q = tests[test]
        const expected = Search.sortedEntries(apps, q, blocked).map(r => [apps.indexOf(r.entry), r.score])
        const actual = JSON.parse(data).map(r => [r.index, r.score])
        if (JSON.stringify(expected) !== JSON.stringify(actual)) {
            console.error("Mismatch", test, JSON.stringify(expected), JSON.stringify(actual))
            Qt.quit()
            return
        }
        if (++test < tests.length) { send(tests[test]); return }
        if (synthetic) {
            synthetic = false
            apps = live.slice()
            test = 0
            load()
            return
        }
        const visible = Search.sortedEntries(apps, "", blocked).length
        if (!visible) { console.error("Empty desktop"); Qt.quit(); return }
        console.log("CHECKED", apps.length, visible, tests.length)
        if (Quickshell.env("CHECK_ONLY") === "1") { Qt.quit(); return }
        checking = false
        runBatch()
    }
    function runBatch() {
        const sequence = cases[scenario]
        const before = Date.now()
        for (let i=0; i<size; ++i) {
            const rows = Search.sortedEntries(apps, sequence[i % sequence.length], blocked)
            const results = rows.map(r => r.entry)
        }
        jsTime = Date.now() - before
        step = 0
        startTime = Date.now()
        send(sequence[0])
    }
    function receive(data) {
        if (data === "ready") { send(tests[0]); return }
        if (checking) { verify(data); return }
        const results = JSON.parse(data).map(r => apps[r.index])
        const sequence = cases[scenario]
        if (++step < size) { send(sequence[step % sequence.length]); return }
        const elapsed = Date.now() - startTime
        if (batch >= 0) samples.push([jsTime, elapsed])
        if (++batch === 30) {
            console.log("RESULT", JSON.stringify({queries:sequence, calls:size, milliseconds:samples}))
            samples = []
            batch = -5
            if (++scenario === cases.length) { Qt.quit(); return }
        }
        Qt.callLater(runBatch)
    }
    Process {
        id: worker
        command: [Quickshell.env("SEARCH")]
        stdinEnabled: true
        running: true
        stdout: SplitParser { onRead: data => root.receive(data) }
    }
    Timer {
        interval: 500
        running: true
        onTriggered: {
            apps = [{id:"org.Test", name:"AlphaBeta", keywords:["Cool", "Delta", "Echo", "Foxtrot"]},
                    {id:"org.Other", name:"AlphaBeta", comment:"web browser"},
                    {id:"fallback", name:"", genericName:"Café"},
                    {id:"one",name:"🚀Code", keywords:["web","browser"]},
                    {id:"hidden",name:"Code",noDisplay:true}, {id:"",name:""}]
            load()
        }
    }
}
