// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

Menu {
    id: root

    required property Actions actions

    title: KI18n.i18nc("@title:menu", "&Playback")

    MenuItem { action: root.actions.playPause }
    MenuItem { action: root.actions.stop }
    MenuItem { action: root.actions.playNextFile }
    MenuItem { action: root.actions.playPreviousFile }
    MenuItem { action: root.actions.restart }
    MenuSeparator {}
    MenuItem { action: root.actions.speedUp }
    MenuItem { action: root.actions.speedDown }
    MenuItem { action: root.actions.speedReset }
    MenuSeparator {}
    Menu {
        title: KI18n.i18nc("@title:menu", "Seek")
        MenuItem { action: root.actions.seekForwardSmall }
        MenuItem { action: root.actions.seekBackwardSmall }
        MenuSeparator {}
        MenuItem { action: root.actions.seekForwardMedium }
        MenuItem { action: root.actions.seekBackwardMedium }
        MenuSeparator {}
        MenuItem { action: root.actions.seekForwardBig }
        MenuItem { action: root.actions.seekBackwardBig }
        MenuSeparator {}
        MenuItem { action: root.actions.seekNextSubtitle }
        MenuItem { action: root.actions.seekPreviousSubtitle }
        MenuSeparator {}
        MenuItem { action: root.actions.seekNextChapter }
        MenuItem { action: root.actions.seekPreviousChapter }
        MenuSeparator {}
        MenuItem { action: root.actions.frameStepForward }
        MenuItem { action: root.actions.frameStepBackward }
    }
}
