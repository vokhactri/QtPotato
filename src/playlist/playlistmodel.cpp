// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

#include "playlistmodel.h"

#include "mediainfo.h"

#include <KConfigGroup>
#include <KSharedConfig>

#include <QCollator>
#include <QCryptographicHash>
#include <QDir>
#include <QFileInfo>
#include <QMimeDatabase>
#include <QtConcurrentRun>

#include <algorithm>

using namespace Qt::Literals::StringLiterals;

namespace
{
KConfigGroup sessionGroup()
{
    return KSharedConfig::openStateConfig()->group(u"LastSession"_s);
}

// A playlist of several files has no folder to name it; its files do.
QString playlistScope(const QList<QUrl> &urls)
{
    QCryptographicHash hash(QCryptographicHash::Sha1);
    for (const QUrl &url : urls) {
        hash.addData(url.toString().toUtf8());
        hash.addData("\n");
    }
    return u"playlist:"_s + QString::fromLatin1(hash.result().toHex());
}

// Closing within this share of the end counts as having watched the whole file.
constexpr double WatchedRatio = 0.95;
}

PlaylistModel::PlaylistModel(QObject *parent)
    : QAbstractListModel(parent)
{
    // Reading many files at once from one disk is slower than a few at a time.
    m_probePool.setMaxThreadCount(2);
}

PlaylistModel::~PlaylistModel()
{
    m_probePool.clear();
}

int PlaylistModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : int(m_urls.size());
}

QVariant PlaylistModel::data(const QModelIndex &index, int role) const
{
    if (!checkIndex(index, CheckIndexOption::IndexIsValid)) {
        return {};
    }
    const QUrl &url = m_urls.at(index.row());
    switch (role) {
    case UrlRole:
        return url;
    case Qt::DisplayRole:
    case NameRole:
        return url.isLocalFile() ? url.fileName() : url.toDisplayString();
    case IsPlayingRole:
        return index.row() == m_playingIndex;
    case TitleRole:
        return url.isLocalFile() ? MediaInfo::cleanTitle(url.fileName()) : url.toDisplayString();
    case DurationRole:
        return m_durations.value(url, -1);
    }
    return {};
}

QHash<int, QByteArray> PlaylistModel::roleNames() const
{
    return {
        {UrlRole, "url"},
        {NameRole, "name"},
        {IsPlayingRole, "isPlaying"},
        {TitleRole, "title"},
        {DurationRole, "duration"},
    };
}

int PlaylistModel::count() const
{
    return int(m_urls.size());
}

int PlaylistModel::playingIndex() const
{
    return m_playingIndex;
}

QUrl PlaylistModel::folder() const
{
    return m_folder;
}

QString PlaylistModel::sharedScope() const
{
    return m_sharedScope;
}

bool PlaylistModel::isMediaFile(const QString &fileName)
{
    static const QMimeDatabase mimeDatabase;
    const QString mimeType = mimeDatabase.mimeTypeForFile(fileName, QMimeDatabase::MatchExtension).name();
    return mimeType.startsWith(u"video/") || mimeType.startsWith(u"audio/");
}

QList<QUrl> PlaylistModel::mediaFilesIn(const QString &folder)
{
    QStringList names;
    const QStringList entries = QDir(folder).entryList(QDir::Files | QDir::Readable);
    for (const QString &name : entries) {
        if (isMediaFile(name)) {
            names.append(name);
        }
    }

    QCollator collator;
    collator.setNumericMode(true);
    collator.setCaseSensitivity(Qt::CaseInsensitive);
    std::sort(names.begin(), names.end(), collator);

    QList<QUrl> urls;
    const QDir dir(folder);
    for (const QString &name : std::as_const(names)) {
        urls.append(QUrl::fromLocalFile(dir.absoluteFilePath(name)));
    }
    return urls;
}

QList<QUrl> PlaylistModel::expand(const QList<QUrl> &urls) const
{
    QList<QUrl> result;
    for (const QUrl &url : urls) {
        if (url.isLocalFile() && QFileInfo(url.toLocalFile()).isDir()) {
            result.append(mediaFilesIn(url.toLocalFile()));
        } else {
            result.append(url);
        }
    }
    return result;
}

