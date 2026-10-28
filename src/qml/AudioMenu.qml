// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

Menu {
    id: root

    required property Actions actions
    required property MpvItem mpv

    title: KI18n.i18nc("@title:menu", "&Audio")

    AudioTracksMenu {
        mpv: root.mpv
        title: KI18n.i18nc("@title:menu", "&Track")
    }
    MenuSeparator {}
    MenuItem { action: root.actions.mute }
    MenuItem { action: root.actions.volumeUp }
    MenuItem { action: root.actions.volumeDown }
    MenuItem { action: root.actions.audioCycleUp }
    MenuItem { action: root.actions.audioCycleDown }
}
