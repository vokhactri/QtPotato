// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.ki18n
import org.kde.kirigami as Kirigami

// One compact row of the playlist: row number (or playing icon), short title, length and,
// on hover or focus, a remove button.
Item {
    id: root

    required property int index
    required property url url
    required property string name
    required property string title
    required property real duration
    required property bool isPlaying
    required property PlaylistModel playlist
    required property MpvItem mpv
    property real alpha: QtPotatoSettings.playlistOverlayVideo ? 0.6 : 1

    readonly property bool hovered: hoverHandler.hovered
    readonly property bool highlighted: root.isPlaying && !root.hovered
    activeFocusOnTab: true

    function activate() {
        root.playlist.play(root.index)
    }

    function showContextMenu() {
        contextMenu.popup()
    }

    // "1:02:03" or "4:05".
    function formatDuration(seconds: real): string {
        if (seconds < 0) {
            return ""
        }
        const total = Math.round(seconds)
        const hours = Math.floor(total / 3600)
        const minutes = Math.floor(total / 60) % 60
        const secs = String(total % 60).padStart(2, "0")
        return hours > 0 ? `${hours}:${String(minutes).padStart(2, "0")}:${secs}` : `${minutes}:${secs}`
    }

    Keys.onReturnPressed: root.activate()
    Keys.onEnterPressed: root.activate()
    Keys.onMenuPressed: root.showContextMenu()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier)) {
            root.showContextMenu()
            event.accepted = true
        }
    }

    implicitWidth: ListView.view.width
    implicitHeight: titleLabel.implicitHeight + Kirigami.Units.smallSpacing * 2

    HoverHandler {
        id: hoverHandler
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton
        onTapped: root.forceActiveFocus(Qt.MouseFocusReason)
        onDoubleTapped: root.playlist.play(root.index)
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: contextMenu.popup()
    }

    Rectangle {
        anchors.fill: parent
        Kirigami.Theme.colorSet: Kirigami.Theme.View
        color: {
            if (root.highlighted) {
                return Qt.alpha(Kirigami.Theme.highlightColor, root.alpha)
            }
            if (root.hovered) {
                return Qt.alpha(Kirigami.Theme.hoverColor, root.alpha)
            }
            return Qt.alpha(Kirigami.Theme.backgroundColor, root.alpha)
        }

        border.width: root.activeFocus ? 2 : 0
        border.color: Kirigami.Theme.focusColor

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Kirigami.Units.largeSpacing
            anchors.rightMargin: removeButton.visible ? Kirigami.Units.smallSpacing : Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.largeSpacing

            // Same width on every row, so the titles line up.
            Item {
                Layout.fillHeight: true
                Layout.preferredWidth: Math.max(QtPotatoSettings.playlistShowRowNumber ? rowNumberMetrics.width : 0,
                                                Kirigami.Units.iconSizes.small)

                Label {
                    anchors.centerIn: parent
                    text: root.index + 1
                    visible: QtPotatoSettings.playlistShowRowNumber && !root.isPlaying
                    color: Kirigami.Theme.disabledTextColor
                    font: Kirigami.Theme.smallFont
                }

                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: Kirigami.Units.iconSizes.small
                    height: Kirigami.Units.iconSizes.small
                    source: "media-playback-start"
                    color: root.highlighted ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                    visible: root.isPlaying
                }

                TextMetrics {
                    id: rowNumberMetrics
                    font: Kirigami.Theme.smallFont
                    text: String(root.playlist.count).replace(/./g, "0")
                }
            }

            LabelWithTooltip {
                id: titleLabel
                text: root.title
                toolTipText: root.name
                alwaysShowToolTip: root.title !== root.name
                color: root.highlighted ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                elide: Text.ElideRight
                maximumLineCount: 1
                verticalAlignment: Qt.AlignVCenter
                Layout.fillWidth: true
            }

            Label {
                text: root.formatDuration(root.duration)
                visible: text !== ""
                color: root.highlighted ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.disabledTextColor
                font: Kirigami.Theme.smallFont
            }

            ToolButton {
                id: removeButton
                text: KI18n.i18nc("@action:button remove playlist item", "Remove")
                icon.name: "list-remove"
                icon.width: Kirigami.Units.iconSizes.small
                icon.height: Kirigami.Units.iconSizes.small
                display: AbstractButton.IconOnly
                focusPolicy: Qt.TabFocus
                visible: root.hovered || root.activeFocus || activeFocus
                padding: 0
                Accessible.name: text
                ToolTip.text: text
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
                Layout.fillHeight: true
                Layout.preferredWidth: height
                onClicked: root.playlist.remove(root.index)
            }
        }
    }

    AppMenu {
        id: contextMenu

        AppMenuItem {
            text: KI18n.i18nc("@action:inmenu", "Play")
            icon.name: "media-playback-start"
            onTriggered: root.playlist.play(root.index)
        }
        AppMenuItem {
            text: KI18n.i18nc("@action:inmenu", "Open Containing Folder")
            icon.name: "folder-open"
            enabled: root.url.toString().startsWith("file://")
            onTriggered: {
                const path = root.url.toString()
                Qt.openUrlExternally(path.substring(0, path.lastIndexOf("/")))
            }
        }
        MenuSeparator {}
        AppMenuItem {
            text: KI18n.i18nc("@action:inmenu", "Move Up")
            icon.name: "go-up"
            enabled: root.index > 0
            onTriggered: root.playlist.move(root.index, root.index - 1)
        }
        AppMenuItem {
            text: KI18n.i18nc("@action:inmenu", "Move Down")
            icon.name: "go-down"
            enabled: root.index < root.playlist.count - 1
            onTriggered: root.playlist.move(root.index, root.index + 1)
        }
        AppMenuItem {
            text: KI18n.i18nc("@action:inmenu", "Remove from Playlist")
            icon.name: "list-remove"
            onTriggered: root.playlist.remove(root.index)
        }
    }
}
