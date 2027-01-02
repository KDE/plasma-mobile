// SPDX-FileCopyrightText: 2025 Devin Lin <devin@kde.org>
// SPDX-License-Identifier: GPL-2.0-or-later

#include "panelsettingsdbusclient.h"

#include <QDBusConnectionInterface>
#include <QDBusError>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusServiceWatcher>
#include <QDebug>

using namespace Qt::Literals::StringLiterals;

static const QString PLASMASHELL_SERVICE = u"org.kde.plasmashell"_s;

PanelSettingsDBusClient::PanelSettingsDBusClient(QObject *parent)
    : QObject{parent}
{
    auto *watcher = new QDBusServiceWatcher{PLASMASHELL_SERVICE, QDBusConnection::sessionBus(), QDBusServiceWatcher::WatchForRegistration, this};
    connect(watcher, &QDBusServiceWatcher::serviceRegistered, this, &PanelSettingsDBusClient::updateAll);
}

void PanelSettingsDBusClient::connectToDBus()
{
    if (m_interface) {
        // The screen changed, stop listening to the old one
        m_interface->disconnect(this);
        m_interface->deleteLater();
        m_interface = nullptr;
        resetValues();
    }

    if (m_screenName.isEmpty()) {
        return;
    }

    m_interface = new OrgKdePlasmashellMobilePanelsInterface{PLASMASHELL_SERVICE,
                                                             QStringLiteral("/Mobile/Panels/") + QString{m_screenName}.remove(u'-'),
                                                             QDBusConnection::sessionBus(),
                                                             this};

    connectSignals();

    if (QDBusConnection::sessionBus().interface()->isServiceRegistered(PLASMASHELL_SERVICE)) {
        updateAll();
    }
}

QString PanelSettingsDBusClient::screenName() const
{
    return m_screenName;
}

void PanelSettingsDBusClient::setScreenName(const QString &screenName)
{
    if (screenName == m_screenName) {
        return;
    }
    m_screenName = screenName;
    Q_EMIT screenNameChanged();

    connectToDBus();
}

void PanelSettingsDBusClient::connectSignals()
{
    connect(m_interface, &OrgKdePlasmashellMobilePanelsInterface::statusBarHeightChanged, this, &PanelSettingsDBusClient::updateStatusBarHeight);
    connect(m_interface, &OrgKdePlasmashellMobilePanelsInterface::statusBarLeftPaddingChanged, this, &PanelSettingsDBusClient::updateStatusBarLeftPadding);
    connect(m_interface, &OrgKdePlasmashellMobilePanelsInterface::statusBarRightPaddingChanged, this, &PanelSettingsDBusClient::updateStatusBarRightPadding);
    connect(m_interface, &OrgKdePlasmashellMobilePanelsInterface::statusBarCenterSpacingChanged, this, &PanelSettingsDBusClient::updateStatusBarCenterSpacing);
    connect(m_interface, &OrgKdePlasmashellMobilePanelsInterface::navigationPanelHeightChanged, this, &PanelSettingsDBusClient::updateNavigationPanelHeight);
    connect(m_interface,
            &OrgKdePlasmashellMobilePanelsInterface::navigationPanelLeftPaddingChanged,
            this,
            &PanelSettingsDBusClient::updateNavigationPanelLeftPadding);
    connect(m_interface,
            &OrgKdePlasmashellMobilePanelsInterface::navigationPanelRightPaddingChanged,
            this,
            &PanelSettingsDBusClient::updateNavigationPanelRightPadding);
}

void PanelSettingsDBusClient::updateAll()
{
    updateStatusBarHeight();
    updateStatusBarLeftPadding();
    updateStatusBarRightPadding();
    updateStatusBarCenterSpacing();
    updateNavigationPanelHeight();
    updateNavigationPanelLeftPadding();
    updateNavigationPanelRightPadding();
}

void PanelSettingsDBusClient::resetValues()
{
    setValue(&PanelSettingsDBusClient::m_statusBarHeight, -1, &PanelSettingsDBusClient::statusBarHeightChanged);
    setValue(&PanelSettingsDBusClient::m_statusBarLeftPadding, 0, &PanelSettingsDBusClient::statusBarLeftPaddingChanged);
    setValue(&PanelSettingsDBusClient::m_statusBarRightPadding, 0, &PanelSettingsDBusClient::statusBarRightPaddingChanged);
    setValue(&PanelSettingsDBusClient::m_statusBarCenterSpacing, 0, &PanelSettingsDBusClient::statusBarCenterSpacingChanged);
    setValue(&PanelSettingsDBusClient::m_navigationPanelHeight, -1, &PanelSettingsDBusClient::navigationPanelHeightChanged);
    setValue(&PanelSettingsDBusClient::m_navigationPanelLeftPadding, 0, &PanelSettingsDBusClient::navigationPanelLeftPaddingChanged);
    setValue(&PanelSettingsDBusClient::m_navigationPanelRightPadding, 0, &PanelSettingsDBusClient::navigationPanelRightPaddingChanged);
}

