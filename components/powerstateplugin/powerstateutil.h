// SPDX-FileCopyrightText: 2026 Micah Stanley <stanleymicah@proton.me>
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <QObject>
#include <qqmlregistration.h>
#include <QStringList>
#include <QVariant>

class PowerStateUtil : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool pluggedIn READ pluggedIn NOTIFY pluggedInChanged)
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)

public:
    explicit PowerStateUtil(QObject *parent = nullptr);

    bool pluggedIn() const { return m_pluggedIn; }
    bool available() const { return m_available; }

Q_SIGNALS:
    void pluggedInChanged(bool pluggedIn);
    void availableChanged(bool available);

    // emitted only for an observed transition from a unplugged to plugged in state
    void devicePluggedIn();
    // emitted only for an observed transition from a plugged in to unplugged state
    void deviceUnplugged();

private Q_SLOTS:
    void onPropertiesChanged(const QString &interfaceName, const QVariantMap &changedProperties, const QStringList &invalidatedProperties);

private:
    void refresh();
    void setPluggedIn(bool pluggedIn);

    bool m_pluggedIn = false;
    bool m_available = false;
};

