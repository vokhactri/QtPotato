// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QList>
#include <QString>

namespace TranslationPresets
{
struct Preset {
    QString id;
    QString name;
    QString description;
    QString guidance;
};

const QList<Preset> &all();
const Preset &find(const QString &id);
}