void PanelSettingsDBusClient::setValue(qreal PanelSettingsDBusClient::*member, qreal value, void (PanelSettingsDBusClient::*changedSignal)())
{
    if (this->*member == value) {
        return;
    }
    this->*member = value;
    Q_EMIT(this->*changedSignal)();
}

void PanelSettingsDBusClient::fetchValue(QDBusPendingReply<qreal> (OrgKdePlasmashellMobilePanelsInterface::*method)(),
                                         qreal PanelSettingsDBusClient::*member,
                                         void (PanelSettingsDBusClient::*changedSignal)(),
                                         const char *name)
{
    if (!m_interface) {
        return;
    }

    auto *watcher = new QDBusPendingCallWatcher{(m_interface->*method)(), this};
    connect(watcher,
            &QDBusPendingCallWatcher::finished,
            this,
            [this, interface = QPointer{m_interface}, member, changedSignal, name](QDBusPendingCallWatcher *watcher) {
                watcher->deleteLater();

                if (!interface || interface != m_interface) {
                    return;
                }

                const QDBusPendingReply<qreal> reply = *watcher;
                if (reply.isError()) {
                    // Expected if plasmashell hasn't registered the screen's object yet, we get change signals once it does
                    if (reply.error().type() != QDBusError::UnknownObject) {
                        qWarning() << "PanelSettingsDBusClient:" << name << "D-Bus call failed:" << reply.error().message();
                    }
                    return;
                }

                setValue(member, reply.value(), changedSignal);
            });
}

qreal PanelSettingsDBusClient::statusBarHeight() const
{
    return m_statusBarHeight;
}

qreal PanelSettingsDBusClient::statusBarLeftPadding() const
{
    return m_statusBarLeftPadding;
}

qreal PanelSettingsDBusClient::statusBarRightPadding() const
{
    return m_statusBarRightPadding;
}

qreal PanelSettingsDBusClient::statusBarCenterSpacing() const
{
    return m_statusBarCenterSpacing;
}

qreal PanelSettingsDBusClient::navigationPanelHeight() const
{
    return m_navigationPanelHeight;
}

qreal PanelSettingsDBusClient::navigationPanelLeftPadding() const
{
    return m_navigationPanelLeftPadding;
}

qreal PanelSettingsDBusClient::navigationPanelRightPadding() const
{
    return m_navigationPanelRightPadding;
}

void PanelSettingsDBusClient::updateStatusBarHeight()
{
    fetchValue(&OrgKdePlasmashellMobilePanelsInterface::statusBarHeight,
               &PanelSettingsDBusClient::m_statusBarHeight,
               &PanelSettingsDBusClient::statusBarHeightChanged,
               "statusBarHeight");
}

void PanelSettingsDBusClient::updateStatusBarLeftPadding()
{
    fetchValue(&OrgKdePlasmashellMobilePanelsInterface::statusBarLeftPadding,
               &PanelSettingsDBusClient::m_statusBarLeftPadding,
               &PanelSettingsDBusClient::statusBarLeftPaddingChanged,
               "statusBarLeftPadding");
}

void PanelSettingsDBusClient::updateStatusBarRightPadding()
{
    fetchValue(&OrgKdePlasmashellMobilePanelsInterface::statusBarRightPadding,
               &PanelSettingsDBusClient::m_statusBarRightPadding,
               &PanelSettingsDBusClient::statusBarRightPaddingChanged,
               "statusBarRightPadding");
}

void PanelSettingsDBusClient::updateStatusBarCenterSpacing()
{
    fetchValue(&OrgKdePlasmashellMobilePanelsInterface::statusBarCenterSpacing,
               &PanelSettingsDBusClient::m_statusBarCenterSpacing,
               &PanelSettingsDBusClient::statusBarCenterSpacingChanged,
               "statusBarCenterSpacing");
}

void PanelSettingsDBusClient::updateNavigationPanelHeight()
{
    fetchValue(&OrgKdePlasmashellMobilePanelsInterface::navigationPanelHeight,
               &PanelSettingsDBusClient::m_navigationPanelHeight,
               &PanelSettingsDBusClient::navigationPanelHeightChanged,
               "navigationPanelHeight");
}

void PanelSettingsDBusClient::updateNavigationPanelLeftPadding()
{
    fetchValue(&OrgKdePlasmashellMobilePanelsInterface::navigationPanelLeftPadding,
               &PanelSettingsDBusClient::m_navigationPanelLeftPadding,
               &PanelSettingsDBusClient::navigationPanelLeftPaddingChanged,
               "navigationPanelLeftPadding");
}

void PanelSettingsDBusClient::updateNavigationPanelRightPadding()
{
    fetchValue(&OrgKdePlasmashellMobilePanelsInterface::navigationPanelRightPadding,
               &PanelSettingsDBusClient::m_navigationPanelRightPadding,
               &PanelSettingsDBusClient::navigationPanelRightPaddingChanged,
               "navigationPanelRightPadding");
}
