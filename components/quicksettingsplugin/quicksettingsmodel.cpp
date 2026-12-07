/*
 *   SPDX-FileCopyrightText: 2021 Aleix Pol Gonzalez <aleixpol@kde.org>
 *   SPDX-FileCopyrightText: 2022-2024 Devin Lin <devin@kde.org>
 *
 *   SPDX-License-Identifier: LGPL-2.0-or-later
 */

#include "quicksettingsmodel.h"

#include <KPackage/PackageLoader>

#include <KLocalizedQmlContext>
#include <QFileInfo>
#include <QQmlContext>
#include <QQmlEngine>
#include <utility>

QuickSettingsModel::QuickSettingsModel(QObject *parent)
    : QAbstractListModel{parent}
    , m_savedQuickSettings{new SavedQuickSettings{this}}
{
    auto *enabledModel = m_savedQuickSettings->enabledQuickSettingsModel();
    connect(enabledModel, &SavedQuickSettingsModel::modelReset, this, &QuickSettingsModel::loadQuickSettings);
    connect(enabledModel, &SavedQuickSettingsModel::rowsInserted, this, &QuickSettingsModel::loadQuickSettings);
    connect(enabledModel, &SavedQuickSettingsModel::rowsRemoved, this, &QuickSettingsModel::loadQuickSettings);
    connect(enabledModel, &SavedQuickSettingsModel::rowsMoved, this, &QuickSettingsModel::loadQuickSettings);
}

void QuickSettingsModel::classBegin()
{
    m_loaded = true;
    loadQuickSettings();
}

void QuickSettingsModel::componentComplete()
{
}

QHash<int, QByteArray> QuickSettingsModel::roleNames() const
{
    return {{Qt::UserRole, "modelData"}};
}

int QuickSettingsModel::rowCount(const QModelIndex &parent) const
{
    Q_UNUSED(parent)
    return m_quickSettings.size();
}

QVariant QuickSettingsModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= rowCount({}) || role != Qt::UserRole) {
        return {};
    }

    QObject *obj = m_quickSettings[index.row()];
    return QVariant::fromValue<QObject *>(obj);
}

QuickSetting *QuickSettingsModel::loadQuickSettingComponent(KPluginMetaData metaData)
{
    // Load KPackage
    const KPackage::Package package = KPackage::PackageLoader::self()->loadPackage("KPackage/GenericQML", QFileInfo(metaData.fileName()).path());
    if (!package.isValid()) {
        return nullptr;
    }

    // Create translation context
    QQmlEngine *engine = qmlEngine(this);
    auto *i18nContext = new KLocalizedQmlContext(engine);
    i18nContext->setTranslationDomain(QLatin1String("plasma_") + metaData.pluginId());
    engine->rootContext()->setContextObject(i18nContext);
    QQmlEngine::setContextForObject(i18nContext, engine->rootContext());

    // Create component synchronously
    QQmlComponent component(engine, package.fileUrl("mainscript"));
    if (component.isError()) {
        qWarning() << "Unable to load quick setting element:" << metaData.pluginId();
        for (auto error : component.errors()) {
            qWarning() << error;
        }
        return nullptr;
    }

    // Create object
    QObject *object = component.create(engine->rootContext());
    if (!object) {
        qWarning() << "Unable to create quick setting element:" << metaData.pluginId();
        return nullptr;
    }

    auto *createdSetting = qobject_cast<QuickSetting *>(object);
    if (!createdSetting) {
        object->deleteLater();
        return nullptr;
    }

    // Keep unavailable settings alive so they can appear when availability changes.
    createdSetting->setParent(this);
    connect(createdSetting, &QuickSetting::availableChanged, this, &QuickSettingsModel::updateVisibleQuickSettings);
    return createdSetting;
}

void QuickSettingsModel::loadQuickSettings()
{
    if (!m_loaded) {
        return;
    }

    auto previousSettings = std::exchange(m_loadedSettings, {});
    for (const auto &metaData : m_savedQuickSettings->enabledQuickSettingsModel()->list()) {
        const auto id = metaData.pluginId();
        if (m_loadedSettings.contains(id)) {
            continue;
        }
        auto *setting = previousSettings.take(id);
        if (!setting) {
            setting = loadQuickSettingComponent(metaData);
        }
        if (setting) {
            m_loadedSettings.insert(id, setting);
        }
    }
    updateVisibleQuickSettings();
    for (auto *setting : std::as_const(previousSettings)) {
        disconnect(setting, nullptr, this, nullptr);
        setting->deleteLater();
    }
}

void QuickSettingsModel::updateVisibleQuickSettings()
{
    QList<QuickSetting *> visibleSettings;
    for (const auto &metaData : m_savedQuickSettings->enabledQuickSettingsModel()->list()) {
        auto *setting = m_loadedSettings.value(metaData.pluginId());
        if (setting && setting->isAvailable() && !visibleSettings.contains(setting)) {
            visibleSettings.append(setting);
        }
    }
    if (m_quickSettings == visibleSettings) {
        return;
    }
    const bool countHasChanged = m_quickSettings.size() != visibleSettings.size();
    beginResetModel();
    m_quickSettings = std::move(visibleSettings);
    endResetModel();
    if (countHasChanged) {
        Q_EMIT countChanged();
    }
}
