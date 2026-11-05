import QtQuick
import Quickshell
import "../.."
import "../../components"

Item {
    id: perfTabRoot
    anchors.fill: parent

    Component.onCompleted: {
        if (visible) SysStats.registerClient()
    }
    Component.onDestruction: {
        if (visible) SysStats.unregisterClient()
    }
    onVisibleChanged: {
        if (visible) SysStats.registerClient()
        else SysStats.unregisterClient()
    }

    Grid {
        width: parent.width
        anchors.centerIn: parent
        columns: 2
        spacing: 8

        Ring {
            width: (parent.width - 8) / 2
            height: 124
            code: "SYS // CPU_LOAD"
            label: "CPU USO"
            value: SysStats.cpuUsage
            displayValue: SysStats.cpuDisplay
            activeColor: SysStats.cpuWarn ? Theme.amber : Theme.accent
            warnColor: Theme.amber
            warning: SysStats.cpuWarn
        }

        Ring {
            width: (parent.width - 8) / 2
            height: 124
            code: "MEM // RAM_ALLOC"
            label: "RAM USO"
            value: SysStats.ramUsage
            displayValue: SysStats.ramDisplay
            activeColor: SysStats.ramUsage >= 0.85 ? Theme.amber : Theme.accent
            warnColor: Theme.amber
            warning: SysStats.ramUsage >= 0.85
        }

        Ring {
            width: (parent.width - 8) / 2
            height: 124
            code: "THM // CPU_THERM"
            label: "CPU TEMP"
            value: SysStats.cpuTemp
            displayValue: SysStats.cpuTempDisplay
            activeColor: SysStats.cpuTempWarn ? Theme.amber : Theme.accent
            warnColor: Theme.amber
            warning: SysStats.cpuTempWarn
        }

        Ring {
            width: (parent.width - 8) / 2
            height: 124
            code: "THM // GPU_THERM"
            label: "GPU TEMP"
            value: SysStats.gpuTemp
            displayValue: SysStats.gpuTempDisplay
            activeColor: SysStats.gpuTemp >= 0.80 ? Theme.amber : Theme.accent
            warnColor: Theme.amber
            warning: SysStats.gpuTemp >= 0.80
        }
    }
}
