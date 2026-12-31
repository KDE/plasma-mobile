/*
    SPDX-FileCopyrightText: 2023 Devin Lin <devin@kde.org>
    SPDX-FileCopyrightText: 2026 Micah Stanley <stanleymicah@proton.me>

    SPDX-License-Identifier: LGPL-2.0-or-later
 */

import QtQuick

import plasma.applet.org.kde.plasma.mobile.homescreen.folio as Folio

Item {
    id: root

    required property Folio.HomeScreen folio
    required property int pageIndex
    required property int currentPage
    required property real pageX
    required property real pageWidth
    required property real viewportWidth

    property bool enableLayer: true

    default property alias content: contentWrapper.data

    // animation so that full opacity is only when the page is in view
    readonly property real distanceToCenter: Math.abs(-pageX - pageWidth * pageIndex)
    readonly property real positionX: pageWidth * pageIndex + pageX
    readonly property real progressToCenter: pageWidth > 0 ? 1 - Math.min(1, Math.max(0, distanceToCenter / pageWidth)) : 1

    // Use layer to render all page items together in one texture.
    // With software rendering, this would would render each page off-screen
    layer.enabled: enableLayer
                   && Math.abs(pageIndex - currentPage) <= 1
                   && GraphicsInfo.api !== GraphicsInfo.Software
    layer.smooth: true

    visible: opacity > 0
    opacity: {
        switch (folio.FolioSettings.pageTransitionEffect) {
            case Folio.FolioSettings.StackTransition:
                return (positionX < 0) ? progressToCenter :
                ((progressToCenter < 0.3) ? 0 : ((1 / 0.7) * (progressToCenter - 0.3)))
            default:
                return progressToCenter;
        }
    }

    // x position of page
    transform: {
        switch (folio.FolioSettings.pageTransitionEffect) {
            case Folio.FolioSettings.SlideTransition:
                return [translate];
            case Folio.FolioSettings.CubeTransition:
                return [translate, cubeTransitionRotation];
            case Folio.FolioSettings.FadeTransition:
                return [];
            case Folio.FolioSettings.StackTransition:
                return [stackScale, stackTranslate];
            case Folio.FolioSettings.RotationTransition:
                return [translate, rotationTransitionRotation];
            default:
                return [translate];
        }
    }

    Translate {
        id: translate
        x: root.positionX
    }

    Scale {
        id: stackScale
        origin.x: root.viewportWidth / 2
        origin.y: root.height / 2
        xScale: (root.positionX < 0) ? 1 : 0.5 + root.progressToCenter * 0.5
        yScale: (root.positionX < 0) ? 1 : 0.5 + root.progressToCenter * 0.5
    }

    Translate {
        id: stackTranslate
        x: Math.min(0, root.positionX)
    }

    Rotation {
        id: cubeTransitionRotation
        origin.x: (root.positionX < 0) ?
        (root.viewportWidth / 2) * root.progressToCenter :
        (root.viewportWidth / 2) + (root.viewportWidth / 2) * (1 - root.progressToCenter);
        origin.y: root.height / 2
        axis { x: 0; y: 1; z: 0 }
        angle: {
            return Math.min(1, Math.max(0, root.distanceToCenter / root.viewportWidth)) * 90 * ((root.positionX > 0) ? 1 : -1)
        }
    }

    Rotation {
        id: rotationTransitionRotation
        origin.x: (root.positionX < 0) ?
        (root.viewportWidth / 2) * root.progressToCenter :
        (root.viewportWidth / 2) + (root.viewportWidth / 2) * (1 - root.progressToCenter);
        origin.y: 0
        axis { x: -0.2; y: 0.3; z: 0.5 }
        angle: {
            return Math.min(1, Math.max(0, root.distanceToCenter / root.viewportWidth)) * 90 * ((root.positionX > 0) ? 1 : -1)
        }
    }

    Item {
        id: contentWrapper
        anchors.fill: parent
    }
}
