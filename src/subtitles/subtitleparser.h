#pragma once

#include <QList>
#include <QString>

struct SubtitleCue {
    qint64 startMs = 0;
    qint64 endMs = 0;
    // Plain text without formatting; lines separated by '\n'.
    QString text;

    bool operator==(const SubtitleCue &) const = default;
};

namespace Subtitles
{
// SubRip and WebVTT.
QList<SubtitleCue> parseSrt(const QString &content);
// Dialogue events of an ASS/SSA script.
QList<SubtitleCue> parseAss(const QString &content);
// Picks the parser from the content. Sets \a error when the file can't be read.
QList<SubtitleCue> parseFile(const QString &path, QString *error);

// Text of an ASS event without override tags. Empty for vector drawings.
QString assEventText(QStringView text);

// Drops empty cues, sorts by start time, and merges cues that repeat the same text
// back to back (typesetting often splits one line into many short frames). Cues that
// stay too short to read after merging are dropped as animation frames.
QList<SubtitleCue> mergeRepeated(QList<SubtitleCue> cues);

QString toSrt(const QList<SubtitleCue> &cues);
}
