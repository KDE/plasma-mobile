// SPDX-FileCopyrightText: 2026 Fred <dev@fredfunk.tech>
// SPDX-License-Identifier: GPL-2.0-or-later

#include "automaticbrightness.h"

#include <QDebug>
#include <kscreen/config.h>
#include <kscreen/configmonitor.h>
#include <kscreen/getconfigoperation.h>
#include <kscreen/output.h>
#include <kscreen/setconfigoperation.h>
#include <tuple>

AutomaticBrightness::AutomaticBrightness(QObject *parent)
    : QObject(parent)
{
    auto op = new KScreen::GetConfigOperation(KScreen::ConfigOperation::NoEDID, this);
    connect(op, &KScreen::GetConfigOperation::finished, this, [this, op] {
        if (op->hasError()) {
            qWarning() << "Failed to get display configuration:" << op->errorString();
            return;
        }
        m_config = op->config();
        if (!m_config) {
            return;
        }
        auto monitor = KScreen::ConfigMonitor::instance();
        monitor->addConfig(m_config);
        connect(monitor, &KScreen::ConfigMonitor::configurationChanged, this, &AutomaticBrightness::stateChanged);
        Q_EMIT stateChanged();
    });
}

KScreen::OutputPtr AutomaticBrightness::targetOutput() const
{
    if (!m_config || !m_config->isValid()) {
        return {};
    }

    // Prefer the built-in panel, then the highest-priority supported display.
    const auto rank = [](const KScreen::OutputPtr &output) {
        return std::tuple(output->type() != KScreen::Output::Panel, output->priority());
    };
    KScreen::OutputPtr target;
    const auto outputs = m_config->outputs();
    for (const auto &output : outputs) {
        if (output->isConnected() && output->isEnabled() && output->capabilities().testFlag(KScreen::Output::Capability::AutomaticBrightness)
            && (!target || rank(output) < rank(target))) {
            target = output;
        }
    }
    return target;
}

bool AutomaticBrightness::isAvailable() const
{
    return bool(targetOutput());
}

bool AutomaticBrightness::isEnabled() const
{
    const auto output = targetOutput();
    return output && output->automaticBrightness();
}

void AutomaticBrightness::toggle()
{
    if (m_applying) {
        return;
    }
    const auto output = targetOutput();
    if (!output) {
        return;
    }

    // Keep the displayed state tied to what KScreen reports, even if applying fails.
    auto config = m_config->clone();
    config->output(output->id())->setAutomaticBrightness(!output->automaticBrightness());
    m_applying = true;
    auto op = new KScreen::SetConfigOperation(config, this);
    connect(op, &KScreen::SetConfigOperation::finished, this, [this, op] {
        m_applying = false;
        if (op->hasError()) {
            qWarning() << "Failed to set automatic brightness:" << op->errorString();
        }
    });
}
