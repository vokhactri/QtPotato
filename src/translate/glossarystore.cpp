// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

#include "glossarystore.h"

#include <QCryptographicHash>
#include <QCollator>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonParseError>
#include <QLocale>
#include <QRegularExpression>
#include <QSaveFile>
#include <QSet>
#include <QStandardPaths>

#include <algorithm>

using namespace Qt::Literals::StringLiterals;

QStringList GlossaryStore::sortedEpisodes(QStringList episodes)
{
    episodes.removeDuplicates();
    // The C/POSIX collator ignores numeric mode. Use a fixed locale so the
    // order is stable across machines and 2 always precedes 10.
    QCollator collator(QLocale(QLocale::English, QLocale::UnitedStates));
    collator.setNumericMode(true);
    collator.setCaseSensitivity(Qt::CaseInsensitive);
    std::sort(episodes.begin(), episodes.end(), [&](const QString &a, const QString &b) {
        if (a.isEmpty() != b.isEmpty()) {
            return a.isEmpty();
        }
        const int order = collator.compare(a, b);
        return order == 0 ? a < b : order < 0;
    });
    return episodes;
}

GlossaryStore::Glossary GlossaryStore::assignEpisode(const Glossary &existing, const QStringList &subtitleTexts, const QString &episode)
{
    if (episode.isEmpty()) {
        return existing;
    }
    Glossary result = existing;
    if (!result.episodes.contains(episode)) {
        result.episodes.append(episode);
    }
    result.episodes = sortedEpisodes(result.episodes);

    QStringList texts;
    for (const QString &text : subtitleTexts) {
        // Match wrapped phrases within a cue, not unrelated words across cues.
        texts.append(text.normalized(QString::NormalizationForm_C).toCaseFolded().simplified());
    }
    for (Entry &entry : result.entries) {
        if (!entry.episode.isEmpty()) {
            continue;
        }
        const QString term = entry.source.normalized(QString::NormalizationForm_C).toCaseFolded().simplified();
        if (term.isEmpty()) {
            continue;
        }
        // Unicode word boundaries prevent "Ye" matching "yesterday", or "ID"
        // matching "video". Escape punctuation so names like "C++" are literal.
        const QRegularExpression pattern(u"(?<![\\p{L}\\p{M}\\p{N}_])"_s
                                             + QRegularExpression::escape(term)
                                             + u"(?![\\p{L}\\p{M}\\p{N}_])"_s);
        for (const QString &text : std::as_const(texts)) {
            if (pattern.match(text).hasMatch()) {
                entry.episode = episode;
                break;
            }
        }
    }
    return result;
}

GlossaryStore::Glossary GlossaryStore::assignUnassigned(const Glossary &existing, const QString &episode)
{
    if (episode.isEmpty()) {
        return existing;
    }
    Glossary result = existing;
    bool assigned = false;
    for (Entry &entry : result.entries) {
        if (entry.episode.isEmpty()) {
            entry.episode = episode;
            assigned = true;
        }
    }
    if (assigned && !result.episodes.contains(episode)) {
        result.episodes.append(episode);
    }
    if (assigned) {
        result.episodes = sortedEpisodes(result.episodes);
    }
    return result;
}

QString GlossaryStore::pathForDirectory(const QString &directory)
{
    const QString root = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + u"/glossaries"_s;
    const QByteArray digest = QCryptographicHash::hash(QFile::encodeName(QDir::cleanPath(directory)), QCryptographicHash::Sha1).toHex();
    return root + u"/"_s + QString::fromLatin1(digest) + u".json"_s;
}

static QJsonObject glossaryJson(const GlossaryStore::Glossary &glossary, bool includeGroups = true)
{
    QJsonArray entries;
    for (const auto &entry : glossary.entries) {
        if (!entry.source.trimmed().isEmpty() && !entry.target.trimmed().isEmpty()) {
            QJsonObject object{{u"source"_s, entry.source}, {u"target"_s, entry.target}};
            if (includeGroups && !entry.episode.isEmpty()) {
                object.insert(u"episode"_s, entry.episode);
            }
            entries.append(object);
        }
    }
    QJsonObject object{{u"directory"_s, glossary.directory}, {u"entries"_s, entries}};
    if (includeGroups) {
        object.insert(u"episodes"_s, QJsonArray::fromStringList(GlossaryStore::sortedEpisodes(glossary.episodes)));
    }
    return object;
}

