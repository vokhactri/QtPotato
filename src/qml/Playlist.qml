// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.ki18n
import org.kde.kirigami as Kirigami

// Resizable panel at the left or right window edge listing the playlist.
Page {
    id: root

    required property PlaylistModel playlist
    required property MpvItem mpv
    required property int mainWindowWidth
    // Translates the subtitles of every entry.
    required property Action translateAction
    property bool fullscreen: false

    readonly property int edge: QtPotatoSettings.playlistPosition === "left" ? Qt.LeftEdge : Qt.RightEdge
    readonly property int buttonSize: Kirigami.Units.iconSizes.smallMedium
    property real customWidth: QtPotatoSettings.playlistWidth

    signal addFilesRequested()

    function limitWidth(width: real): real {
        return Math.min(Math.max(width, Kirigami.Units.gridUnit * 13), mainWindowWidth - Kirigami.Units.gridUnit * 2.5)
    }

    function toggle() {
        state = state === "visible" ? "hidden" : "visible"
    }

    width: limitWidth(customWidth * (fullscreen ? 1.36 : 1))
    padding: 0
    state: "hidden"

    Kirigami.Theme.colorSet: Kirigami.Theme.View
    Kirigami.Theme.inherit: false

    background: Rectangle {
        color: Qt.alpha(Kirigami.Theme.backgroundColor, QtPotatoSettings.playlistOverlayVideo ? 0.6 : 1)
    }

    header: ToolBar {
        Kirigami.Theme.colorSet: Kirigami.Theme.Header

        RowLayout {
            anchors.fill: parent

            Kirigami.Heading {
                level: 4
                text: KI18n.i18ncp("@title playlist header", "Playlist (%1 file)", "Playlist (%1 files)", root.playlist.count)
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
            }

            ToolButton {
                text: KI18n.i18nc("@action:button", "Add…")
                icon.name: "list-add"
                icon.width: root.buttonSize
                icon.height: root.buttonSize
                focusPolicy: Qt.TabFocus
                onClicked: root.addFilesRequested()
            }

            ToolButton {
                action: root.translateAction
                icon.width: root.buttonSize
                icon.height: root.buttonSize
                display: AbstractButton.IconOnly
                focusPolicy: Qt.TabFocus

                ToolTip.text: text
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
            }

            ToolButton {
                text: KI18n.i18nc("@action:button", "Scroll to Playing Item")
                icon.name: "go-jump"
                icon.width: root.buttonSize
                icon.height: root.buttonSize
                display: AbstractButton.IconOnly
                focusPolicy: Qt.TabFocus
                enabled: root.playlist.playingIndex >= 0
                onClicked: playlistView.positionViewAtIndex(root.playlist.playingIndex, ListView.Center)

                ToolTip.text: text
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
            }

            ToolButton {
                text: KI18n.i18nc("@action:button", "Clear Playlist")
                icon.name: "edit-clear-all"
                icon.width: root.buttonSize
                icon.height: root.buttonSize
                display: AbstractButton.IconOnly
                focusPolicy: Qt.TabFocus
                enabled: root.playlist.count > 0
                onClicked: root.playlist.clear()

                ToolTip.text: text
                ToolTip.visible: hovered
                ToolTip.delay: Kirigami.Units.toolTipDelay
            }
        }
    }

    ScrollView {
        anchors.fill: parent

        ListView {
            id: playlistView

            model: root.playlist
            spacing: 1
            clip: true
            reuseItems: true
            currentIndex: root.playlist.playingIndex
            highlightFollowsCurrentItem: false

            delegate: PlaylistItem {
                playlist: root.playlist
                mpv: root.mpv
            }

            Kirigami.PlaceholderMessage {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.gridUnit * 2
                visible: root.playlist.count === 0
                icon.name: "view-media-playlist"
                text: KI18n.i18nc("@info:placeholder", "Playlist is empty")
                explanation: KI18n.i18nc("@info:placeholder", "Drop files on the top of the video to add them")
            }
        }
    }

    // Border with a handle to resize the panel.
    Rectangle {
        id: edgeBorder

        x: root.edge === Qt.RightEdge ? 0 : root.width - width
        y: -root.implicitHeaderHeight
        width: 1
        height: root.height
        color: Kirigami.Theme.backgroundColor

        ResizeHandler {
            id: resizeHandlerTall
            anchors.horizontalCenter: parent.horizontalCenter
            width: Kirigami.Units.smallSpacing * 2
            height: parent.height
            onMoved: delta => root.customWidth = root.limitWidth(root.customWidth + (root.edge === Qt.RightEdge ? -delta : delta))
            onReleased: {
                QtPotatoSettings.playlistWidth = root.customWidth
                QtPotatoSettings.save()
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: Kirigami.Units.smallSpacing
            height: Kirigami.Units.gridUnit * 2.5
            color: resizeHandlerTall.hovered ? Kirigami.Theme.highlightColor : Kirigami.Theme.alternateBackgroundColor
            radius: Kirigami.Units.cornerRadius
            border.width: 1
            border.color: Kirigami.Theme.backgroundColor
        }
    }

    states: [
        State {
            name: "hidden"
            PropertyChanges {
                root.x: root.edge === Qt.RightEdge ? root.mainWindowWidth : -root.width
                root.visible: false
            }
        },
        State {
            name: "visible"
            PropertyChanges {
                root.x: root.edge === Qt.RightEdge ? root.mainWindowWidth - root.width + 1 : 0
                root.visible: true
            }
        }
    ]

    transitions: [
        Transition {
            from: "visible"
            to: "hidden"
            SequentialAnimation {
                NumberAnimation {
                    target: root
                    property: "x"
                    duration: Kirigami.Units.longDuration
                    easing.type: Easing.InQuad
                }
                PropertyAction {
                    target: root
                    property: "visible"
                    value: false
                }
            }
        },
        Transition {
            from: "hidden"
            to: "visible"
            SequentialAnimation {
                PropertyAction {
                    target: root
                    property: "visible"
                    value: true
                }
                NumberAnimation {
                    target: root
                    property: "x"
                    duration: Kirigami.Units.longDuration
                    easing.type: Easing.OutQuad
                }
            }
        }
    ]
}
