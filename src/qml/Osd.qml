// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

// Short status messages in the top left corner of the video.
Item {
    id: root

    required property int maxWidth

    function message(text: string) {
        if (!text) {
            return
        }
        label.text = text
        label.visible = true
        timer.restart()
    }

    Label {
        id: label

        property int textWidth: Math.ceil(textMetrics.advanceWidth) + padding * 2

        x: Kirigami.Units.largeSpacing
        y: Kirigami.Units.largeSpacing
        width: textWidth > root.maxWidth ? root.maxWidth : undefined
        visible: false
        background: Rectangle {
            color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.8)
            radius: Kirigami.Units.cornerRadius
        }
        padding: Kirigami.Units.largeSpacing
        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.2
        maximumLineCount: 5
        wrapMode: Text.WrapAnywhere

        TextMetrics {
            id: textMetrics
            font: label.font
            text: label.text
        }
    }

    Timer {
        id: timer
        interval: 3000
        onTriggered: label.visible = false
    }
}
