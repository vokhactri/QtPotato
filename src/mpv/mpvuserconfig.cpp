#include "mpvuserconfig.h"

#include <QDir>
#include <QFileInfo>
#include <QStandardPaths>

using namespace Qt::Literals::StringLiterals;

namespace
{
// vo must stay libmpv to render inside the window; idle=no would shut mpv down after
// a file ends; the rest belong to a standalone mpv window.
const QStringList SkippedOptions{
    u"vo"_s,
    u"idle"_s,
    u"wid"_s,
    u"fs"_s,
    u"fullscreen"_s,
    u"force-window"_s,
    u"gpu-api"_s,
    u"gpu-context"_s,
    u"config"_s,
    u"config-dir"_s,
    u"player-operation-mode"_s,
};

// "--no-fs=yes" -> "fs"
QString optionName(QStringView line)
{
    QStringView name = line;
    if (name.startsWith(u"--")) {
        name = name.mid(2);
    }
    const qsizetype end = name.indexOf(u'=');
    if (end >= 0) {
        name = name.left(end);
    }
    name = name.trimmed();
    if (name.startsWith(u"no-")) {
        name = name.mid(3);
    }
    return name.toString();
}
}

namespace MpvUserConfig
{
QString configDir()
{
    if (const QString home = qEnvironmentVariable("MPV_HOME"); !home.isEmpty()) {
        return QDir::cleanPath(home);
    }
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + u"/mpv"_s;
}

QStringList configFiles()
{
    QStringList files;
    for (const QString &path : QStringList{u"/etc/mpv/mpv.conf"_s, configDir() + u"/mpv.conf"_s}) {
        if (QFileInfo(path).isFile()) {
            files.append(path);
        }
    }
    return files;
}

Prepared prepare(const QString &content, const QString &configDir)
{
    Prepared result;
    QStringList lines;
    const QString dir = configDir.endsWith(u'/') ? configDir : configDir + u'/';

    for (QString line : QString(content).remove(u'\r').split(u'\n')) {
        const QString trimmed = line.trimmed();
        if (trimmed.isEmpty() || trimmed.startsWith(u'#') || trimmed.startsWith(u'[')) {
            lines.append(line);
            continue;
        }

        const QString name = optionName(trimmed);
        if (SkippedOptions.contains(name)) {
            if (!result.skippedOptions.contains(name)) {
                result.skippedOptions.append(name);
            }
            lines.append(u"# skipped by QtPotato: "_s + line);
            continue;
        }

        line.replace(u"~~home/"_s, dir).replace(u"~~/"_s, dir);
        lines.append(line);
    }
    result.content = lines.join(u'\n');
    return result;
}
}
