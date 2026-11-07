// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

AppMenu {
    id: root
    icon.name: "settings-configure"

    required property Actions actions

    title: KI18n.i18nc("@title:menu", "&Settings")

    AppMenuItem {
        text: KI18n.i18nc("@action:inmenu", "General…")
        icon.name: "configure"
        onTriggered: root.actions.settingsRequested("general")
    }
    AppMenuItem {
        text: KI18n.i18nc("@action:inmenu", "Playback…")
        icon.name: "preferences-media-playback-amarok"
        onTriggered: root.actions.settingsRequested("playback")
    }
    AppMenuItem {
        text: KI18n.i18nc("@action:inmenu", "Subtitles…")
        icon.name: "preferences-desktop-font"
        onTriggered: root.actions.settingsRequested("subtitles")
    }
    AppMenuItem {
        text: KI18n.i18nc("@action:inmenu", "Translation…")
        icon.name: "translate"
        onTriggered: root.actions.settingsRequested("translation")
    }
    AppMenuItem {
        text: KI18n.i18nc("@action:inmenu", "Playlist…")
        icon.name: "view-media-playlist"
        onTriggered: root.actions.settingsRequested("playlist")
    }
}
