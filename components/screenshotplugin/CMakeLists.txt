# SPDX-FileCopyrightText: 2026 John Ercison <john@snurr.nu>
# SPDX-License-Identifier: GPL-2.0-or-later

add_definitions(-DTRANSLATION_DOMAIN=\"plasma_org.kde.plasma.quicksetting.screenshot\")

qt_add_dbus_interfaces(DBUS_SRCS dbus/org.kde.KWin.ScreenShot2.xml)

ecm_add_qml_module(screenshotplugin URI org.kde.plasma.private.mobileshell.screenshotplugin GENERATE_PLUGIN_SOURCE)

target_sources(screenshotplugin PRIVATE
    screenshotutil.cpp
    ${DBUS_SRCS}
)

target_link_libraries(screenshotplugin PRIVATE
    Qt::Core
    Qt::Qml
    Qt::Quick
    Qt::DBus
    KF6::CoreAddons
    KF6::ConfigCore
    KF6::ConfigGui
    KF6::I18n
    KF6::Notifications
)

ecm_finalize_qml_module(screenshotplugin)

install(FILES plasma_mobile_quicksetting_screenshot.notifyrc DESTINATION ${KDE_INSTALL_KNOTIFYRCDIR})