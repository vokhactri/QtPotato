// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

// Info button next to a setting; click it (or hover) to read what the setting does.
ToolButton {
    id: root

    required property string toolTipText

    icon.name: "documentinfo"
    focusPolicy: Qt.NoFocus
    checkable: true

    ToolTip {
        y: root.height
        visible: root.checked || root.hovered
        delay: root.checked ? 0 : Kirigami.Units.toolTipDelay
        timeout: -1
        closePolicy: Popup.NoAutoClose
        contentItem: Label {
            text: root.toolTipText
            wrapMode: Text.WordWrap
            width: Math.min(implicitWidth, Kirigami.Units.gridUnit * 20)
        }
        width: Math.min(contentItem.implicitWidth, Kirigami.Units.gridUnit * 20) + leftPadding + rightPadding
    }
}
