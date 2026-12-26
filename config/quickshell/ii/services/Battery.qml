pragma Singleton

import qs.services
import qs.modules.common
import Quickshell
import Quickshell.Services.UPower
import QtQuick
import Quickshell.Io

Singleton {
    id: root

    // Find actual laptop battery from devices list or displayDevice
    readonly property var batteryDevice: {
        const devList = UPower.devices.values;
        for (let i = 0; i < devList.length; ++i) {
            if (devList[i].isLaptopBattery) return devList[i];
        }
        if (UPower.displayDevice && UPower.displayDevice.isLaptopBattery) return UPower.displayDevice;
        return null;
    }

    // Hardware sysfs fallback ensures battery is always detected on laptops
    property real sysfsPercentage: -1
    property string sysfsStatus: "Discharging"

    Timer {
        id: sysfsBatteryTimer
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            sysfsBatteryProc.running = true;
        }
    }

    Process {
        id: sysfsBatteryProc
        command: ["sh", "-c", "echo $(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1) $(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -1)"]
        stdout: SplitParser {
            onRead: data => {
                const parts = data.trim().split(/\s+/);
                if (parts.length >= 1 && parts[0].length > 0) {
                    const cap = parseInt(parts[0]);
                    if (!isNaN(cap)) root.sysfsPercentage = cap;
                }
                if (parts.length >= 2 && parts[1].length > 0) {
                    root.sysfsStatus = parts[1].trim();
                }
            }
        }
    }

    property bool available: batteryDevice !== null || sysfsPercentage >= 0
    property var chargeState: batteryDevice ? batteryDevice.state : (sysfsStatus === "Charging" ? UPowerDeviceState.Charging : UPowerDeviceState.Discharging)
    property bool isCharging: (chargeState == UPowerDeviceState.Charging) || (sysfsStatus === "Charging")
    property bool isPluggedNotCharging: (chargeState == UPowerDeviceState.PendingCharge) || (sysfsStatus === "Not charging")
    property bool isPluggedIn: isCharging || isPluggedNotCharging || (sysfsStatus === "Full")
    property real percentage: {
        if (batteryDevice && batteryDevice.percentage > 0) return batteryDevice.percentage;
        if (sysfsPercentage >= 0) return sysfsPercentage / 100.0;
        return UPower.displayDevice?.percentage ?? 1.0;
    }
    readonly property bool allowAutomaticSuspend: Config.options.battery.automaticSuspend
    readonly property bool soundEnabled: Config.options.sounds.battery

    readonly property string chargingStateString: {
        if (!available) return "unknown";
        if (isCharging) return "charging";
        if (chargeState == UPowerDeviceState.FullyCharged || sysfsStatus === "Full") return "full";
        if (isPluggedNotCharging) return "plugged-not-charging";
        return isPluggedIn ? "plugged-not-charging" : "discharging";
    }

    readonly property string stateDescription: {
        if (!available) return Translation.tr("Unknown");
        if (chargeState == UPowerDeviceState.Charging) return Translation.tr("Charging");
        if (chargeState == UPowerDeviceState.FullyCharged) return Translation.tr("Fully charged");
        if (chargeState == UPowerDeviceState.PendingCharge) return Translation.tr("Plugged in, not charging");
        if (chargeState == UPowerDeviceState.Discharging) return Translation.tr("Discharging");
        if (chargeState == UPowerDeviceState.PendingDischarge) return Translation.tr("Pending discharge");
        return isPluggedIn ? Translation.tr("Plugged in, not charging") : Translation.tr("Unknown");
    }

    property bool isLow: available && (percentage <= Config.options.battery.low / 100)
    property bool isCritical: available && (percentage <= Config.options.battery.critical / 100)
    property bool isSuspending: available && (percentage <= Config.options.battery.suspend / 100)
    property bool isFull: available && (percentage >= Config.options.battery.full / 100)

    property bool isLowAndNotCharging: isLow && !isCharging
    property bool isCriticalAndNotCharging: isCritical && !isCharging
    property bool isSuspendingAndNotCharging: allowAutomaticSuspend && isSuspending && !isCharging
    property bool isFullAndCharging: isFull && isCharging

    property real energyRate: UPower.displayDevice.changeRate
    property real timeToEmpty: UPower.displayDevice.timeToEmpty
    property real timeToFull: UPower.displayDevice.timeToFull

    property real health: (function() {
        const devList = UPower.devices.values;
        for (let i = 0; i < devList.length; ++i) {
            const dev = devList[i];
            if (dev.isLaptopBattery && dev.healthSupported) {
                const health = dev.healthPercentage;
                if (health === 0) {
                    return 0.01;
                } else if (health < 1) {
                    return health * 100;
                } else {
                    return health;
                }
            }
        }
        return 0;
    })()


    onIsLowAndNotChargingChanged: {
        if (!root.available || !isLowAndNotCharging) return;
        Quickshell.execDetached([
            "notify-send",
            Translation.tr("Low battery"),
            Translation.tr("Consider plugging in your device"),
            "-u", "critical",
            "-a", "Shell",
            "--hint=int:transient:1",
        ])

        if (root.soundEnabled) Audio.playSystemSound("dialog-warning");
    }

    onIsCriticalAndNotChargingChanged: {
        if (!root.available || !isCriticalAndNotCharging) return;
        Quickshell.execDetached([
            "notify-send",
            Translation.tr("Critically low battery"),
            Translation.tr("Please charge!\nAutomatic suspend triggers at %1%").arg(Config.options.battery.suspend),
            "-u", "critical",
            "-a", "Shell",
            "--hint=int:transient:1",
        ]);

        if (root.soundEnabled) Audio.playSystemSound("suspend-error");
    }

    onIsSuspendingAndNotChargingChanged: {
        if (root.available && isSuspendingAndNotCharging) {
            Quickshell.execDetached(["bash", "-c", `systemctl suspend || loginctl suspend`]);
        }
    }

    onIsFullAndChargingChanged: {
        if (!root.available || !isFullAndCharging) return;
        Quickshell.execDetached([
            "notify-send",
            Translation.tr("Battery full"),
            Translation.tr("Please unplug the charger"),
            "-a", "Shell",
            "--hint=int:transient:1",
        ]);

        if (root.soundEnabled) Audio.playSystemSound("complete");
    }

    Process {
        id: perfBoostProc
        command: ["bash", "-c", "powerprofilesctl set performance && sleep 5 && powerprofilesctl set balanced"]
    }

    onIsPluggedInChanged: {
        if (!root.available || !root.soundEnabled) return;
        if (isPluggedIn) {
            Audio.playSystemSound("power-plug");
            if (isPluggedNotCharging) {
                perfBoostProc.running = true;
            }
        } else {
            Audio.playSystemSound("power-unplug");
        }
    }

    onIsPluggedNotChargingChanged: {
        if (root.available && isPluggedNotCharging) {
            perfBoostProc.running = true;
        }
    }
}
