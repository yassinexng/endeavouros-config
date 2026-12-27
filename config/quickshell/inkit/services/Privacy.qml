pragma Singleton
pragma ComponentBehavior: Bound
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

/**
 * Screensharing and mic activity.
 */
Singleton {
    id: root

    readonly property bool screenSharing: Pipewire.linkGroups.values.filter(pwlg => pwlg.source.type === PwNodeType.VideoSource).length > 0
    readonly property bool micActive: Pipewire.linkGroups.values.filter(pwlg => pwlg.source.type === PwNodeType.AudioSource && pwlg.target.type === PwNodeType.AudioInStream).length > 0
    readonly property bool cameraActive: Pipewire.linkGroups.values.filter(pwlg => {
        if (pwlg.source.type !== PwNodeType.VideoSource) return false;
        const name = `${pwlg.source.properties?.["node.name"] ?? ""} ${pwlg.source.properties?.["media.name"] ?? ""}`.toLowerCase();
        return name.includes("camera") || name.includes("webcam") || name.includes("uvc");
    }).length > 0
}