GlossaryStore::Glossary GlossaryStore::load(const QString &directory)
{
    Glossary result{QDir::cleanPath(directory), {}, {}};
    QFile file(pathForDirectory(result.directory));
    if (!file.open(QIODevice::ReadOnly)) {
        return result;
    }
    const QJsonObject object = QJsonDocument::fromJson(file.readAll()).object();
    for (const auto &value : object.value(u"episodes"_s).toArray()) {
        const QString episode = value.toString();
        if (!episode.isEmpty() && !result.episodes.contains(episode)) {
            result.episodes.append(episode);
        }
    }
    for (const QJsonValue &value : object.value(u"entries"_s).toArray()) {
        const QJsonObject entry = value.toObject();
        const QString source = entry.value(u"source"_s).toString().trimmed();
        const QString target = entry.value(u"target"_s).toString().trimmed();
        if (!source.isEmpty() && !target.isEmpty()) {
            const QString episode = entry.value(u"episode"_s).toString();
            result.entries.append({source, target, episode});
            if (!episode.isEmpty() && !result.episodes.contains(episode)) {
                result.episodes.append(episode);
            }
        }
    }
    // Do not resurrect empty groups from an older file. A group is meaningful
    // only while at least one entry belongs to it.
    QSet<QString> usedEpisodes;
    for (const Entry &entry : std::as_const(result.entries)) {
        if (!entry.episode.isEmpty()) {
            usedEpisodes.insert(entry.episode);
        }
    }
    result.episodes.erase(std::remove_if(result.episodes.begin(), result.episodes.end(), [&](const QString &episode) {
        return !usedEpisodes.contains(episode);
    }), result.episodes.end());
    result.episodes = sortedEpisodes(result.episodes);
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
    if (!file.open(QIODevice::WriteOnly) || file.write(QJsonDocument(glossaryJson({directory, glossary.entries, glossary.episodes})).toJson(QJsonDocument::Indented)) < 0 || !file.commit()) {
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

GlossaryStore::Glossary GlossaryStore::merge(const Glossary &existing, const QList<Entry> &additions, const QString &episode)
{
    Glossary result = existing;
    result.directory = QDir::cleanPath(existing.directory);
    if (!episode.isEmpty() && !result.episodes.contains(episode)) {
        result.episodes.append(episode);
    }
    QSet<QString> sources;
    for (const Entry &entry : result.entries) {
        sources.insert(entry.source.trimmed().normalized(QString::NormalizationForm_C).toCaseFolded());
    }
    for (const Entry &entry : additions) {
        const QString source = entry.source.trimmed();
        const QString target = entry.target.trimmed();
        const QString key = source.normalized(QString::NormalizationForm_C).toCaseFolded();
        if (!source.isEmpty() && !target.isEmpty() && !sources.contains(key)) {
            result.entries.append({source, target, episode});
            sources.insert(key);
        }
    }
    return result;
}

QString GlossaryStore::serialize(const Glossary &glossary)
{
    // Grouping is presentation metadata, not a change to translation inputs.
    // Preserve existing cache keys when old entries acquire groups.
    return QString::fromUtf8(QJsonDocument(glossaryJson(glossary, false)).toJson(QJsonDocument::Compact));
}

bool GlossaryStore::exportFile(const QString &path, const Glossary &glossary, QString *error)
{
    for (const Entry &entry : glossary.entries) {
        if (entry.source.trimmed().isEmpty() || entry.target.trimmed().isEmpty()) {
            if (error) *error = QStringLiteral("Each glossary term must have both an original and a translation.");
            return false;
        }
    }
    QJsonObject object = glossaryJson(glossary);
    object.remove(u"directory"_s);
    object.insert(u"version"_s, 1);
    QSaveFile file(path);
    const QByteArray data = QJsonDocument(object).toJson(QJsonDocument::Indented);
    if (!file.open(QIODevice::WriteOnly) || file.write(data) != data.size() || !file.commit()) {
        if (error) *error = file.errorString();
        return false;
    }
    return true;
}

bool GlossaryStore::importFile(const QString &path, Glossary *glossary, QString *error)
{
    const auto invalid = [&](const QString &message) {
        if (error) *error = message;
        return false;
    };
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        return invalid(file.errorString());
    }
    QJsonParseError parseError;
    const QJsonDocument document = QJsonDocument::fromJson(file.readAll(), &parseError);
    if (parseError.error != QJsonParseError::NoError) {
        return invalid(parseError.errorString());
    }
    if (!document.isObject()) {
        return invalid(QStringLiteral("Expected a glossary JSON object."));
    }
    const QJsonObject object = document.object();
    if (object.contains(u"version"_s) && object.value(u"version"_s) != QJsonValue(1)) {
        return invalid(QStringLiteral("Unsupported glossary file version."));
    }
    if (!object.value(u"entries"_s).isArray()) {
        return invalid(QStringLiteral("The glossary must contain an entries array."));
    }
    Glossary result;
    if (object.contains(u"episodes"_s)) {
        if (!object.value(u"episodes"_s).isArray()) {
            return invalid(QStringLiteral("The episodes field must be an array."));
        }
        for (const QJsonValue &value : object.value(u"episodes"_s).toArray()) {
            if (!value.isString()) {
                return invalid(QStringLiteral("Each episode must be a string."));
            }
            const QString episode = value.toString();
            if (!episode.isEmpty() && !result.episodes.contains(episode)) {
                result.episodes.append(episode);
            }
        }
    }
    for (const QJsonValue &value : object.value(u"entries"_s).toArray()) {
        if (!value.isObject()) {
            return invalid(QStringLiteral("Each glossary entry must be an object."));
        }
        const QJsonObject entry = value.toObject();
        const QString source = entry.value(u"source"_s).toString().trimmed();
        const QString target = entry.value(u"target"_s).toString().trimmed();
        if (source.isEmpty() || target.isEmpty()) {
            return invalid(QStringLiteral("Each glossary term must have both an original and a translation."));
        }
        if (entry.contains(u"episode"_s) && !entry.value(u"episode"_s).isString()) {
            return invalid(QStringLiteral("The entry episode must be a string."));
        }
        const QString episode = entry.value(u"episode"_s).toString();
        result.entries.append({source, target, episode});
        if (!episode.isEmpty() && !result.episodes.contains(episode)) {
            result.episodes.append(episode);
        }
    }
    *glossary = result;
    return true;
}

GlossaryStore::Glossary GlossaryStore::mergeImported(const Glossary &existing, const Glossary &imported)
{
    Glossary result = existing;
    for (const QString &episode : imported.episodes) {
        if (!episode.isEmpty() && !result.episodes.contains(episode)) {
            result.episodes.append(episode);
        }
    }
    QSet<QString> sources;
    for (const Entry &entry : existing.entries) {
        sources.insert(entry.source.trimmed().normalized(QString::NormalizationForm_C).toCaseFolded());
    }
    // Use the same duplicate rule as automatic extraction, retaining the
    // existing spelling, translation and episode when an Original is known.
    for (const Entry &entry : imported.entries) {
        if (!entry.episode.isEmpty() && !result.episodes.contains(entry.episode)) {
            result.episodes.append(entry.episode);
        }
        const QString source = entry.source.trimmed();
        const QString target = entry.target.trimmed();
        const QString key = source.normalized(QString::NormalizationForm_C).toCaseFolded();
        if (!source.isEmpty() && !target.isEmpty() && !sources.contains(key)) {
            result.entries.append({source, target, entry.episode});
            sources.insert(key);
        }
    }
    return result;
}
