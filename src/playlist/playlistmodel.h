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

    // Replaces the list with \a url, plus the other media files in its folder when
    // \a loadSiblings is set, and plays \a url.
    Q_INVOKABLE void openFile(const QUrl &url, bool loadSiblings);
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

Q_SIGNALS:
    void countChanged();
    void playingIndexChanged();
    void playRequested(const QUrl &url);

private:
    QList<QUrl> expand(const QList<QUrl> &urls) const;
    void setPlayingIndex(int index);
    void probeDurations(const QList<QUrl> &urls);

    QList<QUrl> m_urls;
    int m_playingIndex = -1;
    // Known lengths in seconds; -1 for files that couldn't be read or are still being read.
    QHash<QUrl, double> m_durations;
    // Declared last so it is destroyed first and waits for running probes.
    QThreadPool m_probePool;
};
