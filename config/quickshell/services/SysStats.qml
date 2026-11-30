pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: sysStatsRoot

    property real cpuUsage: 0.0
    property string cpuDisplay: "0%"
    property bool cpuWarn: false

    property real ramUsage: 0.0
    property string ramDisplay: "0%"

    property real cpuTemp: 0.0
    property string cpuTempDisplay: "0°C"
    property bool cpuTempWarn: false

    property real gpuTemp: 0.0
    property string gpuTempDisplay: "0°C"

    property int activeClients: 0
    readonly property bool active: activeClients > 0

    function registerClient() {
        activeClients++
        if (activeClients === 1 && !proc.running) {
            proc.running = true
        }
    }

    function unregisterClient() {
        if (activeClients > 0) activeClients--
    }

    readonly property string sysTelemetryPath: Qt.resolvedUrl("../modules/popups/system_telemetry.py").toString().replace(/^file:\/\//, "")

    Process {
        id: proc
        command: [sysStatsRoot.sysTelemetryPath]
        stdout: StdioCollector { id: collector }
        onExited: {
            try {
                let d = JSON.parse(collector.text.trim())
                sysStatsRoot.cpuUsage = d.cpu_usage || 0.0
                sysStatsRoot.cpuDisplay = d.cpu_display || "0%"
                sysStatsRoot.cpuWarn = !!d.cpu_warn

                sysStatsRoot.ramUsage = d.ram_usage || 0.0
                sysStatsRoot.ramDisplay = d.ram_display || "0%"

                sysStatsRoot.cpuTemp = d.cpu_temp || 0.0
                sysStatsRoot.cpuTempDisplay = d.cpu_temp_display || "0°C"
                sysStatsRoot.cpuTempWarn = !!d.cpu_temp_warn

                sysStatsRoot.gpuTemp = d.gpu_temp || 0.0
                sysStatsRoot.gpuTempDisplay = d.gpu_temp_display || "0°C"
            } catch (e) {}
        }
    }

    Timer {
        id: pollTimer
        interval: 2000
        running: sysStatsRoot.active
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!proc.running) proc.running = true
        }
    }
}

