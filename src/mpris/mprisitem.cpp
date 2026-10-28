// SPDX-FileCopyrightText: 2026 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

#include "mprisitem.h"

#include "mpriscontroller.h"
#include "mpvitem.h"
#include "playlistmodel.h"

#include <QGuiApplication>
#include <QWindow>

#include <cmath>

using namespace Qt::Literals::StringLiterals;

MprisItem::MprisItem(QObject *parent)
    : QObject(parent)
    , m_controller(std::make_unique<MprisController>())
{
    m_controller->setCanQuit(true);
    m_controller->setCanRaise(true);
    m_controller->setHasTrackList(false);
    m_controller->setIdentity(QGuiApplication::applicationDisplayName());
    m_controller->setDesktopEntry(QGuiApplication::desktopFileName());
    m_controller->setSupportedUriSchemes({u"file"_s, u"http"_s, u"https"_s});
    m_controller->setSupportedMimeTypes({u"video/*"_s, u"audio/*"_s});
    m_controller->setMinimumRate(0.1);
    m_controller->setMaximumRate(10.0);
    m_controller->setCanControl(true);
    m_controller->setPlaybackStatus(u"Stopped"_s);

    connect(m_controller.get(), &MprisController::raiseRequested, this, &MprisItem::raiseRequested);
    connect(m_controller.get(), &MprisController::openUriRequested, this, &MprisItem::openUriRequested);
    connect(m_controller.get(), &MprisController::quitRequested, QGuiApplication::instance(), &QGuiApplication::quit);
    connect(m_controller.get(), &MprisController::nextRequested, this, &MprisItem::nextRequested);
    connect(m_controller.get(), &MprisController::previousRequested, this, &MprisItem::previousRequested);
}

MprisItem::~MprisItem() = default;

MpvItem *MprisItem::mpvItem() const
{
    return m_mpv;
}

void MprisItem::setMpvItem(MpvItem *mpv)
{
    if (m_mpv || !mpv) {
        return;
    }
    m_mpv = mpv;
    Q_EMIT mpvItemChanged();

    m_controller->setVolume(mpv->volume() / 100.0);

    connect(m_controller.get(), &MprisController::volumeChangeRequested, mpv, [mpv](double volume) {
        mpv->setVolume(int(std::round(volume * 100.0)));
    });
    connect(m_controller.get(), &MprisController::seekToRequested, mpv, [mpv](qlonglong position) {
        mpv->seek(position / 1'000'000.0);
    });
    connect(m_controller.get(), &MprisController::seekRequested, mpv, [mpv](qlonglong offset) {
        mpv->seekBy(offset / 1'000'000.0);
    });
    connect(m_controller.get(), &MprisController::stopRequested, mpv, &MpvItem::stop);
    connect(m_controller.get(), &MprisController::playpauseRequested, mpv, &MpvItem::togglePause);
    connect(m_controller.get(), &MprisController::playRequested, mpv, [mpv] {
        mpv->setPaused(false);
    });
    connect(m_controller.get(), &MprisController::pauseRequested, mpv, [mpv] {
        mpv->setPaused(true);
    });
    connect(m_controller.get(), &MprisController::rateChangeRequested, mpv, &MpvItem::setSpeed);

    connect(mpv, &MpvItem::volumeChanged, this, [this] {
        m_controller->setVolume(m_mpv->volume() / 100.0);
    });
    connect(mpv, &MpvItem::positionChanged, this, [this] {
        m_controller->setPosition(qlonglong(m_mpv->position() * 1'000'000.0));
    });
    connect(mpv, &MpvItem::pausedChanged, this, &MprisItem::updatePlaybackStatus);
    connect(mpv, &MpvItem::fileLoadedChanged, this, &MprisItem::updatePlaybackStatus);
    connect(mpv, &MpvItem::speedChanged, this, [this] {
        m_controller->setRate(m_mpv->speed());
    });
    connect(mpv, &MpvItem::mediaTitleChanged, this, [this] {
        if (!m_mpv->mediaTitle().isEmpty()) {
            m_controller->setMetadata(u"xesam:title"_s, m_mpv->mediaTitle());
        }
    });
    connect(mpv, &MpvItem::durationChanged, this, [this] {
        if (m_mpv->duration() > 0) {
            m_controller->setMetadata(u"mpris:length"_s, qlonglong(m_mpv->duration() * 1'000'000.0));
        }
    });
    connect(mpv, &MpvItem::currentUrlChanged, this, [this] {
        const bool hasFile = !m_mpv->currentUrl().isEmpty();
        m_controller->setCanPlay(hasFile);
        m_controller->setCanPause(hasFile);
        m_controller->setCanSeek(hasFile);
        const int index = m_playlist ? m_playlist->playingIndex() : 0;
        m_controller->setMetadata(u"mpris:trackid"_s, u"/dev/trivk/qtpotato/track/%1"_s.arg(std::max(0, index)));
        m_controller->setMetadata(u"xesam:url"_s, m_mpv->currentUrl().toString());
        // No artwork for videos, so the task manager shows the live window preview.
        m_controller->setMetadata(u"mpris:artUrl"_s, QString());
    });
}

PlaylistModel *MprisItem::playlist() const
{
    return m_playlist;
}

void MprisItem::setPlaylist(PlaylistModel *playlist)
{
    if (m_playlist || !playlist) {
        return;
    }
    m_playlist = playlist;
    Q_EMIT playlistChanged();
    connect(playlist, &PlaylistModel::countChanged, this, &MprisItem::updateNavigation);
    connect(playlist, &PlaylistModel::playingIndexChanged, this, &MprisItem::updateNavigation);
    updateNavigation();
}

QWindow *MprisItem::window() const
{
    return m_window;
}

void MprisItem::setWindow(QWindow *window)
{
    if (m_window || !window) {
        return;
    }
    m_window = window;
    Q_EMIT windowChanged();

    auto updateFullscreen = [this] {
        const bool fullscreen = m_window->windowStates().testFlag(Qt::WindowFullScreen);
        m_controller->setFullscreen(fullscreen);
        m_controller->setCanSetFullscreen(true);
    };
    updateFullscreen();
    connect(window, &QWindow::windowStateChanged, this, updateFullscreen);
    connect(m_controller.get(), &MprisController::fullscreenChangeRequested, this, [this](bool fullscreen) {
        if (fullscreen) {
            m_window->showFullScreen();
        } else {
            m_window->showNormal();
        }
    });
}

void MprisItem::updatePlaybackStatus()
{
    QString status = u"Stopped"_s;
    if (m_mpv->isFileLoaded()) {
        status = m_mpv->paused() ? u"Paused"_s : u"Playing"_s;
    }
    m_controller->setPlaybackStatus(status);
}

void MprisItem::updateNavigation()
{
    const int count = m_playlist->count();
    m_controller->setCanGoNext(count > 1);
    m_controller->setCanGoPrevious(count > 1);
}
