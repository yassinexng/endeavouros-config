pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.services
import qs

Singleton {
    id: root

    readonly property bool noAnimationsArg: {
        const args = Qt.application.arguments;
        for (let i = 0; i < args.length; i++) {
            if (args[i] === "--no-animations") return true;
        }
        return false;
    }

    readonly property bool envReduceMotion: Quickshell.env("HUD_REDUCE_MOTION") === "1"
    readonly property bool configReduceMotion: Config.options.appearance.reduceMotion ?? false
    readonly property bool reduceMotion: noAnimationsArg || envReduceMotion || configReduceMotion || (GlobalStates.reduceMotion ?? false)
    readonly property bool animationsDisabled: reduceMotion

    // Master toggles (default all true; disabled when reduceMotion)
    property bool glow: !reduceMotion
    property bool shimmer: !reduceMotion
    property bool bevel: true
    property bool blur: !reduceMotion
    property bool depthShadow: true
    property bool crossFade: !reduceMotion
    property bool numberTween: !reduceMotion
    property bool lyricsPanel: Config.options.appearance.lyricsPanel ?? true
    property bool scanlines: true

    // Duration helper: returns 0 if reduceMotion is active, otherwise normalMs
    function duration(normalMs) {
        return reduceMotion ? 0 : normalMs;
    }

    function describe() {
        return {
            "reduceMotion": root.reduceMotion,
            "animationsDisabled": root.animationsDisabled,
            "glow": root.glow,
            "shimmer": root.shimmer,
            "bevel": root.bevel,
            "blur": root.blur,
            "depthShadow": root.depthShadow,
            "crossFade": root.crossFade,
            "numberTween": root.numberTween,
            "lyricsPanel": root.lyricsPanel,
            "scanlines": root.scanlines
        };
    }

    IpcHandler {
        target: "effects"

        function toggleGlow() { root.glow = !root.glow; }
        function toggleShimmer() { root.shimmer = !root.shimmer; }
        function toggleScanlines() { root.scanlines = !root.scanlines; }
        function toggleBevel() { root.bevel = !root.bevel; }
        function toggleBlur() { root.blur = !root.blur; }
        function toggleLyricsPanel() { root.lyricsPanel = !root.lyricsPanel; }
        function toggleDepthShadow() { root.depthShadow = !root.depthShadow; }
        function toggleCrossFade() { root.crossFade = !root.crossFade; }
        function toggleNumberTween() { root.numberTween = !root.numberTween; }

        function toggle(feature: string): void {
            if (feature === "glow") root.glow = !root.glow;
            else if (feature === "shimmer") root.shimmer = !root.shimmer;
            else if (feature === "scanlines") root.scanlines = !root.scanlines;
            else if (feature === "bevel") root.bevel = !root.bevel;
            else if (feature === "blur") root.blur = !root.blur;
            else if (feature === "lyricsPanel") root.lyricsPanel = !root.lyricsPanel;
            else if (feature === "depthShadow") root.depthShadow = !root.depthShadow;
            else if (feature === "crossFade") root.crossFade = !root.crossFade;
            else if (feature === "numberTween") root.numberTween = !root.numberTween;
        }

        function describe() {
            console.log(JSON.stringify(root.describe()));
        }
    }
}
