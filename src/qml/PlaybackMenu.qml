// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

AppMenu {
    id: root
    icon.name: "media-playback-start"

    required property Actions actions

    title: KI18n.i18nc("@title:menu", "&Playback")

    AppMenuItem { action: root.actions.playPause }
    AppMenuItem { action: root.actions.stop }
    AppMenuItem { action: root.actions.playNextFile }
    AppMenuItem { action: root.actions.playPreviousFile }
    AppMenuItem { action: root.actions.restart }
    MenuSeparator {}
    AppMenuItem { action: root.actions.speedUp }
    AppMenuItem { action: root.actions.speedDown }
    AppMenuItem { action: root.actions.speedReset }
    MenuSeparator {}
    AppMenu {
        title: KI18n.i18nc("@title:menu", "Seek")
        icon.name: "go-jump"
        AppMenuItem { action: root.actions.seekForwardSmall }
        AppMenuItem { action: root.actions.seekBackwardSmall }
        MenuSeparator {}
        AppMenuItem { action: root.actions.seekForwardMedium }
        AppMenuItem { action: root.actions.seekBackwardMedium }
        MenuSeparator {}
        AppMenuItem { action: root.actions.seekForwardBig }
        AppMenuItem { action: root.actions.seekBackwardBig }
        MenuSeparator {}
        AppMenuItem { action: root.actions.seekNextSubtitle }
        AppMenuItem { action: root.actions.seekPreviousSubtitle }
        MenuSeparator {}
        AppMenuItem { action: root.actions.seekNextChapter }
        AppMenuItem { action: root.actions.seekPreviousChapter }
        MenuSeparator {}
        AppMenuItem { action: root.actions.frameStepForward }
        AppMenuItem { action: root.actions.frameStepBackward }
    }
}
