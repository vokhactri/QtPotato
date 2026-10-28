// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

Menu {
    id: root

    required property Actions actions

    title: KI18n.i18nc("@title:menu", "&Video")

    MenuItem { action: root.actions.toggleDeinterlacing }
    MenuItem { action: root.actions.zoomIn }
    MenuItem { action: root.actions.zoomOut }
    MenuItem { action: root.actions.zoomReset }
    MenuItem { action: root.actions.screenshot }
    MenuItem { action: root.actions.rotateClockwise }
    MenuItem { action: root.actions.rotateCounterClockwise }
}
