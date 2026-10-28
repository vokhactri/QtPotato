// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Single-line text popup, used for Open URL.
Popup {
    id: root

    property string lastText: ""
    property string placeholderText: ""
    property string buttonText: ""

    signal submitted(text: string)

    modal: true

    onOpened: {
        textField.text = root.lastText
        textField.forceActiveFocus(Qt.MouseFocusReason)
        textField.selectAll()
    }

    contentItem: RowLayout {
        TextField {
            id: textField
            placeholderText: root.placeholderText
            inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.largeSpacing
            onAccepted: submitButton.clicked()
            Keys.onEscapePressed: root.close()
        }

        Button {
            id: submitButton
            text: root.buttonText
            enabled: textField.text.trim().length > 0
            Layout.rightMargin: Kirigami.Units.largeSpacing
            onClicked: {
                root.submitted(textField.text.trim())
                root.close()
            }
        }
    }
}
