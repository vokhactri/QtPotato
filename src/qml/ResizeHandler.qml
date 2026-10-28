// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// Drag area that reports horizontal movement, for resizing side panels.
Item {
    id: root

    property alias hovered: mouseArea.containsMouse

    signal moved(delta: real)
    signal released()

    MouseArea {
        id: mouseArea

        property real pressX: 0

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.SizeHorCursor
        hoverEnabled: true
        preventStealing: true

        onPressed: mouse => pressX = mouse.x
        onPositionChanged: mouse => {
            if (pressed) {
                root.moved(mouse.x - pressX)
            }
        }
        onReleased: root.released()
    }
}
