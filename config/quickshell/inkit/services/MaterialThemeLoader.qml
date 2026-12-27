pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

/**
 * Automatically reloads generated material colors.
 * It is necessary to run reapplyTheme() on startup because Singletons are lazily loaded.
 */
Singleton {
    id: root
    property string filePath: Directories.generatedMaterialThemePath
    readonly property var darkRoles: ({
        m3background: () => HudTokens.roleBackground,
        m3onBackground: () => HudTokens.roleText,
        m3surface: () => HudTokens.roleSurface,
        m3surfaceDim: () => HudTokens.roleBackground,
        m3surfaceBright: () => HudTokens.roleFloating,
        m3surfaceContainerLowest: () => HudTokens.roleBackground,
        m3surfaceContainerLow: () => HudTokens.roleSurface,
        m3surfaceContainer: () => HudTokens.roleRaised,
        m3surfaceContainerHigh: () => HudTokens.surfaceStep3,
        m3surfaceContainerHighest: () => HudTokens.roleFloating,
        m3surfaceVariant: () => HudTokens.surfaceStep3,
        m3onSurface: () => HudTokens.roleText,
        m3onSurfaceVariant: () => HudTokens.colNeutral,
        m3outline: () => HudTokens.roleMuted,
        m3outlineVariant: () => HudTokens.edge,
        m3surfaceTint: () => HudTokens.accent,
        m3primary: () => HudTokens.accent,
        m3onPrimary: () => HudTokens.roleBackground,
        m3primaryContainer: () => HudTokens.surfaceStep3,
        m3onPrimaryContainer: () => HudTokens.roleText,
        m3secondary: () => HudTokens.roleFocus,
        m3onSecondary: () => HudTokens.roleBackground,
        m3secondaryContainer: () => HudTokens.roleRaised,
        m3onSecondaryContainer: () => HudTokens.roleText,
        m3secondaryFixed: () => HudTokens.colNeutral,
        m3secondaryFixedDim: () => HudTokens.roleFocus,
        m3onSecondaryFixed: () => HudTokens.roleBackground,
        m3onSecondaryFixedVariant: () => HudTokens.roleSurface
    })
    property var fileRoles: ({})
    readonly property var colors: Appearance.m3colors

    function reapplyTheme() {
        themeFileView.reload()
    }

    function applyColors(fileContent) {
        let json;
        try {
            json = JSON.parse(fileContent)
        } catch (e) {
            console.warn("[MaterialThemeLoader] generated colors not ready:", e);
            return;
        }
        for (const role in darkRoles) {
            if (!(role in fileRoles)) fileRoles[role] = colors[role];
        }
        for (const key in json) {
            if (json.hasOwnProperty(key)) {
                // Convert snake_case to CamelCase
                const camelCaseKey = key.replace(/_([a-z])/g, (g) => g[1].toUpperCase())
                const m3Key = `m3${camelCaseKey}`
                if (m3Key in darkRoles) fileRoles[m3Key] = json[key];
                else colors[m3Key] = json[key];
            }
        }

        colors.m3background = fileRoles.m3background;
        colors.darkmode = colors.m3background.hslLightness < 0.5;
        for (const role in darkRoles)
            colors[role] = colors.darkmode ? Qt.binding(darkRoles[role]) : fileRoles[role];
    }

    function resetFilePathNextTime() {
        resetFilePathNextWallpaperChange.enabled = true
    }

    Connections {
        id: resetFilePathNextWallpaperChange
        enabled: false
        target: Config.options.background
        function onWallpaperPathChanged() {
            root.filePath = ""
            root.filePath = Directories.generatedMaterialThemePath
            resetFilePathNextWallpaperChange.enabled = false
        }
    }

    Timer {
        id: delayedFileRead
        interval: Config.options?.hacks?.arbitraryRaceConditionDelay ?? 100
        repeat: false
        running: false
        onTriggered: {
            root.applyColors(themeFileView.text())
        }
    }

	FileView {
        id: themeFileView
        path: Qt.resolvedUrl(root.filePath)
        watchChanges: true
        onFileChanged: {
            this.reload()
            delayedFileRead.start()
        }
        onLoadedChanged: {
            const fileContent = themeFileView.text()
            root.applyColors(fileContent)
        }
        onLoadFailed: root.resetFilePathNextTime();
    }

    function toggleLightDark() {
        const currentlyDark = Appearance.m3colors.darkmode;
        Quickshell.execDetached([Directories.wallpaperSwitchScriptPath, "--mode", currentlyDark ? "light" : "dark", "--noswitch"]);
    }

    GlobalShortcut {
        name: "toggleLightDark"
        description: "Toggles between dark theme and light theme"

        onPressed: {
            root.toggleLightDark();
        }
    }

    IpcHandler {
        target: "theme"

        function toggleLightDark(): void {
            root.toggleLightDark();
        }
    }
}
