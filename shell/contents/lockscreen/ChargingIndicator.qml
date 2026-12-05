// SPDX-FileCopyrightText: 2026 Micah Stanley <stanleymicah@proton.me>
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Effects

import org.kde.kirigami as Kirigami
import org.kde.kitemmodels
import org.kde.plasma.components 3.0 as PC3
import org.kde.plasma.workspace.components 2.0 as PW
import org.kde.plasma.private.battery
import org.kde.plasma.private.mobileshell as MobileShell

Item {
    id: root

    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

    // drop shadow for battery icon and percent label
    MultiEffect {
        anchors.fill: batteryRow
        source: batteryRow
        blurMax: 16
        shadowEnabled: true
        shadowVerticalOffset: 1
        shadowOpacity: 0.8
    }

    KSortFilterProxyModel {
        id: filterModel
        sourceModel: MobileShell.BatteryInfo.batteries

        filterRoleName: "Type"
        filterString: "Battery" // only show internal batteries
    }

    Row {
        id: batteryRow

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Math.round(Kirigami.Units.gridUnit * 2.5)

        width: implicitWidth
        spacing: Kirigami.Units.smallSpacing

        Repeater {
            model: filterModel

            delegate: Column {
                spacing: -Math.round(Kirigami.Units.gridUnit * 1.2)
                width: implicitWidth

                readonly property int batteryPercent: model.Percent
                readonly property int batteryChargeState: model.ChargeState
                readonly property bool isCharging: batteryChargeState === BatteryControlModel.Charging

                PW.BatteryIcon {
                    id: batteryIcon
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Kirigami.Units.gridUnit * 9
                    height: Kirigami.Units.gridUnit * 9

                    hasBattery: true
                    percent: batteryPercent
                    pluggedIn: isCharging
                }

                PC3.Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: i18nc("%1 is battery percentage", "%1% Charged", Percent)

                    font.weight: Font.Bold
                    font.pointSize: 12
                }
            }
        }
    }
}
