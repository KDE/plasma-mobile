// SPDX-FileCopyrightText: 2026 Fred <dev@fredfunk.tech>
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <QObject>
#include <kscreen/types.h>
#include <qqmlregistration.h>

class AutomaticBrightness : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool available READ isAvailable NOTIFY stateChanged)
    Q_PROPERTY(bool enabled READ isEnabled NOTIFY stateChanged)

public:
    explicit AutomaticBrightness(QObject *parent = nullptr);

    bool isAvailable() const;
    bool isEnabled() const;
    Q_INVOKABLE void toggle();

Q_SIGNALS:
    void stateChanged();

private:
    KScreen::OutputPtr targetOutput() const;

    KScreen::ConfigPtr m_config;
    bool m_applying = false;
};
