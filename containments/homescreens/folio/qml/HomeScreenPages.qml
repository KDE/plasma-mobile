// SPDX-FileCopyrightText: 2023 Devin Lin <devin@kde.org>
// SPDX-License-Identifier: LGPL-2.0-or-later

import QtQuick
import QtQuick.Window
import QtQuick.Layouts

import org.kde.plasma.components 3.0 as PC3
import org.kde.plasma.private.mobileshell as MobileShell
import org.kde.kirigami as Kirigami
import plasma.applet.org.kde.plasma.mobile.homescreen.folio as Folio

MouseArea {
    id: root
    property Folio.HomeScreen folio
    property MobileShell.MaskManager maskManager

    property var homeScreen

    readonly property real verticalMargin: Math.round((folio.HomeScreenState.pageHeight - folio.HomeScreenState.pageContentHeight) / 2)
    readonly property real horizontalMargin: Math.round((folio.HomeScreenState.pageWidth - folio.HomeScreenState.pageContentWidth) / 2)

    onPressAndHold: {
        folio.HomeScreenState.openSettingsView()
        haptics.buttonVibrate();
    }

    onDoubleClicked: {
        if (folio.FolioSettings.doubleTapToLock) {
            deviceLock.triggerLock();
        }
    }

    onActiveFocusChanged: {
        if (activeFocus) {
            // When this component is focused, move focus to current page (keyboard navigation)
            focusCurrentPageForKeyboardNav();
        }
    }

    function focusCurrentPageForKeyboardNav() {
        const container = pageRepeater.itemAt(folio.HomeScreenState.currentPage);
        if (!container) {
            return;
        }
        const currentPage = (container.content && container.content.length > 0)
            ? container.content[0]
            : container;
        currentPage.forceActiveFocus();
    }

    MobileShell.HapticsEffect {
        id: haptics
    }

    MobileShell.DeviceLock {
        id: deviceLock
    }

    Repeater {
        id: pageRepeater
        model: folio.PageListModel

        delegate: PageTransitionContainer {
            id: transitionContainer

            required property int index
            required property var pageModel

            folio: root.folio
            pageIndex: index
            currentPage: folio.HomeScreenState.currentPage
            pageX: folio.HomeScreenState.pageViewX
            pageWidth: folio.HomeScreenState.pageWidth
            viewportWidth: root.width
            enableLayer: !folio.HomeScreenState.isDraggingDelegate

            anchors.fill: root
            anchors.leftMargin: root.horizontalMargin
            anchors.rightMargin: root.horizontalMargin
            anchors.topMargin: root.verticalMargin
            anchors.bottomMargin: root.verticalMargin

            HomeScreenPage {
                id: homeScreenPage
                folio: root.folio
                maskManager: root.maskManager
                pageNum: transitionContainer.index
                pageModel: transitionContainer.pageModel
                homeScreen: root.homeScreen

                verticalMargin: root.verticalMargin
                horizontalMargin: root.horizontalMargin

                anchors.fill: parent
            }
        }
    }
}
