// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

// Right click menu of the video.
AppMenu {
    id: root

    required property Actions actions
    required property MpvItem mpv

    AppMenuItem { action: root.actions.playPause }
    AppMenuItem { action: root.actions.playNextFile }
    AppMenuItem { action: root.actions.playPreviousFile }
    AppMenu {
        title: KI18n.i18nc("@title:menu", "Playback Speed")
        icon.name: "speedometer"
        AppMenuItem { action: root.actions.speedUp }
        AppMenuItem { action: root.actions.speedDown }
        AppMenuItem { action: root.actions.speedReset }
    }
    MenuSeparator {}
    AppMenuItem { action: root.actions.openFile }
    AppMenuItem { action: root.actions.openFolder }
    AppMenuItem { action: root.actions.openUrl }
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
    AppMenuItem { action: root.actions.translateSubtitle }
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
    AppMenuItem { action: root.actions.toggleFullscreen }
    AppMenuItem { action: root.actions.togglePlaylist }
    AppMenuItem { action: root.actions.toggleMenuBar }
    AppMenuItem { action: root.actions.toggleHeader }
    MenuSeparator {}
    AppMenuItem { action: root.actions.configure }
}
