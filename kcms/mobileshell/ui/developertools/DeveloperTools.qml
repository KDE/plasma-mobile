/*
    SPDX-FileCopyrightText: 2026 Micah Stanley <stanleymicah@proton.me>

    SPDX-License-Identifier: LGPL-2.0-or-later
 */

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kirigamiaddons.formcard as FormCard
import org.kde.plasma.private.mobileshell.shellsettingsplugin as ShellSettings

KCM.SimpleKCM {
    id: root
    title: i18n("Developer Tools")

    topPadding: 0
    bottomPadding: 0
    leftPadding: 0
    rightPadding: 0

    ColumnLayout {
        width: root.width
        spacing: Kirigami.Units.largeSpacing

        FormCard.FormHeader {
            title: i18n("General")
        }

        FormCard.FormCard {
            FormCard.FormSwitchDelegate {
                id: developerToolsSwitch
                text: i18n("Developer Tools Enabled")
                checked: ShellSettings.Settings.developerToolsEnabled
                onCheckedChanged: {
                    if (checked != ShellSettings.Settings.developerToolsEnabled) {
                        ShellSettings.Settings.developerToolsEnabled = checked;
                    }
                }
            }
        }
    }
}

