// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

#include "mediainfo.h"

#include <QRegularExpression>
#include <QSet>
#include <QStringList>

#include <algorithm>

extern "C" {
#include <libavformat/avformat.h>
}

using namespace Qt::Literals::StringLiterals;

namespace
{
// Words that start the release details in scene-style names; everything after them is dropped.
bool isReleaseTag(const QString &word)
{
    static const QSet<QString> tags{
        u"web"_s,    u"web-dl"_s, u"webdl"_s,  u"webrip"_s, u"bluray"_s, u"blu-ray"_s, u"bdrip"_s,  u"brrip"_s,  u"hdtv"_s,
        u"dvdrip"_s, u"hdrip"_s,  u"remux"_s,  u"uhd"_s,    u"dsnp"_s,   u"amzn"_s,    u"nf"_s,     u"hmax"_s,   u"atvp"_s,
        u"hulu"_s,   u"pcok"_s,   u"dv"_s,     u"hdr"_s,    u"hdr10"_s,  u"hdr10+"_s,  u"sdr"_s,    u"x264"_s,   u"x265"_s,
        u"h264"_s,   u"h265"_s,   u"hevc"_s,   u"avc"_s,    u"aac"_s,    u"ac3"_s,     u"dts"_s,    u"ddp"_s,    u"10bit"_s,
        u"8bit"_s,   u"repack"_s, u"proper"_s, u"internal"_s, u"imax"_s, u"multi"_s,
    };
    static const QRegularExpression pattern(uR"(^(\d{3,4}[pi]|[248]k|ddp?\d.*|h\d{3}|aac\d.*|dts-.*)$)"_s, QRegularExpression::CaseInsensitiveOption);
    const QString lower = word.toLower();
    return tags.contains(lower) || pattern.match(lower).hasMatch();
}

bool isYear(const QString &word)
{
    static const QRegularExpression pattern(uR"(^\(?(19|20)\d\d\)?$)"_s);
    return pattern.match(word).hasMatch();
}

// The words before the first release tag, joined by spaces.
QString untilReleaseTags(const QString &text)
{
    QStringList kept;
    const QStringList words = text.split(u' ', Qt::SkipEmptyParts);
    for (const QString &word : words) {
        if (isReleaseTag(word)) {
            break;
        }
        kept.append(word);
    }
    // "Movie 2024" reads better as "Movie (2024)".
    if (kept.size() > 1 && isYear(kept.last())) {
        QString year = kept.takeLast();
        year.remove(u'(').remove(u')');
        kept.append(u"(%1)"_s.arg(year));
    }
    QString result = kept.join(u' ');
    // Leftover separators like "Show -" when the tags followed a dash.
    static const QRegularExpression trailing(uR"([\s\-–—:·]+$)"_s);
    static const QRegularExpression leading(uR"(^[\s\-–—:·]+)"_s);
    return result.remove(trailing).remove(leading);
}
}

namespace MediaInfo
{
QString cleanTitle(const QString &fileName)
{
    QString base = fileName;
    static const QRegularExpression extension(uR"(\.[A-Za-z0-9]{2,4}$)"_s);
    base.remove(extension);
    const QString fallback = base;

    // "[Group] Name [1080p] (ABCD1234)": bracketed parts are release details.
    static const QRegularExpression brackets(uR"(\[[^\]]*\]|\{[^}]*\})"_s);
    base.remove(brackets);
    // Parentheses too, when they hold release tags or a checksum, but not "(2024)".
    static const QRegularExpression parens(uR"(\(([^)]*)\))"_s);
    static const QRegularExpression wordSeparator(uR"([\s,]+)"_s);
    static const QRegularExpression checksum(uR"(^[0-9A-Fa-f]{8}$)"_s);
    for (auto it = parens.globalMatch(QString(base)); it.hasNext();) {
        const auto match = it.next();
        const QStringList words = match.captured(1).split(wordSeparator, Qt::SkipEmptyParts);
        if (std::any_of(words.begin(), words.end(), isReleaseTag) || checksum.match(match.captured(1)).hasMatch()) {
            base.replace(match.captured(0), u" "_s);
        }
    }

    // Scene names use dots or underscores between words.
    base.replace(u'_', u' ');
    if (!base.trimmed().contains(u' ')) {
        base.replace(u'.', u' ');
    }
    base = base.simplified();

    static const QRegularExpression episode(uR"(\b[Ss](\d{1,2})[ ._-]?[Ee](\d{1,3})(?:-?[Ee]\d{1,3})*\b)"_s);
    if (const auto match = episode.match(base); match.hasMatch()) {
        const QString code = match.captured(0).toUpper().remove(u' ').remove(u'.').remove(u'_');
        const QString episodeTitle = untilReleaseTags(base.mid(match.capturedEnd()));
        if (!episodeTitle.isEmpty()) {
            return u"%1 · %2"_s.arg(code, episodeTitle);
        }
        const QString show = untilReleaseTags(base.left(match.capturedStart()));
        return show.isEmpty() ? code : u"%1 · %2"_s.arg(show, code);
    }

    const QString title = untilReleaseTags(base);
    return title.isEmpty() ? fallback : title;
}

std::optional<double> probeDuration(const QString &path)
{
    AVFormatContext *context = nullptr;
    if (avformat_open_input(&context, path.toUtf8().constData(), nullptr, nullptr) < 0) {
        return std::nullopt;
    }
    // Most containers store the length in their header; others need a look at the streams.
    if (context->duration == AV_NOPTS_VALUE || context->duration <= 0) {
        avformat_find_stream_info(context, nullptr);
    }
    std::optional<double> seconds;
    if (context->duration != AV_NOPTS_VALUE && context->duration > 0) {
        seconds = double(context->duration) / AV_TIME_BASE;
    }
    avformat_close_input(&context);
    return seconds;
}
}
