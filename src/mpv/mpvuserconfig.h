#pragma once

#include <QStringList>

// The user's mpv.conf, adapted for libmpv. MpvQt initializes mpv with config loading
// off, so the files are loaded afterwards with "load-config-file". In that mode mpv
// can't resolve "~~/" paths, and a few options would break the embedded player.
namespace MpvUserConfig
{
// $MPV_HOME, else $XDG_CONFIG_HOME/mpv, else ~/.config/mpv.
QString configDir();

// Existing mpv.conf files in the order mpv reads them: system-wide, then the user's.
QStringList configFiles();

struct Prepared {
    QString content;
    // Option names that were dropped, in file order without duplicates.
    QStringList skippedOptions;
};

// Expands "~~/" and "~~home/" to \a configDir and drops options that would take the
// video out of the window or stop the player.
Prepared prepare(const QString &content, const QString &configDir);
}
