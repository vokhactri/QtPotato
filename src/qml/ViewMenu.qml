// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

AppMenu {
    id: root
    icon.name: "view-list-details"

    required property Actions actions

    title: KI18n.i18nc("@title:menu", "&View")

    AppMenuItem { action: root.actions.toggleFullscreen }
    AppMenuItem { action: root.actions.togglePlaylist }
    MenuSeparator {}
    AppMenuItem { action: root.actions.toggleMenuBar }
    AppMenuItem { action: root.actions.toggleHeader }
}
