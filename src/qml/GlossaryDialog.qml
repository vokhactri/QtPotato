// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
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
    property string searchQuery: ""
    property var episodeNames: []
    property string transferMessage: ""
    property bool transferFailed: false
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
            target: "",
            episode: translator.glossaryEpisode
        })
        searchQuery = ""
        searchField.text = ""
        rebuildFilteredModel()
        for (let i = 0; i < filteredModel.count; ++i) {
            if (filteredModel.get(i).sourceIndex === glossaryModel.count - 1) {
                glossaryList.currentIndex = i
                break
            }
        }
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

    function rebuildFilteredModel() {
        filteredModel.clear()
        const query = searchQuery.trim().toLocaleLowerCase()
        const groups = Object.create(null)
        const order = []
        for (let i = 0; i < glossaryModel.count; ++i) {
            const entry = glossaryModel.get(i)
            if (!query || entry.source.toLocaleLowerCase().includes(query) || entry.target.toLocaleLowerCase().includes(query) || (entry.episode || "").toLocaleLowerCase().includes(query)) {
                const group = entry.episode || ""
                if (!groups[group]) {
                    groups[group] = []
                    order.push(group)
                }
                groups[group].push({ source: entry.source, target: entry.target, sourceIndex: i })
            }
        }
        if (!query) {
            for (const group of root.episodeNames) {
                if (!groups[group]) {
                    groups[group] = []
                    order.push(group)
                }
            }
        }
        for (const group of translator.sortedGlossaryEpisodes(order)) {
            filteredModel.append({ type: "group", group, source: "", target: "", sourceIndex: -1 })
            for (const entry of groups[group]) {
                filteredModel.append({ type: "entry", group, source: entry.source, target: entry.target, sourceIndex: entry.sourceIndex })
            }
        }
    }

    function updateEntry(sourceIndex, field, value) {
        const query = searchQuery.trim().toLocaleLowerCase()
        let filteredIndex = -1
        for (let i = 0; i < filteredModel.count; ++i) {
            if (filteredModel.get(i).sourceIndex === sourceIndex) {
                filteredIndex = i
                break
            }
        }
        const wasMatching = filteredIndex >= 0
        glossaryModel.setProperty(sourceIndex, field, value)
        const entry = glossaryModel.get(sourceIndex)
        const isMatching = !query || entry.source.toLocaleLowerCase().includes(query) || entry.target.toLocaleLowerCase().includes(query) || (entry.episode || "").toLocaleLowerCase().includes(query)
        if (wasMatching && isMatching) {
            filteredModel.setProperty(filteredIndex, field, value)
        } else if (wasMatching !== isMatching) {
            rebuildFilteredModel()
        }
    }

    function draftEntries() {
        const entries = []
        for (let i = 0; i < glossaryModel.count; ++i) {
            const entry = glossaryModel.get(i)
            entries.push({ source: entry.source, target: entry.target, episode: entry.episode })
        }
        return entries
    }

    function saveGlossary() {
        if (!translator.saveGlossary(draftEntries(), episodeNames)) {
            saveError = translator.glossaryError || KI18n.i18nc("@info", "Could not save the translation glossary. Check that the storage location is writable.")
            return
        }
        saveError = ""
        searchQuery = ""
        searchField.text = ""
        root.accept()
    }

    onOpened: {
        saveError = ""
        transferMessage = ""
        transferFailed = false
        episodeNames = translator.glossaryEpisodes.slice()
        searchQuery = ""
        searchField.text = ""
        glossaryModel.clear()
        for (const entry of translator.glossaryEntries) {
            glossaryModel.append(entry)
        }
        rebuildFilteredModel()
        glossaryList.positionViewAtBeginning()
    }

    onClosed: {
        importFileDialog.close()
        exportFileDialog.close()
    }

    FileDialog {
        id: importFileDialog
        objectName: "glossaryImportFileDialog"
        title: KI18n.i18nc("@title:window", "Import Glossary")
        fileMode: FileDialog.OpenFile
        nameFilters: [KI18n.i18nc("@item:inlistbox", "Glossary JSON files (*.json)")]
        onAccepted: {
            const result = root.translator.importGlossaryFile(selectedFile, root.draftEntries(), root.episodeNames)
            root.transferFailed = !result.ok
            if (!result.ok) {
                root.transferMessage = result.error
                return
            }
            glossaryModel.clear()
            for (const entry of result.entries) {
                glossaryModel.append(entry)
            }
            root.episodeNames = result.episodes
            searchField.text = ""
            root.rebuildFilteredModel()
            glossaryList.positionViewAtBeginning()
            root.transferMessage = KI18n.i18nc("@info", "Added %1 terms; skipped %2 duplicates. Click Save to apply.", result.added, result.skipped)
        }
    }

    FileDialog {
        id: exportFileDialog
        objectName: "glossaryExportFileDialog"
        title: KI18n.i18nc("@title:window", "Export Glossary")
        fileMode: FileDialog.SaveFile
        defaultSuffix: "json"
        nameFilters: [KI18n.i18nc("@item:inlistbox", "Glossary JSON files (*.json)")]
        onAccepted: {
            const result = root.translator.exportGlossaryFile(selectedFile, root.draftEntries(), root.episodeNames)
            root.transferFailed = !result.ok
            root.transferMessage = result.ok
                ? KI18n.i18nc("@info", "Glossary exported successfully.")
                : result.error
        }
    }
    ListModel {
        id: glossaryModel
    }

    ListModel {
        id: filteredModel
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

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: root.transferMessage.length > 0
            type: root.transferFailed ? Kirigami.MessageType.Error : Kirigami.MessageType.Positive
            text: root.transferMessage
            showCloseButton: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Label {
                Layout.fillWidth: true
                text: KI18n.i18ncp("@label glossary term count", "%1 term", "%1 terms", glossaryModel.count)
                color: Kirigami.Theme.disabledTextColor
            }

            ToolButton {
                icon.name: "document-import"
                Accessible.name: KI18n.i18nc("@action accessible name", "Import glossary")
                ToolTip.text: KI18n.i18nc("@info:tooltip", "Import glossary")
                ToolTip.visible: hovered
                onClicked: importFileDialog.open()
            }

            ToolButton {
                icon.name: "document-export"
                enabled: !root.hasIncompleteTerms
                Accessible.name: KI18n.i18nc("@action accessible name", "Export glossary")
                ToolTip.text: KI18n.i18nc("@info:tooltip", "Export glossary")
                ToolTip.visible: hovered
                onClicked: exportFileDialog.open()
            }

            Button {
                action: addTermAction
            }

            Button {
                text: KI18n.i18nc("@action:button", "Clear All")
                icon.name: "edit-clear-all"
                enabled: glossaryModel.count > 0
                onClicked: {
                    glossaryModel.clear()
                    episodeNames = []
                    rebuildFilteredModel()
                }
            }
        }

        TextField {
            id: searchField
            Layout.fillWidth: true
            placeholderText: KI18n.i18nc("@info:placeholder glossary search", "Search original or translation…")
            Accessible.name: KI18n.i18nc("@label:textbox glossary search", "Search glossary")
            onTextChanged: {
                root.searchQuery = text
                root.rebuildFilteredModel()
                glossaryList.positionViewAtBeginning()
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
                    model: filteredModel

                    delegate: RowLayout {
                        id: termRow
                        required property int index
                        required property int sourceIndex
                        required property string type
                        required property string group
                        required property string source
                        required property string target

                        width: glossaryList.width
                        height: type === "group" ? groupLabel.implicitHeight + Kirigami.Units.smallSpacing : implicitHeight
                        spacing: Kirigami.Units.smallSpacing

                        Label {
                            id: groupLabel
                            visible: termRow.type === "group"
                            Layout.fillWidth: true
                            text: termRow.group || KI18n.i18nc("@label glossary group", "Unassigned (legacy/import)")
                            font.bold: true
                            elide: Text.ElideMiddle
                            ToolTip.text: text
                            ToolTip.visible: groupHover.hovered
                            HoverHandler { id: groupHover }
                            color: Kirigami.Theme.highlightColor
                            bottomPadding: Kirigami.Units.smallSpacing
                        }

                        function focusOriginal() {
                            originalField.forceActiveFocus(Qt.TabFocusReason)
                        }

                        TextField {
                            id: originalField
                            visible: termRow.type === "entry"
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.minimumWidth: 0
                            text: termRow.source
                            // Show the start of long terms, not the end.
                            Component.onCompleted: cursorPosition = 0
                            placeholderText: KI18n.i18nc("@info:placeholder glossary source term", "Original term")
                            Accessible.name: KI18n.i18nc("@label:textbox glossary source term", "Original term")
                            onTextEdited: root.updateEntry(termRow.sourceIndex, "source", text)
                        }

                        TextField {
                            visible: termRow.type === "entry"
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.minimumWidth: 0
                            text: termRow.target
                            // Show the start of long terms, not the end.
                            Component.onCompleted: cursorPosition = 0
                            placeholderText: KI18n.i18nc("@info:placeholder glossary translated term", "Translation")
                            Accessible.name: KI18n.i18nc("@label:textbox glossary translated term", "Translation")
                            onTextEdited: root.updateEntry(termRow.sourceIndex, "target", text)
                        }

                        Button {
                            visible: termRow.type === "entry"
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
                            onClicked: {
                                glossaryModel.remove(termRow.sourceIndex)
                                root.rebuildFilteredModel()
                            }
                        }
                    }
                }
            }

            Kirigami.PlaceholderMessage {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.largeSpacing * 2
                visible: glossaryModel.count === 0 && filteredModel.count === 0 && !root.searchQuery.trim()
                text: KI18n.i18nc("@info:placeholder", "No glossary terms yet")
                explanation: KI18n.i18nc("@info:placeholder", "Terms are extracted automatically before translation, or you can add them manually.")
                helpfulAction: addTermAction
            }

            Kirigami.PlaceholderMessage {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.largeSpacing * 2
                visible: glossaryModel.count > 0 && filteredModel.count === 0
                text: KI18n.i18nc("@info:placeholder glossary search", "No matching terms")
                explanation: KI18n.i18nc("@info:placeholder glossary search", "Try a different search.")
            }
        }
    }
    }
}
