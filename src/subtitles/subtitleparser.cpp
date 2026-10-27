#include "subtitleparser.h"

#include <KLocalizedString>

#include <QFile>
#include <QHash>
#include <QRegularExpression>

#include <algorithm>
#include <optional>

using namespace Qt::Literals::StringLiterals;

namespace
{
// Gap allowed between two pieces of the same line when merging them.
constexpr qint64 MergeGapMs = 50;
// Nobody can read a line shown for less than this; such cues are animation frames.
constexpr qint64 MinReadableMs = 250;

// "01:02:03,456", "01:02:03.456", "02:03.456" (WebVTT may omit hours).
std::optional<qint64> parseSrtTime(QStringView text)
{
    static const QRegularExpression re(u"^(?:(\\d+):)?(\\d{1,2}):(\\d{1,2})[,.](\\d{1,3})$"_s);
    const auto match = re.matchView(text.trimmed());
    if (!match.hasMatch()) {
        return std::nullopt;
    }
    QString fraction = match.captured(4);
    while (fraction.size() < 3) {
        fraction.append(u'0');
    }
    return ((match.captured(1).toLongLong() * 60 + match.captured(2).toLongLong()) * 60 + match.captured(3).toLongLong()) * 1000 + fraction.toLongLong();
}

// "1:02:03.45" (centiseconds).
std::optional<qint64> parseAssTime(QStringView text)
{
    static const QRegularExpression re(u"^(\\d+):(\\d{1,2}):(\\d{1,2})\\.(\\d{1,3})$"_s);
    const auto match = re.matchView(text.trimmed());
    if (!match.hasMatch()) {
        return std::nullopt;
    }
    QString fraction = match.captured(4);
    while (fraction.size() < 3) {
        fraction.append(u'0');
    }
    return ((match.captured(1).toLongLong() * 60 + match.captured(2).toLongLong()) * 60 + match.captured(3).toLongLong()) * 1000 + fraction.toLongLong();
}

QString formatSrtTime(qint64 ms)
{
    ms = std::max<qint64>(ms, 0);
    return u"%1:%2:%3,%4"_s.arg(ms / 3600000, 2, 10, u'0')
        .arg(ms / 60000 % 60, 2, 10, u'0')
        .arg(ms / 1000 % 60, 2, 10, u'0')
        .arg(ms % 1000, 3, 10, u'0');
}

// Trims every line and drops empty ones.
QString normalizeLines(const QString &text)
{
    QStringList lines;
    for (const QString &line : text.split(u'\n')) {
        const QString trimmed = line.simplified();
        if (!trimmed.isEmpty()) {
            lines.append(trimmed);
        }
    }
    return lines.join(u'\n');
}

QString stripSrtFormatting(const QString &text)
{
    static const QRegularExpression htmlTag(u"<[^>]*>"_s);
    static const QRegularExpression assOverride(u"\\{\\\\[^}]*\\}"_s);
    QString result = text;
    result.remove(htmlTag);
    result.remove(assOverride);
    return normalizeLines(result);
}
}