void PlaylistModel::openFile(const QUrl &url, bool loadSiblings)
{
    openFile(url, loadSiblings, 0);
}

void PlaylistModel::openFile(const QUrl &url, bool loadSiblings, double start)
{
    if (!url.isValid()) {
        return;
    }
    if (url.isLocalFile() && QFileInfo(url.toLocalFile()).isDir()) {
        openFolder(url);
        return;
    }

    QList<QUrl> urls{url};
    if (loadSiblings && url.isLocalFile()) {
        const QFileInfo file(url.toLocalFile());
        if (isMediaFile(file.fileName())) {
            urls = mediaFilesIn(file.absolutePath());
            // Files whose type is not recognized (or that vanished) still play.
            if (!urls.contains(url)) {
                urls = {url};
            }
        }
    }

    reset(urls, {});
    play(std::max<int>(0, int(m_urls.indexOf(url))), start);
}

bool PlaylistModel::openFolder(const QUrl &folder)
{
    if (!folder.isLocalFile()) {
        return false;
    }
    const QString path = QDir::cleanPath(QFileInfo(folder.toLocalFile()).absoluteFilePath());
    const QList<QUrl> urls = mediaFilesIn(path);
    if (urls.isEmpty()) {
        return false;
    }
    const QUrl folderUrl = QUrl::fromLocalFile(path);
    reset(urls, folderUrl, folderUrl.toString());
    play(0);
    return true;
}

void PlaylistModel::append(const QList<QUrl> &urls)
{
    const QList<QUrl> added = expand(urls);
    if (added.isEmpty()) {
        return;
    }
    beginInsertRows({}, int(m_urls.size()), int(m_urls.size() + added.size() - 1));
    m_urls.append(added);
    endInsertRows();
    Q_EMIT countChanged();
    probeDurations(added);
}

void PlaylistModel::replace(const QList<QUrl> &urls)
{
    const QList<QUrl> files = expand(urls);
    if (files.isEmpty()) {
        return;
    }
    reset(files, {}, files.size() > 1 ? playlistScope(files) : QString());
    play(0);
}

void PlaylistModel::reset(const QList<QUrl> &urls, const QUrl &folder, const QString &sharedScope)
{
    beginResetModel();
    m_urls = urls;
    m_playingIndex = -1;
    endResetModel();
    Q_EMIT countChanged();
    setFolder(folder);
    setSharedScope(sharedScope);
    probeDurations(m_urls);
}

void PlaylistModel::play(int index)
{
    play(index, 0);
}

void PlaylistModel::play(int index, double start)
{
    if (index < 0 || index >= m_urls.size()) {
        return;
    }
    setPlayingIndex(index);
    Q_EMIT playRequested(m_urls.at(index), start);
}

bool PlaylistModel::playNext(bool wrap)
{
    if (m_urls.isEmpty()) {
        return false;
    }
    int next = m_playingIndex + 1;
    if (next >= m_urls.size()) {
        if (!wrap) {
            return false;
        }
        next = 0;
    }
    play(next);
    return true;
}

bool PlaylistModel::playPrevious(bool wrap)
{
    if (m_urls.isEmpty()) {
        return false;
    }
    int previous = m_playingIndex - 1;
    if (previous < 0) {
        if (!wrap) {
            return false;
        }
        previous = int(m_urls.size()) - 1;
    }
    play(previous);
    return true;
}

void PlaylistModel::remove(int index)
{
    if (index < 0 || index >= m_urls.size()) {
        return;
    }
    beginRemoveRows({}, index, index);
    m_urls.removeAt(index);
    endRemoveRows();
    Q_EMIT countChanged();

    // The playing file keeps playing; it just has no entry any more.
    if (index == m_playingIndex) {
        m_playingIndex = -1;
        Q_EMIT playingIndexChanged();
    } else if (index < m_playingIndex) {
        --m_playingIndex;
        Q_EMIT playingIndexChanged();
    }
}

