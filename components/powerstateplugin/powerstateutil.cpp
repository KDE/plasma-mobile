// SPDX-FileCopyrightText: 2026 Micah Stanley <stanleymicah@proton.me>
// SPDX-License-Identifier: GPL-2.0-or-later

#include "powerstateutil.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QDBusVariant>

namespace
{
const QString upowerService = QStringLiteral("org.freedesktop.UPower");
const QString upowerPath = QStringLiteral("/org/freedesktop/UPower");
const QString upowerInterface = QStringLiteral("org.freedesktop.UPower");
const QString propertiesInterface = QStringLiteral("org.freedesktop.DBus.Properties");
}

PowerStateUtil::PowerStateUtil(QObject *parent)
    : QObject(parent)
{
    QDBusConnection::systemBus().connect(upowerService,
                                         upowerPath,
                                         propertiesInterface,
                                         QStringLiteral("PropertiesChanged"),
                                         this,
                                         SLOT(onPropertiesChanged(QString, QVariantMap, QStringList)));

    refresh();
}

void PowerStateUtil::refresh()
{
    QDBusInterface properties(upowerService, upowerPath, propertiesInterface, QDBusConnection::systemBus());

    const QDBusReply<QDBusVariant> reply = properties.call(QStringLiteral("Get"), upowerInterface, QStringLiteral("OnBattery"));

    if (!reply.isValid()) {
        if (m_available) {
            m_available = false;
            Q_EMIT availableChanged(false);
        }
        return;
    }

    setPluggedIn(!reply.value().variant().toBool());
}

void PowerStateUtil::setPluggedIn(bool pluggedIn)
{
    const bool hadState = m_available;
    const bool wasPluggedIn = m_pluggedIn;

    m_available = true;
    m_pluggedIn = pluggedIn;

    if (!hadState) {
        Q_EMIT availableChanged(true);
    }

    if (!hadState || wasPluggedIn != pluggedIn) {
        Q_EMIT pluggedInChanged(pluggedIn);
    }

    if (hadState && !wasPluggedIn && pluggedIn) {
        Q_EMIT devicePluggedIn();
    }
}

void PowerStateUtil::onPropertiesChanged(const QString &interfaceName, const QVariantMap &changedProperties, const QStringList &invalidatedProperties)
{
    if (interfaceName != upowerInterface) {
        return;
    }

    const QString propertyName = QStringLiteral("OnBattery");

    if (changedProperties.contains(propertyName)) {
        setPluggedIn(!changedProperties.value(propertyName).toBool());
    } else if (invalidatedProperties.contains(propertyName)) {
        refresh();
    }
}