namespace Subtitles
{
QList<SubtitleCue> parseSrt(const QString &content)
{
    QList<SubtitleCue> cues;
    const QStringList lines = QString(content).remove(u'\r').split(u'\n');

    for (qsizetype i = 0; i < lines.size(); ++i) {
        const QString &line = lines.at(i);
        const qsizetype arrow = line.indexOf(u"-->"_s);
        if (arrow < 0) {
            continue;
        }

        // WebVTT puts cue settings after the end time: "00:01.000 --> 00:02.000 align:start".
        const QString endPart = line.mid(arrow + 3).trimmed().section(u' ', 0, 0);
        const auto start = parseSrtTime(QStringView(line).left(arrow));
        const auto end = parseSrtTime(endPart);
        if (!start || !end) {
            continue;
        }

        QStringList textLines;
        while (i + 1 < lines.size() && !lines.at(i + 1).trimmed().isEmpty()) {
            textLines.append(lines.at(++i));
        }
        cues.append({*start, *end, stripSrtFormatting(textLines.join(u'\n'))});
    }
    return cues;
}

QList<SubtitleCue> parseAss(const QString &content)
{
    QList<SubtitleCue> cues;
    bool inEvents = false;
    QStringList format;

    for (const QString &rawLine : QString(content).remove(u'\r').split(u'\n')) {
        const QString line = rawLine.trimmed();
        if (line.startsWith(u'[')) {
            inEvents = line.compare(u"[Events]"_s, Qt::CaseInsensitive) == 0;
            continue;
        }
        if (!inEvents) {
            continue;
        }

        if (line.startsWith(u"Format:"_s)) {
            format.clear();
            for (const QString &field : line.mid(7).split(u',')) {
                format.append(field.trimmed());
            }
            continue;
        }
        if (!line.startsWith(u"Dialogue:"_s) || format.isEmpty()) {
            continue;
        }

        // Text is the last field and may itself contain commas.
        const QString values = line.mid(9).trimmed();
        QStringList fields;
        qsizetype from = 0;
        for (qsizetype n = 0; n < format.size() - 1; ++n) {
            const qsizetype comma = values.indexOf(u',', from);
            if (comma < 0) {
                break;
            }
            fields.append(values.mid(from, comma - from).trimmed());
            from = comma + 1;
        }
        if (fields.size() != format.size() - 1) {
            continue;
        }
        fields.append(values.mid(from));

        const auto start = parseAssTime(fields.value(format.indexOf(u"Start"_s)));
        const auto end = parseAssTime(fields.value(format.indexOf(u"End"_s)));
        if (!start || !end) {
            continue;
        }
        cues.append({*start, *end, assEventText(fields.last())});
    }
    return cues;
}

QList<SubtitleCue> parseFile(const QString &path, QString *error)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        if (error) {
            *error = i18n("Could not read %1: %2", path, file.errorString());
        }
        return {};
    }

    QString content = QString::fromUtf8(file.readAll());
    if (content.startsWith(QChar(0xFEFF))) {
        content.remove(0, 1);
    }
    if (content.contains(u"[Events]"_s, Qt::CaseInsensitive)) {
        return parseAss(content);
    }
    return parseSrt(content);
}

QString assEventText(QStringView text)
{
    static const QRegularExpression overrideBlock(u"\\{[^}]*\\}"_s);
    // \p1, \p2… switch to drawing mode: the "text" is vector shapes, not words.
    static const QRegularExpression drawing(u"\\{[^}]*\\\\p[1-9][^}]*\\}"_s);

    QString result = text.toString();
    if (drawing.match(result).hasMatch()) {
        return {};
    }
    result.remove(overrideBlock);
    result.replace(u"\\N"_s, u"\n"_s).replace(u"\\n"_s, u"\n"_s).replace(u"\\h"_s, u" "_s);
    return normalizeLines(result);
}

QList<SubtitleCue> mergeRepeated(QList<SubtitleCue> cues)
{
    cues.removeIf([](const SubtitleCue &cue) {
        return cue.text.isEmpty() || cue.endMs <= cue.startMs;
    });
    std::stable_sort(cues.begin(), cues.end(), [](const SubtitleCue &a, const SubtitleCue &b) {
        return a.startMs < b.startMs;
    });

    QList<SubtitleCue> merged;
    QHash<QString, qsizetype> lastIndexByText;
    for (const SubtitleCue &cue : std::as_const(cues)) {
        const auto it = lastIndexByText.constFind(cue.text);
        if (it != lastIndexByText.cend()) {
            SubtitleCue &previous = merged[*it];
            if (cue.startMs <= previous.endMs + MergeGapMs) {
                previous.endMs = std::max(previous.endMs, cue.endMs);
                continue;
            }
        }
        lastIndexByText.insert(cue.text, merged.size());
        merged.append(cue);
    }
    merged.removeIf([](const SubtitleCue &cue) {
        return cue.endMs - cue.startMs < MinReadableMs;
    });
    return merged;
}

QString toSrt(const QList<SubtitleCue> &cues)
{
    QString out;
    for (qsizetype i = 0; i < cues.size(); ++i) {
        const SubtitleCue &cue = cues.at(i);
        out += QString::number(i + 1) + u'\n' + formatSrtTime(cue.startMs) + u" --> "_s + formatSrtTime(cue.endMs) + u'\n' + cue.text + u"\n\n"_s;
    }
    return out;
}
}
