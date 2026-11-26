// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

#include "playlistmodel.h"

#include <KSharedConfig>

#include <QFile>
#include <QProcess>
#include <QSignalSpy>
#include <QStandardPaths>
#include <QTemporaryDir>
#include <QTest>

using namespace Qt::Literals::StringLiterals;

class PlaylistModelTest : public QObject
{
    Q_OBJECT

private:
    static void touch(const QTemporaryDir &dir, const QString &name)
    {
        QFile file(dir.filePath(name));
        QVERIFY(file.open(QIODevice::WriteOnly));
    }

    static QStringList names(const PlaylistModel &model)
    {
        QStringList result;
        for (int i = 0; i < model.rowCount(); ++i) {
            result.append(model.data(model.index(i), PlaylistModel::NameRole).toString());
        }
        return result;
    }

private Q_SLOTS:
    void initTestCase()
    {
        // The C locale's collation is case-sensitive, so the sort order would depend on $LANG.
        QLocale::setDefault(QLocale(QLocale::English, QLocale::UnitedStates));
        // Keep the saved session out of the user's state file.
        QStandardPaths::setTestModeEnabled(true);
    }

    void init()
    {
        KSharedConfig::openStateConfig()->deleteGroup(u"LastSession"_s);
    }

    void sortsEpisodesNaturallyAndSkipsOtherFiles()
    {
        QTemporaryDir dir;
        for (const QString &name : {u"Show - 10.mkv"_s, u"show - 2.mkv"_s, u"Show - 1.mkv"_s, u"notes.txt"_s, u"Show - 1.srt"_s, u"theme.mp3"_s}) {
            touch(dir, name);
        }

        const QList<QUrl> urls = PlaylistModel::mediaFilesIn(dir.path());
        QStringList fileNames;
        for (const QUrl &url : urls) {
            fileNames.append(url.fileName());
        }
        QCOMPARE(fileNames, (QStringList{u"Show - 1.mkv"_s, u"show - 2.mkv"_s, u"Show - 10.mkv"_s, u"theme.mp3"_s}));
    }

    void openFileLoadsSiblingsAndPlaysTheFile()
    {
        QTemporaryDir dir;
        for (const QString &name : {u"Ep 1.mkv"_s, u"Ep 2.mkv"_s, u"Ep 3.mkv"_s}) {
            touch(dir, name);
        }

        PlaylistModel model;
        QSignalSpy played(&model, &PlaylistModel::playRequested);
        const QUrl second = QUrl::fromLocalFile(dir.filePath(u"Ep 2.mkv"_s));
        model.openFile(second, true);

        QCOMPARE(names(model), (QStringList{u"Ep 1.mkv"_s, u"Ep 2.mkv"_s, u"Ep 3.mkv"_s}));
        QCOMPARE(model.playingIndex(), 1);
        QCOMPARE(played.count(), 1);
        QCOMPARE(played.first().first().toUrl(), second);

        model.openFile(second, false);
        QCOMPARE(names(model), (QStringList{u"Ep 2.mkv"_s}));
    }

    void openFolderPlaysTheFirstVideoAndRemembersTheFolder()
    {
        QTemporaryDir dir;
        touch(dir, u"Ep 2.mkv"_s);
        touch(dir, u"Ep 1.mkv"_s);
        touch(dir, u"notes.txt"_s);

        PlaylistModel model;
        QSignalSpy played(&model, &PlaylistModel::playRequested);
        // A trailing slash names the same folder.
        QVERIFY(model.openFolder(QUrl::fromLocalFile(dir.path() + u'/')));
        QCOMPARE(names(model), (QStringList{u"Ep 1.mkv"_s, u"Ep 2.mkv"_s}));
        QCOMPARE(model.folder(), QUrl::fromLocalFile(dir.path()));
        QCOMPARE(played.count(), 1);
        QCOMPARE(played.first().first().toUrl().fileName(), u"Ep 1.mkv"_s);

        // A folder given to openFile opens the same way, even without siblings.
        model.clear();
        QCOMPARE(model.folder(), QUrl());
        model.openFile(QUrl::fromLocalFile(dir.path()), false);
        QCOMPARE(model.folder(), QUrl::fromLocalFile(dir.path()));
        QCOMPARE(model.count(), 2);

        model.openFile(QUrl::fromLocalFile(dir.filePath(u"Ep 2.mkv"_s)), true);
        QCOMPARE(model.folder(), QUrl());

        QTemporaryDir empty;
        QVERIFY(!model.openFolder(QUrl::fromLocalFile(empty.path())));
        QCOMPARE(model.count(), 2);
    }

