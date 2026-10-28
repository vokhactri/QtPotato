// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

// A label that shows its full text in a tooltip when it is cut off.
Label {
    id: root

    property string toolTipText
    property bool alwaysShowToolTip: false

    ToolTip {
        visible: hoverHandler.hovered && (root.alwaysShowToolTip || root.truncated)
        text: root.toolTipText || root.text
        delay: Kirigami.Units.toolTipDelay
    }

    HoverHandler {
        id: hoverHandler
    }
}
