pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var snapshot: ({name: 'Today', version: '', lists: [], tasks: [], path: ''})
    readonly property var list: snapshot.tasks
    property var removed: null
    property bool failed: false
    property var queue: []
    property bool busy: false
    signal createFinished(bool succeeded)
    readonly property string script: Quickshell.shellPath('scripts/ink_tasks.py')

    function request(action, line = 0, title = '', name = snapshot.name) {
        queue.push([action, name, snapshot.version, String(line), title])
        runNext()
    }
    function runNext() {
        if (busy || !queue.length) return
        busy = true
        worker.command = ['python3', '-I', script].concat(queue.shift())
        worker.running = true
    }
    function refresh() { request('list') }
    function addTask(text) { if (text.trim()) request('add', 0, text.trim()) }
    function markDone(i) { if (!list[i].done) request('toggle', list[i].line) }
    function markUnfinished(i) { if (list[i].done) request('toggle', list[i].line) }
    function deleteItem(i) { request('remove', list[i].line) }
    function undo() {
        if (removed) request('undo', removed.line, removed.raw)
        removed = null
    }
    Component.onCompleted: refresh()
    Timer { id: expiry; interval: 5000; onTriggered: root.removed = null }
    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const next = JSON.parse(text)
                    const prev = root.snapshot
                    if (next.version !== prev.version || next.name !== prev.name) {
                        root.removed = next.undo
                        if (next.undo) expiry.restart()
                        root.snapshot = next
                    } else if (JSON.stringify(next.lists) !== JSON.stringify(prev.lists)) {
                        root.snapshot = next
                    }
                    if (worker.command[3] !== 'list') root.failed = false
                    if (worker.command[3] === 'create') root.createFinished(true)
                } catch (error) {
                    if (worker.command[3] === 'create') {
                        root.createFinished(false)
                    } else {
                        root.failed = true
                        if (worker.command[3] !== 'list') root.refresh()
                    }
                }
            }
        }
        onExited: {
            root.busy = false
            Qt.callLater(root.runNext)
        }
    }
    FileView {
        path: root.snapshot.path
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            if (text() !== root.snapshot.source) root.refresh()
        }
        onLoadFailed: if (root.snapshot.tasks.length) root.refresh()
    }
    FileView {
        path: Quickshell.env('HOME') + '/Notes/.ink-active'
        watchChanges: true
        onFileChanged: reload()
        onLoaded: if (text().trim() !== root.snapshot.name) root.refresh()
    }
}
