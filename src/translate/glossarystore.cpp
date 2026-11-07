// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

#include "glossarystore.h"

#include <QCryptographicHash>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QSet>
#include <QStandardPaths>

using namespace Qt::Literals::StringLiterals;

QString GlossaryStore::pathForDirectory(const QString &directory)
{
    const QString root = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + u"/glossaries"_s;
    const QByteArray digest = QCryptographicHash::hash(QFile::encodeName(QDir::cleanPath(directory)), QCryptographicHash::Sha1).toHex();
    return root + u"/"_s + QString::fromLatin1(digest) + u".json"_s;
}

static QJsonObject glossaryJson(const GlossaryStore::Glossary &glossary)
{
    QJsonArray entries;
    for (const auto &entry : glossary.entries) {
        if (!entry.source.trimmed().isEmpty() && !entry.target.trimmed().isEmpty()) {
            entries.append(QJsonObject{{u"source"_s, entry.source}, {u"target"_s, entry.target}});
        }
    }
    return QJsonObject{{u"directory"_s, glossary.directory}, {u"entries"_s, entries}};
}

GlossaryStore::Glossary GlossaryStore::load(const QString &directory)
{
    Glossary result{QDir::cleanPath(directory), {}};
    QFile file(pathForDirectory(result.directory));
    if (!file.open(QIODevice::ReadOnly)) {
        return result;
    }
    const QJsonObject object = QJsonDocument::fromJson(file.readAll()).object();
    for (const QJsonValue &value : object.value(u"entries"_s).toArray()) {
        const QJsonObject entry = value.toObject();
        const QString source = entry.value(u"source"_s).toString().trimmed();
        const QString target = entry.value(u"target"_s).toString().trimmed();
        if (!source.isEmpty() && !target.isEmpty()) {
            result.entries.append({source, target});
        }
    }
    return result;
}

bool GlossaryStore::save(const Glossary &glossary, QString *error)
{
    const QString directory = QDir::cleanPath(glossary.directory);
    for (const Entry &entry : glossary.entries) {
        if (entry.source.trimmed().isEmpty() || entry.target.trimmed().isEmpty()) {
            if (error) {
                *error = QStringLiteral("Each glossary term must have both an original and a translation.");
            }
            return false;
        }
    }
    const QString path = pathForDirectory(directory);
    if (!QDir().mkpath(QFileInfo(path).absolutePath()) && !QFileInfo::exists(QFileInfo(path).absolutePath())) {
        if (error) {
            *error = QStringLiteral("Could not create the glossary storage directory.");
        }
        return false;
    }
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly) || file.write(QJsonDocument(glossaryJson({directory, glossary.entries})).toJson(QJsonDocument::Indented)) < 0 || !file.commit()) {
        if (error) {
            *error = file.errorString();
            if (error->isEmpty()) {
                *error = QStringLiteral("Could not write the glossary file.");
            }
        }
        return false;
    }
    return true;
}

GlossaryStore::Glossary GlossaryStore::merge(const Glossary &existing, const QList<Entry> &additions)
{
    Glossary result{QDir::cleanPath(existing.directory), existing.entries};
    QSet<QString> sources;
    for (const Entry &entry : result.entries) {
        sources.insert(entry.source.trimmed());
    }
    for (const Entry &entry : additions) {
        const QString source = entry.source.trimmed();
        const QString target = entry.target.trimmed();
        if (!source.isEmpty() && !target.isEmpty() && !sources.contains(source)) {
            result.entries.append({source, target});
            sources.insert(source);
        }
    }
    return result;
}

QString GlossaryStore::serialize(const Glossary &glossary)
{
    return QString::fromUtf8(QJsonDocument(glossaryJson(glossary)).toJson(QJsonDocument::Compact));
}
