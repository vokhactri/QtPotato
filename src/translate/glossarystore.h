// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QList>
#include <QString>
#include <QStringList>

class GlossaryStore
{
public:
    struct Entry { QString source; QString target; QString episode = {}; };
    // An empty episode has not been matched to source subtitles yet. Keep episode
    // names separately so episodes with no new terms still have a group.
    struct Glossary { QString directory; QList<Entry> entries; QStringList episodes = {}; };

    static Glossary load(const QString &directory);
    static bool save(const Glossary &glossary, QString *error = nullptr);
    static Glossary merge(const Glossary &existing, const QList<Entry> &additions, const QString &episode = {});
    static QString serialize(const Glossary &glossary);
    static QString pathForDirectory(const QString &directory);
    // Portable JSON: no dependency on the original video directory.
    static bool exportFile(const QString &path, const Glossary &glossary, QString *error = nullptr);
    static bool importFile(const QString &path, Glossary *glossary, QString *error = nullptr);
    static Glossary mergeImported(const Glossary &existing, const Glossary &imported);
    // Match unassigned entries against source cues. Existing translations and
    // ownership stay unchanged, and grouping never affects serialize() (cache keys).
    static Glossary assignEpisode(const Glossary &existing, const QStringList &subtitleTexts, const QString &episode);
    // New terms belong to the episode being translated. This also migrates
    // legacy/imported entries that have no episode because their provenance is
    // unavailable; existing episode ownership is never changed.
    static Glossary assignUnassigned(const Glossary &existing, const QString &episode);
    static QStringList sortedEpisodes(QStringList episodes);
};
