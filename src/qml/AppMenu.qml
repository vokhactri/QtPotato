// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

Menu {
    id: root

    readonly property bool hasCheckables: {
        for (let i = 0; i < count; ++i) {
            const item = itemAt(i)
            if (item && item.checkable) {
                return true
            }
        }
        return false
    }

    // Keep long filenames and translated labels from obscuring parent menus.
    readonly property real maximumWidth: Math.min(Kirigami.Units.gridUnit * 30,
        (root.parent && root.parent.Window.window ? root.parent.Window.window.width : Kirigami.Units.gridUnit * 30))
    width: Math.min(implicitWidth, maximumWidth)

    delegate: AppMenuItem {
        icon.name: subMenu ? subMenu.icon.name : (action ? action.icon.name : "")
        icon.source: subMenu ? subMenu.icon.source : (action ? action.icon.source : "")
    }
}