    void sharedScopeCoversFoldersAndPlaylistsButNotSingleFiles()
    {
        QTemporaryDir dir;
        touch(dir, u"Ep 1.mkv"_s);
        touch(dir, u"Ep 2.mkv"_s);
        const QUrl first = QUrl::fromLocalFile(dir.filePath(u"Ep 1.mkv"_s));
        const QUrl second = QUrl::fromLocalFile(dir.filePath(u"Ep 2.mkv"_s));

        PlaylistModel model;
        QSignalSpy changed(&model, &PlaylistModel::sharedScopeChanged);
        QVERIFY(model.openFolder(QUrl::fromLocalFile(dir.path())));
        QCOMPARE(model.sharedScope(), QUrl::fromLocalFile(dir.path()).toString());
        // Switching episodes stays in the folder.
        model.play(1);
        QCOMPARE(model.sharedScope(), QUrl::fromLocalFile(dir.path()).toString());

        // A file opened on its own stands alone, even with its siblings listed.
        model.openFile(second, true);
        QCOMPARE(model.count(), 2);
        QVERIFY(model.sharedScope().isEmpty());

        // Several files at once are a playlist; the same files give the same scope.
        model.replace({first, second});
        const QString playlist = model.sharedScope();
        QVERIFY(playlist.startsWith(u"playlist:"_s));
        model.replace({first});
        QVERIFY(model.sharedScope().isEmpty());
        model.replace({first, second});
        QCOMPARE(model.sharedScope(), playlist);

        model.clear();
        QVERIFY(model.sharedScope().isEmpty());
        QCOMPARE(changed.count(), 6);
    }

    void restoresAFolderAtTheVideoAndPosition()
    {
        QTemporaryDir dir;
        for (const QString &name : {u"Ep 1.mkv"_s, u"Ep 2.mkv"_s, u"Ep 3.mkv"_s}) {
            touch(dir, name);
        }
        {
            PlaylistModel model;
            model.openFolder(QUrl::fromLocalFile(dir.path()));
            model.play(1);
            model.saveSession(42.5, 1500);
        }
        touch(dir, u"Ep 0.mkv"_s);

        PlaylistModel model;
        QSignalSpy played(&model, &PlaylistModel::playRequested);
        QVERIFY(model.restoreSession(true));
        QCOMPARE(model.folder(), QUrl::fromLocalFile(dir.path()));
        // The folder is read again.
        QCOMPARE(names(model), (QStringList{u"Ep 0.mkv"_s, u"Ep 1.mkv"_s, u"Ep 2.mkv"_s, u"Ep 3.mkv"_s}));
        QCOMPARE(model.playingIndex(), 2);
        QCOMPARE(played.count(), 1);
        QCOMPARE(played.first().at(0).toUrl().fileName(), u"Ep 2.mkv"_s);
        QCOMPARE(played.first().at(1).toDouble(), 42.5);

        // The video is gone: start the folder from the top.
        QVERIFY(QFile::remove(dir.filePath(u"Ep 2.mkv"_s)));
        played.clear();
        QVERIFY(model.restoreSession(true));
        QCOMPARE(played.first().at(0).toUrl().fileName(), u"Ep 0.mkv"_s);
        QCOMPARE(played.first().at(1).toDouble(), 0.0);
    }

    void closingDuringTheCreditsResumesAtTheNextEpisode()
    {
        QTemporaryDir dir;
        touch(dir, u"Ep 1.mkv"_s);
        touch(dir, u"Ep 2.mkv"_s);

        PlaylistModel model;
        QSignalSpy played(&model, &PlaylistModel::playRequested);
        model.openFolder(QUrl::fromLocalFile(dir.path()));
        model.saveSession(1450, 1500);
        played.clear();
        QVERIFY(model.restoreSession(true));
        QCOMPARE(played.first().at(0).toUrl().fileName(), u"Ep 2.mkv"_s);
        QCOMPARE(played.first().at(1).toDouble(), 0.0);

        // A single file starts over.
        model.openFile(QUrl::fromLocalFile(dir.filePath(u"Ep 1.mkv"_s)), true);
        model.saveSession(1450, 1500);
        played.clear();
        QVERIFY(model.restoreSession(true));
        QCOMPARE(played.first().at(0).toUrl().fileName(), u"Ep 1.mkv"_s);
        QCOMPARE(played.first().at(1).toDouble(), 0.0);
    }

