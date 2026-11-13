// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

AppMenu {
    id: root
    icon.name: "media-view-subtitles-symbolic"

    required property Actions actions
    required property MpvItem mpv

    title: KI18n.i18nc("@title:menu", "&Subtitles")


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
    MenuSeparator {}
    AppMenuItem { action: root.actions.translateSubtitle }
    AppMenuItem { action: root.actions.translatePlaylist }
    AppMenuItem { action: root.actions.editGlossary }
    AppMenuItem { action: root.actions.cancelTranslation }
    MenuSeparator {}
    AppMenuItem { action: root.actions.addSubtitle }
    MenuSeparator {}
    AppMenuItem { action: root.actions.subtitleBigger }
    AppMenuItem { action: root.actions.subtitleSmaller }
    MenuSeparator {}
    AppMenuItem { action: root.actions.subtitleEarlier }
    AppMenuItem { action: root.actions.subtitleLater }
    AppMenuItem { action: root.actions.subtitleDelayReset }
    MenuSeparator {}
    AppMenuItem { action: root.actions.subtitleToggle }
    AppMenuItem { action: root.actions.subtitleCycleUp }
    AppMenuItem { action: root.actions.subtitleCycleDown }
}
