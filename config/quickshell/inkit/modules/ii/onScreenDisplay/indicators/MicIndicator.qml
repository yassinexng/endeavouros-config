import qs.services
import QtQuick
import qs.modules.ii.onScreenDisplay

OsdStatusIndicator {
    icon: (Audio.source?.audio.muted ?? false) ? "mic_off" : "mic"
    name: Translation.tr("Microphone")
    valueText: (Audio.source?.audio.muted ?? false) ? Translation.tr("Muted") : Translation.tr("On")
}
