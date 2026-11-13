#pragma once

#include "subtitleparser.h"

#include <atomic>

namespace Subtitles
{
struct ExtractResult {
    QList<SubtitleCue> cues;
    QString error;
};

// Decodes a text subtitle stream of a media file with FFmpeg. \a streamIndex is the
// FFmpeg stream index (mpv reports it as "ff-index"). Blocking; run it off the GUI thread.
ExtractResult extractEmbedded(const QString &path, int streamIndex, const std::atomic_bool &cancelled);

struct SourceResult {
    // FFmpeg stream index of the subtitle to translate, or -1 when the file has no
    // text subtitle.
    int streamIndex = -1;
    QString error;
};

// The embedded subtitle of a file that is not open in mpv to translate, chosen like
// MpvItem::translationSourceId(): English first, then the audio language. Blocking.
SourceResult findTranslationSource(const QString &path);
}
