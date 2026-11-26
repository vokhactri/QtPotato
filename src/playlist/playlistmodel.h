// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QAbstractListModel>
#include <QHash>
#include <QList>
#include <QThreadPool>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

// The files queued for playback. The model only tracks which entry plays; it asks for
// a file to be played through playRequested(), and the player loads it.
class PlaylistModel : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(int count READ count NOTIFY countChanged)
    // -1 when nothing from the list is playing.
    Q_PROPERTY(int playingIndex READ playingIndex NOTIFY playingIndexChanged)
    // The folder the list was opened from with openFolder(), or empty.
    Q_PROPERTY(QUrl folder READ folder NOTIFY folderChanged)
    // Identifies a list opened as a whole (a folder, or several files at once), whose
    // entries share settings such as the translation preset. Empty when the list was
    // opened from a single file: each of its entries then stands alone.
    Q_PROPERTY(QString sharedScope READ sharedScope NOTIFY sharedScopeChanged)

public:
    enum Roles {
        UrlRole = Qt::UserRole + 1,
        NameRole,
        IsPlayingRole,
        // Short name without release tags; see MediaInfo::cleanTitle().
        TitleRole,
        // Length in seconds, or -1 while unknown. Local files are read in the background.
        DurationRole,
    };
    Q_ENUM(Roles)

    explicit PlaylistModel(QObject *parent = nullptr);
    ~PlaylistModel() override;

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    int count() const;
    int playingIndex() const;
    QUrl folder() const;
    QString sharedScope() const;

    // Replaces the list with \a url, plus the other media files in its folder when
    // \a loadSiblings is set, and plays \a url. A folder opens with openFolder().
    Q_INVOKABLE void openFile(const QUrl &url, bool loadSiblings);
    // Replaces the list with the media files in \a folder and plays the first one.
    // Returns false, leaving the list alone, when the folder has none.
    Q_INVOKABLE bool openFolder(const QUrl &folder);
    // Adds files, and the media files inside folders, to the end of the list.
    Q_INVOKABLE void append(const QList<QUrl> &urls);
    // Replaces the list with \a urls (folders expanded) and plays the first one.
    Q_INVOKABLE void replace(const QList<QUrl> &urls);
    Q_INVOKABLE void play(int index);
    // Plays the entry after (or before) the playing one. With \a wrap the end of the
    // list continues at the other end. Returns false when there is nothing to play.
    Q_INVOKABLE bool playNext(bool wrap = false);
    Q_INVOKABLE bool playPrevious(bool wrap = false);
    Q_INVOKABLE void remove(int index);
    Q_INVOKABLE void move(int from, int to);
    Q_INVOKABLE void clear();
    Q_INVOKABLE QUrl urlAt(int index) const;
    Q_INVOKABLE QList<QUrl> urls() const;

    // Media files directly inside \a folder, sorted the way a file manager does
    // ("Episode 2" before "Episode 10").
    static QList<QUrl> mediaFilesIn(const QString &folder);
    static bool isMediaFile(const QString &fileName);

    // Remembers the playing entry, how far it played (\a position of \a duration
    // seconds) and the folder it came from, for restoreSession() at the next start.
    Q_INVOKABLE void saveSession(double position, double duration) const;
    // Opens what saveSession() remembered, as a folder or as a file (see openFile()),
    // and plays it from where it stopped. Returns false when nothing was saved or it is gone.
    Q_INVOKABLE bool restoreSession(bool loadSiblings);

Q_SIGNALS:
    void countChanged();
    void playingIndexChanged();
    void folderChanged();
    void sharedScopeChanged();
    // \a start is the position to start from, in seconds.
    void playRequested(const QUrl &url, double start);

private:
    QList<QUrl> expand(const QList<QUrl> &urls) const;
    void openFile(const QUrl &url, bool loadSiblings, double start);
    void reset(const QList<QUrl> &urls, const QUrl &folder, const QString &sharedScope = {});
    void play(int index, double start);
    void setPlayingIndex(int index);
    void setFolder(const QUrl &folder);
    void setSharedScope(const QString &scope);
    void probeDurations(const QList<QUrl> &urls);

    QList<QUrl> m_urls;
    int m_playingIndex = -1;
    QUrl m_folder;
    QString m_sharedScope;
    // Known lengths in seconds; -1 for files that couldn't be read or are still being read.
    QHash<QUrl, double> m_durations;
    // Declared last so it is destroyed first and waits for running probes.
    QThreadPool m_probePool;
};
