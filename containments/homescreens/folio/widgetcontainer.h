// SPDX-FileCopyrightText: 2023 Devin Lin <devin@kde.org>
// SPDX-License-Identifier: LGPL-2.0-or-later

#pragma once

#include <QMouseEvent>
#include <QPointer>
#include <QQuickItem>
#include <QTimer>

class WidgetContainer : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool editMode READ editMode WRITE setEditMode NOTIFY editModeChanged)

    Q_PROPERTY(QQuickItem *hitItem READ hitItem WRITE setHitItem NOTIFY hitItemChanged FINAL)
    Q_PROPERTY(qreal hitPadding READ hitPadding WRITE setHitPadding NOTIFY hitPaddingChanged FINAL)

public:
    WidgetContainer(QQuickItem *parent = nullptr);

    bool editMode() const;
    void setEditMode(bool editMode);

    QQuickItem *hitItem() const;
    void setHitItem(QQuickItem *hitItem);

    qreal hitPadding() const;
    void setHitPadding(qreal hitPadding);

    bool contains(const QPointF &point) const override;

Q_SIGNALS:
    void editModeChanged();
    void pressReleased();
    void startEditMode(QPointF pressPoint);
    void hitItemChanged();
    void hitPaddingChanged();

protected:
    bool childMouseEventFilter(QQuickItem *item, QEvent *event) override;
    void mousePressEvent(QMouseEvent *event) override;
    void mouseMoveEvent(QMouseEvent *event) override;
    void mouseReleaseEvent(QMouseEvent *event) override;
    void mouseUngrabEvent() override;

private Q_SLOTS:
    void startPressAndHold();
    void onActiveFocusChanged(bool activeFocus);

private:
    bool validMouseEvent(QMouseEvent *event);

    bool m_pressed{false};
    bool m_editMode{false};
    QPointer<QQuickItem> m_hitItem{nullptr};
    qreal m_hitPadding{0.0};
    QTimer *m_pressAndHoldTimer{nullptr};
    QPointF m_mouseDownPosition{};
};

QML_DECLARE_TYPE(WidgetContainer)
