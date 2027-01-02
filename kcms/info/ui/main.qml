/*
    SPDX-FileCopyrightText: 2019 Jonah Brüchert <jbb@kaidan.im>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

import QtQuick.Layouts
import QtQuick
import QtQuick.Controls as Controls

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard 1 as FormCard
import org.kde.plasma.private.mobileshell.shellsettingsplugin as ShellSettings

KCM.SimpleKCM {
    id: root
    title: i18n("System Information")

    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: Kirigami.Units.gridUnit

    actions: [
        Kirigami.Action {
            icon.name: "edit-copy"
            text: i18nc("@action:button", "Copy")
            onTriggered: kcm.copyInfoToClipboard()
        }
    ]

    ColumnLayout {
        spacing: 0

        Kirigami.Icon {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Kirigami.Units.gridUnit
            Layout.bottomMargin: Kirigami.Units.gridUnit
            implicitWidth: Kirigami.Units.iconSizes.huge
            implicitHeight: width
            source: kcm.distroInfo.logo ? kcm.distroInfo.logo : "kde"
        }

        FormCard.FormCard {
            autoSeparators: true
            Layout.fillWidth: true

            FormCard.FormTextDelegate {
                text: i18n("Operating System")
                description: kcm.distroInfo.name
            }

            FormCard.FormButtonDelegate {
                visible: kcm.distroInfo.homeUrl
                text: i18n("Webpage")
                description: kcm.distroInfo.homeUrl
                onClicked: {
                    Qt.openUrlExternally(kcm.distroInfo.homeUrl)
                }
            }
        }

        FormCard.FormHeader {
            visible: kcm.vendorInfoTitle !== ""
            title: kcm.vendorInfoTitle
        }

        FormCard.FormCard {
            autoSeparators: true
            visible: kcm.vendorInfoTitle !== ""

            Repeater {
                model: kcm.vendorInfo
                FormCard.FormTextDelegate {
                    required property var modelData

                    text: modelData.Key
                    description: modelData.Value
                }
            }
        }

        FormCard.FormHeader {
            title: i18nc("@title:group", "Software")
        }

        FormCard.FormCard {
            autoSeparators: true

            FormCard.FormTextDelegate {
                id: plasmaVersionDelegate
                property int requiredTaps: 7
                property int unlockTaps: 0

                text: i18n("KDE Plasma Version")
                description: kcm.softwareInfo.plasmaVersion

                function showSinglePassiveNotification(text, timeout) {
                    const window = root.Window.window;

                    if (!window || !window.showPassiveNotification) {
                        return;
                    }
                    if (window.hidePassiveNotification) {
                        window.hidePassiveNotification();
                    }
                    window.showPassiveNotification(text, timeout || "short");
                }

                TapHandler {
                    onTapped: {
                        if (ShellSettings.Settings.developerToolsEnabled) {
                            return;
                        }

                        plasmaVersionDelegate.unlockTaps += 1;
                        const remaining = plasmaVersionDelegate.requiredTaps - plasmaVersionDelegate.unlockTaps;

                        if (remaining <= 0) {
                            ShellSettings.Settings.developerToolsEnabled = true;
                            plasmaVersionDelegate.unlockTaps = 0;
                            plasmaVersionDelegate.showSinglePassiveNotification(i18n("Developer tools enabled!"), "short");

                        } else if (plasmaVersionDelegate.unlockTaps >= 3) {
                            plasmaVersionDelegate.showSinglePassiveNotification(i18np("%1 more tap to enable developer tools", "%1 more taps to enable developer tools", remaining), "short");
                        }
                    }
                }
            }

            FormCard.FormTextDelegate {
                text: i18n("KDE Frameworks Version")
                description: kcm.softwareInfo.frameworksVersion
            }

            FormCard.FormTextDelegate {
                text: i18n("Qt Version")
                description: kcm.softwareInfo.qtVersion
            }

            FormCard.FormTextDelegate {
                text: i18n("Kernel Version")
                description: kcm.softwareInfo.kernelRelease
            }

            FormCard.FormTextDelegate {
                text: i18n("OS Type")
                description: i18nc("@label %1 is the CPU bit width (e.g. 32 or 64)", "%1-bit", kcm.softwareInfo.osType)
            }
        }

        FormCard.FormHeader {
            title: i18nc("@title:group", "Hardware")
        }

        FormCard.FormCard {
            autoSeparators: true

            FormCard.FormTextDelegate {
                text: i18np("Processor", "Processors", kcm.hardwareInfo.processorCount);
                description: kcm.hardwareInfo.processors
            }

            FormCard.FormTextDelegate {
                text: i18n("Memory")
                description: {
                    if (kcm.hardwareInfo.memory !== "0 B") {
                        return i18nc("@label %1 is the formatted amount of system memory (e.g. 7,7 GiB)",
                            "%1 of RAM", kcm.hardwareInfo.memory)
                    } else {
                        return i18nc("Unknown amount of RAM", "Unknown")
                    }
                }
            }
        }
    }
}
