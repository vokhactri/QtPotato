// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.ki18n
import org.kde.kirigami as Kirigami

Kirigami.PromptDialog {
    id: root

    property string lastText: ""
    property string placeholderText: ""
    property string buttonText: ""
    property string errorText: ""
    readonly property bool validUrl: isValidUrl(textField.text.trim())

    signal submitted(text: string)

    function isValidUrl(text: string): bool {
        // Network URLs need both a scheme and a host. Reject whitespace, missing
        // authorities, empty labels, and ports outside the TCP/UDP range.
        const match = /^([a-z][a-z0-9+.-]*):\/\/([^/?#\s]+)(?:[/?#][^\s]*)?$/i.exec(text)
        if (!match) return false
        const authority = match[2].substring(match[2].lastIndexOf("@") + 1)
        const hostPort = /^(\[[0-9a-f:.]+\]|[^:@\[\]]+)(?::([0-9]+))?$/i.exec(authority)
        if (!hostPort || (hostPort[2] !== undefined && (+hostPort[2] < 1 || +hostPort[2] > 65535))) return false
        const host = hostPort[1]
        return host.startsWith("[") || host.split(".").every(label => /^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$/i.test(label))
    }

    function submit() {
        if (!validUrl) {
            errorText = KI18n.i18nc("@info:usagetip", "Enter a URL with a scheme and a host, such as https://example.org/video.mkv.")
            textField.forceActiveFocus()
            return
        }
        submitted(textField.text.trim())
        close()
    }

    title: KI18n.i18nc("@title:window", "Open URL")
    modal: true
    standardButtons: Kirigami.Dialog.Cancel
    customFooterActions: Kirigami.Action {
        text: root.buttonText
        icon.name: "document-open"
        enabled: root.validUrl
        onTriggered: root.submit()
    }

    onOpened: {
        errorText = ""
        textField.text = root.lastText
        textField.forceActiveFocus(Qt.OtherFocusReason)
        textField.selectAll()
    }

    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing
        Layout.fillWidth: true

        Label {
            text: KI18n.i18nc("@label:textbox", "URL:")
            Accessible.ignored: true
        }

        TextField {
            id: textField
            placeholderText: root.placeholderText
            Accessible.name: KI18n.i18nc("@label:textbox", "URL")
            inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase
            Layout.fillWidth: true
            onAccepted: root.submit()
            onTextEdited: root.errorText = ""
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            type: Kirigami.MessageType.Error
            text: root.errorText
            visible: text.length > 0
        }
    }
}