void PlaylistModel::move(int from, int to)
{
    if (from == to || from < 0 || to < 0 || from >= m_urls.size() || to >= m_urls.size()) {
        return;
    }
    // beginMoveRows wants the row the item lands before, counted before the move.
    if (!beginMoveRows({}, from, from, {}, to > from ? to + 1 : to)) {
        return;
    }
    m_urls.move(from, to);
    endMoveRows();

    if (m_playingIndex == from) {
        m_playingIndex = to;
    } else if (from < m_playingIndex && to >= m_playingIndex) {
        --m_playingIndex;
    } else if (from > m_playingIndex && to <= m_playingIndex) {
        ++m_playingIndex;
    } else {
        return;
    }
    Q_EMIT playingIndexChanged();
}

void PlaylistModel::clear()
{
    if (m_urls.isEmpty()) {
        return;
    }
    beginResetModel();
    m_urls.clear();
    m_playingIndex = -1;
    endResetModel();
    Q_EMIT countChanged();
    Q_EMIT playingIndexChanged();
    setFolder({});
    setSharedScope({});
}

QUrl PlaylistModel::urlAt(int index) const
{
    return m_urls.value(index);
}

QList<QUrl> PlaylistModel::urls() const
{
    return m_urls;
}

void PlaylistModel::setPlayingIndex(int index)
{
    if (index == m_playingIndex) {
        return;
    }
    const int previous = m_playingIndex;
    m_playingIndex = index;
    if (previous >= 0 && previous < m_urls.size()) {
        Q_EMIT dataChanged(this->index(previous), this->index(previous), {IsPlayingRole});
    }
    if (index >= 0) {
        Q_EMIT dataChanged(this->index(index), this->index(index), {IsPlayingRole});
    }
    Q_EMIT playingIndexChanged();
}

void PlaylistModel::setFolder(const QUrl &folder)
{
    if (folder == m_folder) {
        return;
    }
    m_folder = folder;
    Q_EMIT folderChanged();
}

void PlaylistModel::setSharedScope(const QString &scope)
{
    if (scope == m_sharedScope) {
        return;
    }
    m_sharedScope = scope;
    Q_EMIT sharedScopeChanged();
}

void PlaylistModel::saveSession(double position, double duration) const
{
    if (m_playingIndex < 0) {
        return;
    }
    int index = m_playingIndex;
    // Closed during the credits: start the next episode, or this file again, next time.
    if (duration > 0 && position >= duration * WatchedRatio) {
        position = 0;
        if (m_folder.isValid() && index + 1 < m_urls.size()) {
            ++index;
        }
    }
    KConfigGroup group = sessionGroup();
    group.writeEntry(u"Folder"_s, m_folder.toString());
    group.writeEntry(u"Url"_s, m_urls.at(index).toString());
    group.writeEntry(u"Position"_s, position);
    group.sync();
}

bool PlaylistModel::restoreSession(bool loadSiblings)
{
    const KConfigGroup group = sessionGroup();
    const QUrl folder(group.readEntry(u"Folder"_s, QString()));
    const QUrl url(group.readEntry(u"Url"_s, QString()));
    double position = group.readEntry(u"Position"_s, 0.0);

    if (folder.isLocalFile()) {
        // Read again, so files added or removed since then show up.
        const QList<QUrl> urls = mediaFilesIn(folder.toLocalFile());
        if (urls.isEmpty()) {
            return false;
        }
        int index = int(urls.indexOf(url));
        if (index < 0) {
            index = 0;
            position = 0;
        }
        reset(urls, folder, folder.toString());
        play(index, position);
        return true;
    }

    if (!url.isValid() || (url.isLocalFile() && !QFileInfo::exists(url.toLocalFile()))) {
        return false;
    }
    openFile(url, loadSiblings, position);
    return true;
}

void PlaylistModel::probeDurations(const QList<QUrl> &urls)
{
    for (const QUrl &url : urls) {
        // Streams are skipped: opening them can take long and costs bandwidth.
        if (!url.isLocalFile() || m_durations.contains(url)) {
            continue;
        }
        m_durations.insert(url, -1);
        QtConcurrent::run(&m_probePool, MediaInfo::probeDuration, url.toLocalFile()).then(this, [this, url](std::optional<double> seconds) {
            if (!seconds) {
                return;
            }
            m_durations.insert(url, *seconds);
            for (int row = 0; row < m_urls.size(); ++row) {
                if (m_urls.at(row) == url) {
                    Q_EMIT dataChanged(index(row), index(row), {DurationRole});
                }
            }
        });
    }
}
