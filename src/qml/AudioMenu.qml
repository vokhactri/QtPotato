// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

AppMenu {
    id: root
    icon.name: "audio-volume-high"

    required property Actions actions
    required property MpvItem mpv

    title: KI18n.i18nc("@title:menu", "&Audio")

    AudioTracksMenu {
        mpv: root.mpv
        title: KI18n.i18nc("@title:menu", "&Track")
    }
    MenuSeparator {}
    AppMenuItem { action: root.actions.mute }
    AppMenuItem { action: root.actions.volumeUp }
    AppMenuItem { action: root.actions.volumeDown }
    AppMenuItem { action: root.actions.audioCycleUp }
    AppMenuItem { action: root.actions.audioCycleDown }
}
