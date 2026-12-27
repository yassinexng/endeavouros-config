import qs.modules.common
import qs.modules.common.models
import qs.modules.common.functions
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
pragma Singleton
pragma ComponentBehavior: Bound

/**
 * Provides a list of wallpapers and an "apply" action that calls the existing
 * switchwall.sh script. Pretty much a limited file browsing service.
 */
Singleton {
    id: root

    property alias directory: folderModel.folder
    readonly property string effectiveDirectory: FileUtils.trimFileProtocol(folderModel.folder.toString())
    readonly property string inkFolder: Quickshell.env("HOME") + "/Pictures/Ink"
    property url defaultFolder: Qt.resolvedUrl(inkFolder)
    property alias folderModel: folderModel // Expose for direct binding when needed
    property string searchQuery: ""
    readonly property list<string> extensions: [ // TODO: add videos
        "jpg", "jpeg", "png", "webp", "avif", "bmp", "svg"
    ]
    property int previewRevision: 0

    signal changed()

    function load () {} // For forcing initialization

    function openFallbackPicker(darkMode = Appearance.m3colors.darkmode) {
        Quickshell.execDetached([Directories.wallpaperSwitchScriptPath, "--mode", darkMode ? "dark" : "light"]);
    }

    function apply(path, darkMode = Appearance.m3colors.darkmode) {
        if (!path || path.length === 0) return;
        if (path.startsWith(inkFolder + "/") && path.endsWith(".jpg")) {
            Config.options.background.wallpaperPath = path
            root.changed()
            return
        }
        Quickshell.execDetached([Directories.wallpaperSwitchScriptPath, "--mode", darkMode ? "dark" : "light", "--image", path]);
        root.changed()
    }

    Process {
        id: selectProc
        property string filePath: ""
        property bool darkMode: Appearance.m3colors.darkmode
        function select(filePath, darkMode = Appearance.m3colors.darkmode) {
            selectProc.filePath = filePath
            selectProc.darkMode = darkMode
            selectProc.exec(["test", "-d", FileUtils.trimFileProtocol(filePath)])
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                setDirectory(selectProc.filePath);
                return;
            }
            root.apply(selectProc.filePath, selectProc.darkMode);
        }
    }

    function select(filePath, darkMode = Appearance.m3colors.darkmode) {
        selectProc.select(filePath, darkMode);
    }

    function randomFromCurrentFolder(darkMode = Appearance.m3colors.darkmode) {
        const choices = []
        for (let i = 0; i < folderModel.count; ++i) {
            const path = folderModel.get(i, "filePath")
            if (path && path !== Config.options.background.wallpaperPath && !folderModel.isFolder(i))
                choices.push(path)
        }
        if (choices.length) root.apply(choices[Math.floor(Math.random() * choices.length)], darkMode)
    }

    Process {
        id: validateDirProc
        property string nicePath: ""
        function setDirectoryIfValid(path) {
            validateDirProc.nicePath = FileUtils.trimFileProtocol(path).replace(/\/+$/, "")
            if (/^\/*$/.test(validateDirProc.nicePath)) validateDirProc.nicePath = "/";
            validateDirProc.exec([
                "bash", "-c",
                'if [ -d "$1" ]; then echo dir; elif [ -f "$1" ]; then echo file; else echo invalid; fi',
                "validate-directory", validateDirProc.nicePath
            ])
        }
        stdout: StdioCollector {
            onStreamFinished: {
                    root.directory = Qt.resolvedUrl(validateDirProc.nicePath)
                const result = text.trim()
                if (result === "dir") {
                } else if (result === "file") {
                    root.directory = Qt.resolvedUrl(FileUtils.parentDirectory(validateDirProc.nicePath))
                } else {
                    // Ignore
                }
            }
        }
    }
    function setDirectory(path) {
        validateDirProc.setDirectoryIfValid(path)
    }
    function navigateUp() {
        folderModel.navigateUp()
    }
    function navigateBack() {
        folderModel.navigateBack()
    }
    function navigateForward() {
        folderModel.navigateForward()
    }

    // Small previews, made once in the background, so the picker never decodes full-size images.
    property var previews: ({})
    readonly property string previewKey: `${folderModel.folder}|${folderModel.count}|${previewRevision}`
    onPreviewKeyChanged: previewDelay.restart()
    Timer {
        id: previewDelay
        interval: 400
        onTriggered: {
            if (previewProc.running) { previewProc.again = true; return; }
            previewProc.command = ["nice", "-n", "15", "python3", Quickshell.shellPath("scripts/images/previews.py"), FileUtils.trimFileProtocol(decodeURIComponent(`${folderModel.folder}`))];
            previewProc.running = true;
        }
    }
    Process {
        id: previewProc
        property bool again: false
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.previews = Object.assign({}, root.previews, JSON.parse(text)); }
                catch (e) { console.warn("[Wallpapers] previews:", e); }
            }
        }
        onExited: if (again) { again = false; previewDelay.restart(); }
    }

    // Folder model
    FolderListModelWithHistory {
        id: folderModel
        folder: Qt.resolvedUrl(root.defaultFolder)
        caseSensitive: false
        nameFilters: root.extensions.map(ext => `*${searchQuery.split(" ").filter(s => s.length > 0).map(s => `*${s}*`)}*.${ext}`)
        showDirs: true
        showDotAndDotDot: false
        showOnlyReadable: true
        sortField: FolderListModel.Time
        sortReversed: false
    }

    IpcHandler {
        target: "wallpapers"

        function clearPreviewCache(): void {
            // Stop reusing previous keys; Qt evicts the unreferenced pixmaps.
            root.previewRevision++;
        }

        function apply(path: string): void {
            root.apply(path);
        }
    }
}
