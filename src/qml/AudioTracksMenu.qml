// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

// Checkable list of audio tracks.
AppMenu {
    id: root
    icon.name: "audio-x-generic"

    required property MpvItem mpv

    function trackLabel(track: var): string {
        const lang = track.lang ? `[${track.lang}]` : ""
        const description = [track.title, lang, track.codec].filter(part => part && part.length > 0).join(" ")
        return KI18n.i18nc("@item:inmenu audio track number and description", "%1: %2",
                           track.id, description || KI18n.i18nc("@item:inmenu", "Untitled"))
    }

    enabled: mpv.audioTracks.length > 0

    ButtonGroup { id: tracksGroup; exclusive: true }

    Instantiator {
        model: root.mpv.audioTracks
        delegate: AppMenuItem {
            id: trackItem
            required property var modelData
            text: root.trackLabel(modelData)
            checkable: true
            ButtonGroup.group: tracksGroup
            checked: modelData.id === root.mpv.audioId
            onTriggered: {
                root.mpv.audioId = modelData.id
                checked = Qt.binding(() => trackItem.modelData.id === root.mpv.audioId)
            }
        }
        onObjectAdded: (index, object) => root.insertItem(index, object)
        onObjectRemoved: (index, object) => root.removeItem(object)
    }
}