    void restoresASingleFileWithItsSiblings()
    {
        QTemporaryDir dir;
        touch(dir, u"Ep 1.mkv"_s);
        touch(dir, u"Ep 2.mkv"_s);
        const QUrl second = QUrl::fromLocalFile(dir.filePath(u"Ep 2.mkv"_s));

        PlaylistModel model;
        QVERIFY(!model.restoreSession(true));
        model.openFile(second, false);
        model.saveSession(10, 1500);

        QSignalSpy played(&model, &PlaylistModel::playRequested);
        QVERIFY(model.restoreSession(true));
        QCOMPARE(model.folder(), QUrl());
        QCOMPARE(model.count(), 2);
        QCOMPARE(played.first().at(0).toUrl(), second);
        QCOMPARE(played.first().at(1).toDouble(), 10.0);

        QVERIFY(QFile::remove(second.toLocalFile()));
        QVERIFY(!model.restoreSession(true));
    }

    void nextAndPreviousStopAtTheEndsUnlessWrapping()
    {
        PlaylistModel model;
        model.append({QUrl(u"https://example.com/a"_s), QUrl(u"https://example.com/b"_s)});
        model.play(1);

        QVERIFY(!model.playNext());
        QCOMPARE(model.playingIndex(), 1);
        QVERIFY(model.playNext(true));
        QCOMPARE(model.playingIndex(), 0);
        QVERIFY(!model.playPrevious());
        QVERIFY(model.playPrevious(true));
        QCOMPARE(model.playingIndex(), 1);
    }

    void playingIndexFollowsRemoveAndMove()
    {
        PlaylistModel model;
        model.append({QUrl(u"https://example.com/a"_s), QUrl(u"https://example.com/b"_s), QUrl(u"https://example.com/c"_s)});
        model.play(1);

        model.move(1, 2);
        QCOMPARE(model.playingIndex(), 2);
        model.move(0, 2);
        QCOMPARE(model.playingIndex(), 1);
        model.remove(0);
        QCOMPARE(model.playingIndex(), 0);
        model.remove(0);
        QCOMPARE(model.playingIndex(), -1);
        QCOMPARE(model.count(), 1);
    }

    void titleAndDurationRoles()
    {
        const QString ffmpeg = QStandardPaths::findExecutable(u"ffmpeg"_s);
        if (ffmpeg.isEmpty()) {
            QSKIP("ffmpeg is needed to make a sample file");
        }
        QTemporaryDir dir;
        const QString path = dir.filePath(u"Show.S01E02.The.Tone.1080p.WEB.mka"_s);
        QProcess process;
        process.start(ffmpeg, {u"-v"_s, u"error"_s, u"-f"_s, u"lavfi"_s, u"-i"_s, u"sine=duration=2"_s, path});
        QVERIFY(process.waitForFinished());
        QCOMPARE(process.exitCode(), 0);

        PlaylistModel model;
        QSignalSpy changed(&model, &QAbstractItemModel::dataChanged);
        model.append({QUrl::fromLocalFile(path), QUrl(u"https://example.com/a"_s)});
        QCOMPARE(model.data(model.index(0), PlaylistModel::TitleRole).toString(), u"S01E02 · The Tone"_s);
        QCOMPARE(model.data(model.index(1), PlaylistModel::TitleRole).toString(), u"https://example.com/a"_s);
        QCOMPARE(model.data(model.index(1), PlaylistModel::DurationRole).toDouble(), -1.0);

        QTRY_COMPARE(changed.count(), 1);
        QCOMPARE(changed.first().at(2).value<QList<int>>(), QList<int>{PlaylistModel::DurationRole});
        QVERIFY(qAbs(model.data(model.index(0), PlaylistModel::DurationRole).toDouble() - 2) < 0.1);
    }
};

QTEST_GUILESS_MAIN(PlaylistModelTest)

#include "playlistmodeltest.moc"
