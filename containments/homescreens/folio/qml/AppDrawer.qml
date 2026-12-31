// SPDX-FileCopyrightText: 2023 Devin Lin <devin@kde.org>
// SPDX-License-Identifier: LGPL-2.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import Qt5Compat.GraphicalEffects

import org.kde.plasma.components 3.0 as PC3
import org.kde.kirigami as Kirigami

import org.kde.plasma.private.mobileshell as MobileShell
import plasma.applet.org.kde.plasma.mobile.homescreen.folio as Folio

import 'private'

Item {
    id: root
    required property Folio.HomeScreen folio

    property var homeScreen

    property real leftPadding: 0
    property real topPadding: 0
    property real bottomPadding: 0
    property real rightPadding: 0

    required property int headerHeight
    required property var headerItem

    // Height from top of screen that the drawer starts
    readonly property real drawerTopMargin: height - topPadding - bottomPadding
    readonly property real pageWidth: folio.HomeScreenState.appDrawerPageWidth > 0 ? folio.HomeScreenState.appDrawerPageWidth : swipeContainer.width

    property var flickable: {
        if (categoryAppGridItem.opened) {
            return categoryAppGridItem;
        }
        return folio.HomeScreenState.currentAppDrawerPage === 0 ? allAppsGrid : categoryGridView;
    }

    // Keyboard navigation
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back) {
            // close the app drawer or close the expanded category when the escape or the back action is pressed
            if (categoryAppGridItem.opened) {
                categoryAppGridItem.closeCategory();
            } else {
                folio.HomeScreenState.closeAppDrawer();
            }
            event.accepted = true;
        }
    }

    Connections {
        target: root.headerItem
        function onFocusGridRequested() {
            if (folio.HomeScreenState.currentAppDrawerPage === 0) {
                allAppsGrid.forceActiveFocus();
            } else {
                categoryGridView.forceActiveFocus();
            }
        }
    }

    function reset() {
        root.flickable.contentY = 0 - root.flickable.topMargin;
        root.flickable.returnToBounds();
    }

    Connections {
        target: root.homeScreen ? root.homeScreen.swipeArea : null
        enabled: root.opacity > 0 && root.folio.HomeScreenState.viewState === Folio.HomeScreenState.AppDrawerView

        function onWheelScrolled(deltaX, deltaY) {
            if (!root.flickable || !root.flickable.atYBeginning || deltaY >= 0) {
                return;
            }

            const minY = 0 - root.flickable.topMargin;
            const maxY = Math.max(minY, root.flickable.contentHeight - root.flickable.height + root.flickable.bottomMargin);
            root.flickable.contentY = Math.max(minY, Math.min(maxY, root.flickable.contentY - deltaY));
            root.flickable.returnToBounds();
        }
    }

    // App drawer container
    Item {
        id: appDrawerContainer
        anchors.fill: parent

        anchors.leftMargin: root.leftPadding
        anchors.topMargin: root.topPadding
        anchors.rightMargin: root.rightPadding

        // we smooth out the `animationProgress` value to use for scaling and fading out the app drawer container when the category gird is visable
        readonly property real scaleEase: Math.pow(categoryAppGridItem.animationProgress, 1)
        readonly property real opacityEase: Math.pow(1.0 - categoryAppGridItem.animationProgress, 2)

        opacity: Math.min(Math.max(0.0, opacityEase), 1)
        visible: opacity > 0.01
        scale: Math.min(Math.max(1.0 - (scaleEase * 0.25), 0), 1)

        // Drawer header
        MobileShell.BaseItem {
            id: drawerHeader
            z: 1
            height: root.headerHeight

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right

            contentItem: root.headerItem
        }

        Item {
            id: swipeContainer
            anchors.topMargin: root.headerItem.searchField.height + Kirigami.Units.largeSpacing * 1.5
            anchors.bottomMargin: Math.max(root.bottomPadding - Kirigami.Units.gridUnit, 0)
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom

            clip: true

            onWidthChanged: folio.HomeScreenState.appDrawerPageWidth = width
            Component.onCompleted: folio.HomeScreenState.appDrawerPageWidth = width

            Binding {
                target: folio.HomeScreenState
                property: "appDrawerPageCount"
                value: 2
            }

            Item {
                id: contentContainer
                anchors.fill: parent

                PageTransitionContainer {
                    id: allAppsTransition
                    anchors.fill: parent
                    folio: root.folio
                    pageIndex: 0
                    currentPage: folio.HomeScreenState.currentAppDrawerPage
                    pageX: folio.HomeScreenState.appDrawerPageX
                    pageWidth: root.pageWidth
                    viewportWidth: swipeContainer.width

                    // All apps grid
                    AppDrawerAppGrid {
                        id: allAppsGrid
                        anchors.fill: parent
                        folio: root.folio
                        homeScreen: root.homeScreen
                        isCurrentlyActivePage: folio.HomeScreenState.currentAppDrawerPage === 0

                        containerTopMargin: Math.round(Kirigami.Units.gridUnit * 2.5)
                        containerBottomMargin: swipeContainer.anchors.bottomMargin + Kirigami.Units.gridUnit

                        model: Folio.ApplicationListSearchModel {
                            sourceModel: root.folio.ApplicationListModel
                            searchString: root.headerItem.searchText
                        }

                        onPageRightRequested: {
                            folio.HomeScreenState.goToAppDrawerPage(1, false);
                            categoryGridView.forceActiveFocus();
                        }
                    }
                }

                PageTransitionContainer {
                    id: categoryGridTransition
                    anchors.fill: parent
                    folio: root.folio
                    pageIndex: 1
                    currentPage: folio.HomeScreenState.currentAppDrawerPage
                    pageX: folio.HomeScreenState.appDrawerPageX
                    pageWidth: root.pageWidth
                    viewportWidth: swipeContainer.width

                    // Categories grid
                    AppDrawerCategoryGrid {
                        id: categoryGridView
                        anchors.fill: parent
                        folio: root.folio
                        homeScreen: root.homeScreen
                        categoryAppGrid: categoryAppGridItem
                        isCurrentlyActivePage: folio.HomeScreenState.currentAppDrawerPage === 1

                        containerTopMargin: Math.round(Kirigami.Units.gridUnit * 2.5)
                        containerBottomMargin: swipeContainer.anchors.bottomMargin + Kirigami.Units.gridUnit

                        model: root.folio.ApplicationListModel.categories.slice(1)

                        onExpandCategory: (categoryGrid, expandCategoryLayout, categoryTitle) => {
                            categoryAppGridItem.expandCategory(categoryGrid, expandCategoryLayout, categoryTitle);
                        }

                        onPageLeftRequested: {
                            folio.HomeScreenState.goToAppDrawerPage(0, false);
                            allAppsGrid.forceActiveFocus();
                        }
                    }
                }
            }

            layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
            layer.effect: OpacityMask {
                invert: true

                maskSource: Rectangle {
                    id: gridViewMask
                    width: swipeContainer.width
                    height: swipeContainer.height

                    property real gradientPct: (Kirigami.Units.gridUnit * 3) / height
                    property real bottomGradientPct: (swipeContainer.anchors.bottomMargin + Kirigami.Units.gridUnit) / height

                    gradient: Gradient {
                        orientation: Gradient.Vertical

                        GradientStop { position: 0; color: 'white' }
                        GradientStop { position: 0 + gridViewMask.gradientPct; color: 'transparent' }
                        GradientStop { position: 1.0 - gridViewMask.bottomGradientPct; color: 'transparent' }
                        GradientStop { position: 1.0; color: 'white' }
                    }

                    // mask to mask out the category tabbar from the app grids
                    Rectangle {
                        width: root.headerItem.tabbar.width
                        height: root.headerItem.tabbar.height
                        radius: height * 2
                        opacity: 0.95

                        readonly property point position: {
                            swipeContainer.width
                            swipeContainer.height
                            folio.HomeScreenState.appDrawerPageX
                            swipeContainer.mapFromItem(root.headerItem.tabbar, 0, 0)
                        }

                        x: position.x
                        y: position.y
                        color: "white"
                    }
                }
            }
        }
    }

    // Expanded app category overlay
    Item {
        anchors.fill: appDrawerContainer
        visible: categoryAppGridItem.opened || categoryAppGridItem.animationProgress > 0 || categoryAppGridItem.keepVisibleForDrag

        PageTransitionContainer {
            id: expandedCategoryTransition
            anchors.fill: parent
            anchors.topMargin: swipeContainer.anchors.topMargin
            anchors.bottomMargin: swipeContainer.anchors.bottomMargin

            folio: root.folio
            pageIndex: 1
            currentPage: folio.HomeScreenState.currentAppDrawerPage
            pageX: -(folio.HomeScreenState.currentAppDrawerPage * root.pageWidth) + (folio.HomeScreenState.appDrawerPageX + folio.HomeScreenState.currentAppDrawerPage * root.pageWidth)
            pageWidth: root.pageWidth
            viewportWidth: swipeContainer.width

            ExpandedCategoryAppGrid {
                id: categoryAppGridItem
                anchors.fill: parent
                folio: root.folio
                homeScreen: root.homeScreen
                clip: true

                layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        id: categoryAppGridMask
                        width: expandedCategoryTransition.width
                        height: expandedCategoryTransition.height

                        property real topOffset: (Kirigami.Units.gridUnit * 2) / height
                        property real gradientPct: (Kirigami.Units.gridUnit * 5) / height
                        property real bottomGradientPct: (swipeContainer.anchors.bottomMargin + Kirigami.Units.gridUnit) / height

                        gradient: Gradient {
                            orientation: Gradient.Vertical

                            GradientStop { position: 0 + categoryAppGridMask.topOffset; color: 'transparent' }
                            GradientStop { position: 0 + categoryAppGridMask.gradientPct; color: 'white' }
                            GradientStop { position: 1.0 - categoryAppGridMask.bottomGradientPct; color: 'white' }
                            GradientStop { position: 1.0; color: 'transparent' }
                        }
                    }
                }
            }
        }

        ExpandedCategoryAppGridTitle {
            categoryAppGrid: categoryAppGridItem
        }

        TapHandler {
            enabled: categoryAppGridItem.interactive
            onTapped: categoryAppGridItem.closeCategory()
        }
    }
}
