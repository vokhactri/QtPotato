// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.ki18n
import org.kde.kirigami as Kirigami
import org.kde.kirigami.dialogs as KDialogs

Kirigami.Dialog {
    id: root

    required property var translator

    readonly property real removeButtonWidth: Kirigami.Units.iconSizes.smallMedium + Kirigami.Units.smallSpacing * 2
    readonly property bool hasIncompleteTerms: {
        for (let i = 0; i < glossaryModel.count; ++i) {
            const entry = glossaryModel.get(i)
            if (!entry.source.trim() || !entry.target.trim()) {
                return true
            }
        }
        return false
    }
    property string saveError: ""
    // One inset for the header, content and footer so every edge lines up.
    readonly property real inset: Kirigami.Units.largeSpacing

    title: KI18n.i18nc("@title:window", "Edit Translation Glossary")
    standardButtons: Kirigami.Dialog.NoButton
    width: Math.min(parent.width * 0.9, Kirigami.Units.gridUnit * 38)
    height: Math.min(parent.height - Kirigami.Units.largeSpacing * 2, Kirigami.Units.gridUnit * 30)
    leftPadding: inset
    rightPadding: inset
    topPadding: 0
    bottomPadding: 0

    header: KDialogs.DialogHeader {
        dialog: root
        leftPadding: root.inset
        rightPadding: root.inset
        topPadding: root.inset
        contentItem: KDialogs.DialogHeaderTopContent {
            dialog: root
        }
    }

    function addTerm() {
        glossaryModel.append({
            source: "",
            target: ""
        })
        glossaryList.currentIndex = glossaryModel.count - 1
        Qt.callLater(() => {
            glossaryList.forceLayout()
            glossaryList.positionViewAtIndex(glossaryList.currentIndex, ListView.Contain)
            glossaryList.forceLayout()
            const row = glossaryList.itemAtIndex(glossaryList.currentIndex)
            if (row) {
                row.focusOriginal()
            }
        })
    }

    function saveGlossary() {
        const entries = []
        for (let i = 0; i < glossaryModel.count; ++i) {
            const entry = glossaryModel.get(i)
            entries.push({ source: entry.source, target: entry.target })
        }
        if (!translator.saveGlossary(entries)) {
            saveError = translator.glossaryError || KI18n.i18nc("@info", "Could not save the translation glossary. Check that the storage location is writable.")
            return
        }
        saveError = ""
        root.accept()
    }

    onOpened: {
        saveError = ""
        glossaryModel.clear()
        for (const entry of translator.glossaryEntries) {
            glossaryModel.append(entry)
        }
        glossaryList.positionViewAtBeginning()
    }
    ListModel {
        id: glossaryModel
    }

    // Union's DialogButtonBox adds its own padding on top of the dialog's, so
    // lay the footer out ourselves with the same inset as the header and content.
    footer: Control {
        leftPadding: root.inset
        rightPadding: root.inset
        topPadding: Kirigami.Units.largeSpacing
        bottomPadding: root.inset

        contentItem: RowLayout {
            spacing: Kirigami.Units.smallSpacing

            Item {
                Layout.fillWidth: true
            }

            Button {
                text: KI18n.i18nc("@action:button", "Save")
                icon.name: "document-save"
                enabled: !root.hasIncompleteTerms
                onClicked: root.saveGlossary()
            }

            Button {
                text: KI18n.i18nc("@action:button", "Cancel")
                icon.name: "dialog-cancel"
                onClicked: root.reject()
            }
        }
    }

    Action {
        id: addTermAction
        text: KI18n.i18nc("@action:button", "Add Term")
        icon.name: "list-add"
        onTriggered: root.addTerm()
    }

    contentItem: ScrollView {
        id: contentScroll
        clip: true
        contentWidth: availableWidth
        contentHeight: contentColumn.height
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        // Fill the dialog normally; only scroll as a whole when the window is too
        // short for the list's minimum height.
        ColumnLayout {
            id: contentColumn
            width: contentScroll.availableWidth
            height: Math.max(contentScroll.availableHeight, implicitHeight)
            spacing: Kirigami.Units.largeSpacing

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: root.saveError.length > 0
            type: Kirigami.MessageType.Error
            text: root.saveError
            showCloseButton: true
            actions: Kirigami.Action {
                text: KI18n.i18nc("@action:button", "Retry")
                icon.name: "view-refresh"
                onTriggered: root.saveGlossary()
            }
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: root.hasIncompleteTerms
            type: Kirigami.MessageType.Warning
            text: KI18n.i18nc("@info", "Complete both fields for each term, or remove incomplete rows, before saving.")
            showCloseButton: false
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Label {
                Layout.fillWidth: true
                text: KI18n.i18ncp("@label glossary term count", "%1 term", "%1 terms", glossaryModel.count)
                color: Kirigami.Theme.disabledTextColor
            }

            Button {
                action: addTermAction
            }

            Button {
                text: KI18n.i18nc("@action:button", "Clear All")
                icon.name: "edit-clear-all"
                enabled: glossaryModel.count > 0
                onClicked: glossaryModel.clear()
            }
        }

        RowLayout {
            visible: glossaryModel.count > 0
            Layout.fillWidth: true
            Layout.rightMargin: listScroll.rightPadding
            spacing: Kirigami.Units.smallSpacing

            Label {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                text: KI18n.i18nc("@title:column glossary source term", "Original")
                font: Kirigami.Theme.smallFont
                color: Kirigami.Theme.disabledTextColor
            }

            Label {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                text: KI18n.i18nc("@title:column glossary translated term", "Translation")
                font: Kirigami.Theme.smallFont
                color: Kirigami.Theme.disabledTextColor
            }

            Item {
                Layout.preferredWidth: root.removeButtonWidth
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: Kirigami.Units.gridUnit * 6
            Layout.preferredHeight: Kirigami.Units.gridUnit * 6

            ScrollView {
                id: listScroll
                anchors.fill: parent
                clip: true
                contentWidth: availableWidth
                leftPadding: 0
                topPadding: 0
                bottomPadding: 0
                // Room for the scrollbar plus a gap, so its right edge lines up
                // with the buttons above and below.
                rightPadding: ScrollBar.vertical.visible ? ScrollBar.vertical.width + Kirigami.Units.smallSpacing : 0
                // The style's frame and focus ring would stretch into the margin.
                background: null
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                // The style's scrollbar is wide and draws a separator line; a slim
                // one keeps the right side tidy.
                ScrollBar.vertical: ScrollBar {
                    parent: listScroll
                    policy: ScrollBar.AsNeeded
                    active: true
                    // Union sets each side explicitly, so `padding: 0` alone is not enough.
                    leftPadding: 0
                    rightPadding: 0
                    topPadding: 0
                    bottomPadding: 0
                    leftInset: 0
                    rightInset: 0
                    topInset: 0
                    bottomInset: 0
                    background: null
                    contentItem: Rectangle {
                        implicitWidth: Kirigami.Units.smallSpacing * 1.5
                        radius: width / 2
                        color: Kirigami.Theme.textColor
                        opacity: parent.pressed ? 0.6 : parent.hovered ? 0.45 : 0.25
                    }
                    width: implicitWidth
                    x: listScroll.width - width
                    y: 0
                    height: listScroll.height
                }

                contentItem: ListView {
                    id: glossaryList
                    clip: true
                    spacing: Kirigami.Units.smallSpacing
                    boundsBehavior: Flickable.StopAtBounds
                    model: glossaryModel

                    delegate: RowLayout {
                        id: termRow
                        required property int index
                        required property string source
                        required property string target

                        width: glossaryList.width
                        height: implicitHeight
                        spacing: Kirigami.Units.smallSpacing

                        function focusOriginal() {
                            originalField.forceActiveFocus(Qt.TabFocusReason)
                        }

                        TextField {
                            id: originalField
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.minimumWidth: 0
                            text: termRow.source
                            // Show the start of long terms, not the end.
                            Component.onCompleted: cursorPosition = 0
                            placeholderText: KI18n.i18nc("@info:placeholder glossary source term", "Original term")
                            Accessible.name: KI18n.i18nc("@label:textbox glossary source term", "Original term")
                            onTextEdited: glossaryModel.setProperty(termRow.index, "source", text)
                        }

                        TextField {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.minimumWidth: 0
                            text: termRow.target
                            // Show the start of long terms, not the end.
                            Component.onCompleted: cursorPosition = 0
                            placeholderText: KI18n.i18nc("@info:placeholder glossary translated term", "Translation")
                            Accessible.name: KI18n.i18nc("@label:textbox glossary translated term", "Translation")
                            onTextEdited: glossaryModel.setProperty(termRow.index, "target", text)
                        }

                        Button {
                            Layout.preferredWidth: root.removeButtonWidth
                            Layout.minimumWidth: root.removeButtonWidth
                            Layout.maximumWidth: root.removeButtonWidth
                            Layout.alignment: Qt.AlignVCenter
                            flat: true
                            icon.name: "edit-delete"
                            icon.color: Kirigami.Theme.textColor
                            display: AbstractButton.IconOnly
                            Accessible.name: text
                            text: KI18n.i18nc("@action:button remove glossary term", "Remove")
                            ToolTip.text: text
                            ToolTip.visible: hovered
                            ToolTip.delay: Kirigami.Units.toolTipDelay
                            onClicked: glossaryModel.remove(termRow.index)
                        }
                    }
                }
            }

            Kirigami.PlaceholderMessage {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.largeSpacing * 2
                visible: glossaryModel.count === 0
                text: KI18n.i18nc("@info:placeholder", "No glossary terms yet")
                explanation: KI18n.i18nc("@info:placeholder", "Terms are extracted automatically before translation, or you can add them manually.")
                helpfulAction: addTermAction
            }
        }
    }
    }
}
