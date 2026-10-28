// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

Menu {
    id: root

    required property Actions actions

    title: KI18n.i18nc("@title:menu", "&View")

    MenuItem { action: root.actions.toggleFullscreen }
    MenuItem { action: root.actions.togglePlaylist }
    MenuSeparator {}
    MenuItem { action: root.actions.toggleMenuBar }
    MenuItem { action: root.actions.toggleHeader }
}
