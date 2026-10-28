// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

MenuBar {
    id: root

    required property Actions actions
    required property MpvItem mpv

    hoverEnabled: true
    Kirigami.Theme.colorSet: Kirigami.Theme.Header

    FileMenu { actions: root.actions }
    ViewMenu { actions: root.actions }
    PlaybackMenu { actions: root.actions }
    VideoMenu { actions: root.actions }
    SubtitlesMenu {
        actions: root.actions
        mpv: root.mpv
    }
    AudioMenu {
        actions: root.actions
        mpv: root.mpv
    }
    SettingsMenu { actions: root.actions }
    HelpMenu { actions: root.actions }
}
