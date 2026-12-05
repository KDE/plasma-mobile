# SPDX-FileCopyrightText: 2026 Micah <stanleymicah@proton.me>
# SPDX-License-Identifier: GPL-2.0-or-later

ecm_add_qml_module(powerstateplugin URI org.kde.plasma.private.mobileshell.powerstateplugin GENERATE_PLUGIN_SOURCE)

target_sources(powerstateplugin PRIVATE powerstateutil.cpp)

target_link_libraries(powerstateplugin PRIVATE
    Qt::Qml
    Qt::DBus
)

ecm_finalize_qml_module(powerstateplugin)
