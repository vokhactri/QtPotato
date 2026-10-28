// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

Menu {
    id: root

    required property Actions actions

    title: KI18n.i18nc("@title:menu", "&Settings")

    MenuItem {
        text: KI18n.i18nc("@action:inmenu", "General")
        onTriggered: root.actions.settingsRequested("general")
    }
    MenuItem {
        text: KI18n.i18nc("@action:inmenu", "Playback")
        onTriggered: root.actions.settingsRequested("playback")
    }
    MenuItem {
        text: KI18n.i18nc("@action:inmenu", "Subtitles")
        onTriggered: root.actions.settingsRequested("subtitles")
    }
    MenuItem {
        text: KI18n.i18nc("@action:inmenu", "Translation")
        onTriggered: root.actions.settingsRequested("translation")
    }
    MenuItem {
        text: KI18n.i18nc("@action:inmenu", "Playlist")
        onTriggered: root.actions.settingsRequested("playlist")
    }
    MenuItem {
        text: KI18n.i18nc("@action:inmenu", "About")
        onTriggered: root.actions.settingsRequested("about")
    }
}
