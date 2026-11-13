#include "trackselection.h"

#include <QLocale>
#include <QRegularExpression>

extern "C" {
#include <libavcodec/avcodec.h>
}

#include <functional>

namespace
{
using TrackSelection::Track;

QLocale::Language languageOf(QString tag)
{
    tag = tag.trimmed();
    if (const auto separator = tag.indexOf(QRegularExpression(QStringLiteral("[-_]"))); separator > 0) {
        tag.truncate(separator);
    }
    if (tag.isEmpty()) {
        return QLocale::AnyLanguage;
    }
    if (const auto language = QLocale::codeToLanguage(tag, QLocale::AnyLanguageCode); language != QLocale::AnyLanguage) {
        return language;
    }
    for (int i = QLocale::C + 1; i <= QLocale::LastLanguage; ++i) {
        const auto candidate = static_cast<QLocale::Language>(i);
        if (QLocale::languageToString(candidate).compare(tag, Qt::CaseInsensitive) == 0) {
            return candidate;
        }
    }
    return QLocale::AnyLanguage;
}

// First full (not forced) subtitle matching \a matches, a text one before a bitmap one.
int firstFull(const QList<Track> &tracks, const std::function<bool(const Track &)> &matches)
{
    for (const bool textOnly : {true, false}) {
        for (const Track &track : tracks) {
            if (!track.forced && matches(track) && !(textOnly && TrackSelection::isBitmapSubtitle(track.codec))) {
                return track.id;
            }
        }
    }
    return 0;
}

int fallbackSubtitle(const QList<Track> &tracks, const QStringList &languages)
{
    for (const QString &language : languages) {
        if (const int id = firstFull(tracks, [&](const Track &track) {
                return TrackSelection::sameLanguage(track.lang, language);
            })) {
            return id;
        }
    }
    if (const int id = firstFull(tracks, [](const Track &track) {
            return track.isDefault;
        })) {
        return id;
    }
    return firstFull(tracks, [](const Track &) {
        return true;
    });
}
}

namespace TrackSelection
{
bool isBitmapSubtitle(const QString &codec)
{
    const AVCodecDescriptor *descriptor = avcodec_descriptor_get_by_name(codec.toLatin1().constData());
    return descriptor && (descriptor->props & AV_CODEC_PROP_BITMAP_SUB);
}

bool sameLanguage(const QString &a, const QString &b)
{
    const QLocale::Language first = languageOf(a);
    const QLocale::Language second = languageOf(b);
    if (first != QLocale::AnyLanguage || second != QLocale::AnyLanguage) {
        return first == second;
    }
    // Tags QLocale doesn't know ("und", "mis", made-up ones) only match themselves.
    return !a.trimmed().isEmpty() && a.trimmed().compare(b.trimmed(), Qt::CaseInsensitive) == 0;
}

int pickAudio(const QList<Track> &tracks, const QStringList &preferredLanguages, int currentId)
{
    for (const QString &language : preferredLanguages) {
        for (const Track &track : tracks) {
            if (sameLanguage(track.lang, language)) {
                return track.id;
            }
        }
    }
    return currentId;
}

int pickSubtitle(const QList<Track> &tracks,
                 const QStringList &preferredLanguages,
                 const QStringList &fallbackLanguages,
                 int currentId,
                 bool fallback,
                 int translationId)
{
    for (const QString &language : preferredLanguages) {
        if (const int id = firstFull(tracks, [&](const Track &track) {
                return sameLanguage(track.lang, language);
            })) {
            return id;
        }
    }
    if (fallback && translationId > 0) {
        return translationId;
    }
    if (currentId > 0 || !fallback) {
        return currentId;
    }
    return fallbackSubtitle(tracks, fallbackLanguages);
}

int pickTranslationSource(const QList<Track> &tracks, const QStringList &sourceLanguages, int currentId)
{
    QList<Track> text;
    for (const Track &track : tracks) {
        if (isBitmapSubtitle(track.codec)) {
            continue;
        }
        if (track.id == currentId) {
            return currentId;
        }
        text.append(track);
    }
    if (const int id = fallbackSubtitle(text, sourceLanguages)) {
        return id;
    }
    // Only forced text subtitles left; still better than nothing to translate.
    return text.isEmpty() ? 0 : text.constFirst().id;
}
}
