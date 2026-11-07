// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import org.kde.ki18n
import QtQuick.Controls
import org.kde.kirigami as Kirigami

// Info button next to a setting; click it (or hover) to read what the setting does.
ToolButton {
    id: root

    // Space activates the focused control before the window's playback action.
    Keys.onShortcutOverride: event => {
        if (event.key === Qt.Key_Space && event.modifiers === Qt.NoModifier) {
            event.accepted = true
        }
    }

    required property string toolTipText

    icon.name: "documentinfo"
    text: KI18n.i18nc("@action:button", "Help")
    display: AbstractButton.IconOnly
    Accessible.name: text
    Accessible.description: toolTipText
    focusPolicy: Qt.StrongFocus
    checkable: true

    ToolTip {
        y: root.height
        visible: root.checked || root.hovered
        delay: root.checked ? 0 : Kirigami.Units.toolTipDelay
        timeout: -1
        closePolicy: Popup.NoAutoClose
        text: root.toolTipText
        x: (root.width - width) / 2
        width: Math.min(implicitWidth, Kirigami.Units.gridUnit * 20, root.Window.window.width - Kirigami.Units.largeSpacing * 2)
    }
}
