import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.DCommon.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root
    layerNamespacePlugin: "chichu-fan"
    readonly property var monitor: PluginService.pluginDaemonInstances["chichuFan"] ?? null
    readonly property var reading: monitor?.dataNow ?? ({})
    readonly property bool full: reading.mode === "maximum"
    readonly property bool ready: !!reading.mode && !reading.error
    readonly property string speed: {
        const values = (reading.rpm ?? []).filter(v => v != null)
        return values.length ? String(Math.max(...values)) : "—"
    }
    readonly property string modeLabel: reading.error ? "暂不可用" : (reading.label ?? "读取中")
    function openApp() { Quickshell.execDetached(["/usr/bin/asense"]) }
    pillRightClickAction: () => openApp()
    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS
            DIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "mode_fan"
                color: root.full ? Theme.primary : Theme.surfaceVariantText
                size: root.iconSize
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: root.textSize
                color: root.full ? Theme.primary : Theme.surfaceText
                text: root.speed
            }
        }
    }
    verticalBarPill: Component {
        DIcon { name: "mode_fan"; size: root.iconSize; color: root.full ? Theme.primary : Theme.surfaceText }
    }
    ccWidgetIcon: "mode_fan"
    ccWidgetPrimaryText: "风扇"
    ccWidgetSecondaryText: ready ? modeLabel + " · " + speed + " RPM" : modeLabel
    ccWidgetIsActive: full
    ccWidgetIsToggle: false
    ccDetailHeight: 212
    ccDetailContent: panel
    popoutWidth: 368
    popoutHeight: 238
    popoutContent: panel

    Component {
        id: panel
        Column {
            spacing: 10
            property var closePopout: null
            Component.onCompleted: root.monitor?.run("status")
            Row {
                width: parent.width
                StyledText {
                    width: parent.width - statusText.implicitWidth
                    text: "风扇控制"
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.DemiBold
                    color: Theme.surfaceText
                }
                StyledText {
                    id: statusText
                    text: root.monitor?.busy ? "正在读取…" : root.modeLabel
                    color: Theme.primary
                    font.pixelSize: Theme.fontSizeMedium
                }
            }
            Row {
                width: parent.width
                spacing: 10
                Repeater {
                    model: ["CPU", "GPU"]
                    Rectangle {
                        required property int index
                        required property string modelData
                        width: (parent.width - 10) / 2
                        height: 72
                        radius: Theme.cornerRadius
                        color: Theme.cardSurface
                        Column {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 5
                            StyledText {
                                text: modelData + "   " + (root.reading.temp?.[index] ?? "—") + " °C"
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.surfaceVariantText
                            }
                            StyledText {
                                text: (root.reading.rpm?.[index] ?? "—") + " RPM"
                                font.pixelSize: Theme.fontSizeLarge
                                font.weight: Font.DemiBold
                                color: Theme.surfaceText
                            }
                        }
                    }
                }
            }
            Row {
                width: parent.width
                spacing: 8
                Repeater {
                    model: ["auto", "maximum"]
                    DButton {
                        required property string modelData
                        width: (parent.width - 8) / 2
                        buttonHeight: 36
                        text: modelData === "auto" ? "自动" : "全速"
                        variant: root.reading.mode === modelData ? "filled" : "tonal"
                        enabled: !!root.monitor && !root.monitor.busy && (modelData === "auto" || !!root.reading.maximum)
                        onClicked: root.monitor.run(modelData === "auto" ? "auto" : "max")
                    }
                }
            }
            Row {
                width: parent.width
                StyledText {
                    width: Math.max(0, parent.width - launch.width)
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.monitor?.failure || root.reading.error || (root.full ? "全速持续至切回自动" : "顶栏显示较高转速")
                    color: root.monitor?.failure || root.reading.error ? Theme.error : Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall
                    elide: Text.ElideRight
                }
                DButton {
                    id: launch
                    text: "ASense"
                    iconName: "open_in_new"
                    variant: "text"
                    onClicked: root.openApp()
                }
            }
        }
    }
}
