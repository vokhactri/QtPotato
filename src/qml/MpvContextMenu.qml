// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

// Right click menu of the video.
Menu {
    id: root

    required property Actions actions
    required property MpvItem mpv

    MenuItem { action: root.actions.playPause }
    MenuItem { action: root.actions.playNextFile }
    MenuItem { action: root.actions.playPreviousFile }
    Menu {
        title: KI18n.i18nc("@title:menu", "Playback Speed")
        MenuItem { action: root.actions.speedUp }
        MenuItem { action: root.actions.speedDown }
        MenuItem { action: root.actions.speedReset }
    }
    MenuSeparator {}
    MenuItem { action: root.actions.openFile }
    MenuItem { action: root.actions.openUrl }
    MenuSeparator {}
    SubtitleTracksMenu {
        mpv: root.mpv
        isPrimary: true
        title: KI18n.i18nc("@title:menu", "Primary Subtitle")
    }
    SubtitleTracksMenu {
        mpv: root.mpv
        isPrimary: false
        title: KI18n.i18nc("@title:menu", "Secondary Subtitle")
    }
    AudioTracksMenu {
        mpv: root.mpv
        title: KI18n.i18nc("@title:menu", "Audio Track")
    }
    MenuItem { action: root.actions.translateSubtitle }
    MenuSeparator {}
    VideoMenu { actions: root.actions }
    SubtitlesMenu {
        actions: root.actions
        mpv: root.mpv
    }
    AudioMenu {
        actions: root.actions
        mpv: root.mpv
    }
    MenuSeparator {}
    MenuItem { action: root.actions.toggleFullscreen }
    MenuItem { action: root.actions.togglePlaylist }
    MenuItem { action: root.actions.toggleMenuBar }
    MenuItem { action: root.actions.toggleHeader }
    MenuSeparator {}
    MenuItem { action: root.actions.configure }
}
