// System hardware resource monitor service
pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
	property real memoryTotal: 1
	property real memoryFree: 0
	property real memoryUsed: memoryTotal - memoryFree
    property real memoryUsedPercentage: memoryUsed / memoryTotal
    property real swapTotal: 1
	property real swapFree: 0
	property real swapUsed: swapTotal - swapFree
    property real swapUsedPercentage: swapTotal > 0 ? (swapUsed / swapTotal) : 0
    property real cpuUsage: 0
    property var previousCpuStats
    property real gpuUsage: 0
    property string gpuStatus: "Suspended (0W)"
    property string gpuName: "RTX 3060 Laptop GPU"
    property real gpuFreqMhz: 0
    property real gpuMaxFreqMhz: 1150
    property real gpuPowerW: 0
    property real gpuMemUsedMb: 0
    property real memoryCached: 0

    property string maxAvailableMemoryString: kbToGbString(ResourceUsage.memoryTotal)
    property string maxAvailableSwapString: kbToGbString(ResourceUsage.swapTotal)
    property string maxAvailableCpuString: "--"

    readonly property int historyLength: Config?.options.resources.historyLength ?? 60
    property list<real> cpuUsageHistory: []
    property list<real> memoryUsageHistory: []
    property list<real> swapUsageHistory: []
    property list<real> gpuUsageHistory: []

    function kbToGbString(kb) {
        return (kb / (1024 * 1024)).toFixed(1) + " GB";
    }

    function updateMemoryUsageHistory() {
        memoryUsageHistory = [...memoryUsageHistory, memoryUsedPercentage]
        if (memoryUsageHistory.length > historyLength) {
            memoryUsageHistory.shift()
        }
    }
    function updateSwapUsageHistory() {
        swapUsageHistory = [...swapUsageHistory, swapUsedPercentage]
        if (swapUsageHistory.length > historyLength) {
            swapUsageHistory.shift()
        }
    }
    function updateCpuUsageHistory() {
        cpuUsageHistory = [...cpuUsageHistory, cpuUsage]
        if (cpuUsageHistory.length > historyLength) {
            cpuUsageHistory.shift()
        }
    }
    function updateGpuUsageHistory() {
        gpuUsageHistory = [...gpuUsageHistory, gpuUsage]
        if (gpuUsageHistory.length > historyLength) {
            gpuUsageHistory.shift()
        }
    }
    function updateHistories() {
        updateMemoryUsageHistory()
        updateSwapUsageHistory()
        updateCpuUsageHistory()
        updateGpuUsageHistory()
    }

	Timer {
        interval: Math.max(GlobalStates.economize ? 10000 : 500, Config.options?.resources?.updateInterval ?? 3000)
        running: !GlobalStates.suspendSampling || GlobalStates.resourcePopupOpen
        repeat: true
		onTriggered: {
            fileMeminfo.reload()
            fileStat.reload()

            const textMeminfo = fileMeminfo.text()
            memoryTotal = Number(textMeminfo.match(/MemTotal: *(\d+)/)?.[1] ?? 1)
            memoryFree = Number(textMeminfo.match(/MemAvailable: *(\d+)/)?.[1] ?? 0)
            swapTotal = Number(textMeminfo.match(/SwapTotal: *(\d+)/)?.[1] ?? 1)
            swapFree = Number(textMeminfo.match(/SwapFree: *(\d+)/)?.[1] ?? 0)

            const textStat = fileStat.text()
            const cpuLine = textStat.match(/^cpu\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)/)
            if (cpuLine) {
                const stats = cpuLine.slice(1).map(Number)
                const total = stats.reduce((a, b) => a + b, 0)
                const idle = stats[3]

                if (previousCpuStats) {
                    const totalDiff = total - previousCpuStats.total
                    const idleDiff = idle - previousCpuStats.idle
                    cpuUsage = totalDiff > 0 ? (1 - idleDiff / totalDiff) : 0
                }

                previousCpuStats = { total, idle }
            }

            try {
                fileDgpuStatus.reload()

                const dgpuRaw = typeof fileDgpuStatus.text === "function" ? fileDgpuStatus.text() : fileDgpuStatus.text
                const dgpuState = (dgpuRaw ?? "").trim()

                if (dgpuState === "suspended" || dgpuState === "") {
                    gpuStatus = "Suspended (0W)"
                    gpuUsage = 0
                    gpuFreqMhz = 0
                    gpuPowerW = 0
                    gpuMemUsedMb = 0
                } else {
                    gpuStatus = "Active"
                    // Real NVIDIA utilization via nvidia-smi (~40ms when the
                    // dGPU is already awake). Only queried while a consumer
                    // is visible, so a suspended dGPU is never woken up.
                    const consumerVisible = GlobalStates.resourcePopupOpen || GlobalStates.sidebarLeftOpen || GlobalStates.sidebarRightOpen
                    if (consumerVisible && !nvidiaQueryProc.running) {
                        nvidiaQueryProc.running = true
                    }
                }
            } catch (e) {
                gpuStatus = "Ready"
                gpuUsage = 0
            }

            root.updateHistories()
        }
	}

	FileView { id: fileMeminfo; path: "/proc/meminfo" }
    FileView { id: fileStat; path: "/proc/stat" }
    FileView { id: fileDgpuStatus; path: "/sys/bus/pci/devices/0000:01:00.0/power/runtime_status" }

    Process {
        id: nvidiaQueryProc
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,memory.used,power.draw,clocks.gr,clocks.max.graphics", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            id: nvidiaOutputCollector
            onStreamFinished: {
                const parts = nvidiaOutputCollector.text.trim().split(",").map(s => s.trim())
                if (parts.length >= 4) {
                    const util = Number(parts[0])
                    const mem = Number(parts[1])
                    const pwr = Number(parts[2])
                    const clk = Number(parts[3])
                    if (!isNaN(util)) root.gpuUsage = util / 100
                    if (!isNaN(mem)) root.gpuMemUsedMb = mem
                    if (!isNaN(pwr)) root.gpuPowerW = pwr
                    if (!isNaN(clk)) root.gpuFreqMhz = clk
                    if (parts.length >= 5 && !isNaN(Number(parts[4]))) root.gpuMaxFreqMhz = Number(parts[4])
                    root.gpuStatus = "Active (" + (isNaN(pwr) ? "--" : pwr.toFixed(1)) + "W)"
                }
            }
        }
    }

    Process {
        id: findCpuMaxFreqProc
        environment: ({
            LANG: "C",
            LC_ALL: "C"
        })
        command: ["bash", "-c", "lscpu | grep 'CPU max MHz' | awk '{print $4}'"]
        running: true
        stdout: StdioCollector {
            id: outputCollector
            onStreamFinished: {
                root.maxAvailableCpuString = (parseFloat(outputCollector.text) / 1000).toFixed(0) + " GHz"
            }
        }
    }
}
