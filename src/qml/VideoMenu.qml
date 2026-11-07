// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

AppMenu {
    id: root
    icon.name: "video-display"

    required property Actions actions

    title: KI18n.i18nc("@title:menu", "&Video")


    AppMenuItem { action: root.actions.toggleDeinterlacing }
    MenuSeparator {}
    AppMenuItem { action: root.actions.zoomIn }
    AppMenuItem { action: root.actions.zoomOut }
    AppMenuItem { action: root.actions.zoomReset }
    MenuSeparator {}
    AppMenuItem { action: root.actions.screenshot }
    MenuSeparator {}
    AppMenuItem { action: root.actions.rotateClockwise }
    AppMenuItem { action: root.actions.rotateCounterClockwise }
}
