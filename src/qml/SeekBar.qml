// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.ki18n

// Flat progress bar of Haruna's footer: click or drag to seek, hover for the time,
// chapter marks, right click for the chapter list, wheel to seek.
Slider {
    id: root

    required property MpvItem mpv
    required property Actions actions

    readonly property alias chaptersPopupOpen: chaptersPopup.visible
    readonly property bool showChapterMarkers: root.mpv.chapters.length * 20 < width
    // Playing state before a drag started; playback pauses while dragging.
    property bool pausedBeforeDrag: false

    function formatTime(totalSeconds: real): string {
        const s = Math.max(0, Math.floor(totalSeconds))
        const h = Math.floor(s / 3600)
        const m = String(Math.floor((s % 3600) / 60)).padStart(2, "0")
        const sec = String(s % 60).padStart(2, "0")
        return `${String(h).padStart(2, "0")}:${m}:${sec}`
    }

    function chapterTitleAt(time: real): string {
        let title = ""
        for (const chapter of root.mpv.chapters) {
            if (chapter.time > time) {
                break
            }
            title = chapter.title
        }
        return title
    }

    function timeLabel(time: real): string {
        const chapter = chapterTitleAt(time)
        return chapter ? `${formatTime(time)} - ${chapter}` : formatTime(time)
    }

    from: 0
    to: Math.max(root.mpv.duration, 0)
    enabled: root.mpv.fileLoaded && root.mpv.duration > 0
    focusPolicy: Qt.NoFocus
    leftPadding: 0
    rightPadding: 0

    handle: Item { visible: false }

    background: Rectangle {
        id: progressBarBackground

        color: Kirigami.Theme.alternateBackgroundColor
        scale: root.mirrored ? -1 : 1

        Rectangle {
            width: root.visualPosition * parent.width
            height: parent.height
            color: Kirigami.Theme.highlightColor
        }

        Repeater {
            model: root.showChapterMarkers ? root.mpv.chapters : []
            delegate: Rectangle {
                required property var modelData
                x: modelData.time / root.mpv.duration * progressBarBackground.width
                width: 2
                height: progressBarBackground.height
                color: Kirigami.Theme.textColor
            }
        }

        Rectangle {
            id: timeToolTip

            property real pointerX: 0

            x: Math.max(0, Math.min(parent.width - width, pointerX - width / 2))
            y: -height - Kirigami.Units.largeSpacing
            z: 10
            width: timeLabel.implicitWidth + Kirigami.Units.smallSpacing * 2
            height: timeLabel.implicitHeight + Kirigami.Units.smallSpacing * 2
            visible: (mouseArea.containsMouse || root.pressed) && root.mpv.duration > 0
            color: Kirigami.Theme.backgroundColor
            radius: Kirigami.Units.cornerRadius
            border.width: 1
            border.color: Qt.darker(Kirigami.Theme.backgroundColor, 1.2)

            Label {
                id: timeLabel
                anchors.centerIn: parent
                text: {
                    const time = root.pressed
                        ? root.value
                        : timeToolTip.pointerX / Math.max(1, progressBarBackground.width) * root.to
                    return root.timeLabel(time)
                }
            }
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            // Left button is the slider's own.
            acceptedButtons: Qt.MiddleButton | Qt.RightButton
            onPositionChanged: timeToolTip.pointerX = mouseX
            onClicked: mouse => {
                if (mouse.button === Qt.MiddleButton) {
                    const time = mouseX / width * root.to
                    const next = root.mpv.chapters.findIndex(chapter => chapter.time > time)
                    if (next >= 0) {
                        root.mpv.chapter = next
                    }
                } else if (mouse.button === Qt.RightButton && root.mpv.chapters.length > 0) {
                    chaptersPopup.x = Math.max(0, Math.min(root.width - chaptersPopup.width, mouseX - chaptersPopup.width / 2))
                    chaptersPopup.open()
                }
            }
            onWheel: wheel => {
                if (wheel.angleDelta.y > 0) {
                    root.actions.seekForwardMedium.trigger()
                } else if (wheel.angleDelta.y < 0) {
                    root.actions.seekBackwardMedium.trigger()
                }
            }
        }
    }

    onMoved: root.mpv.seek(value)

    onPressedChanged: {
        if (pressed) {
            pausedBeforeDrag = root.mpv.paused
            root.mpv.paused = true
            timeToolTip.pointerX = root.visualPosition * root.width
        } else {
            root.mpv.paused = pausedBeforeDrag
        }
    }

    // Follow playback, but not while the user drags the bar.
    Binding on value {
        value: root.mpv.position
        when: !root.pressed
        restoreMode: Binding.RestoreNone
    }

    Connections {
        target: root
        enabled: root.pressed
        function onValueChanged() {
            timeToolTip.pointerX = root.visualPosition * root.width
        }
    }

    Popup {
        id: chaptersPopup

        property int itemWidth: Kirigami.Units.gridUnit * 16

        y: -height - root.height
        width: Math.min(itemWidth, Math.max(Kirigami.Units.gridUnit * 40, root.width * 0.8))
        height: Math.min(Kirigami.Units.gridUnit * 20, listView.contentHeight)
        modal: true
        padding: 0

        onOpened: listView.positionViewAtIndex(Math.max(0, root.mpv.chapter), ListView.Beginning)

        ScrollView {
            anchors.fill: parent

            ListView {
                id: listView
                clip: true
                model: root.mpv.chapters
                delegate: RadioDelegate {
                    required property int index
                    required property var modelData
                    width: ListView.view.width
                    text: `${root.formatTime(modelData.time)} - ${modelData.title}`
                    checked: index === root.mpv.chapter
                    onClicked: {
                        chaptersPopup.close()
                        root.mpv.chapter = index
                    }
                    onImplicitWidthChanged: chaptersPopup.itemWidth = Math.max(chaptersPopup.itemWidth, implicitWidth + Kirigami.Units.gridUnit * 2)
                }
            }
        }
    }
}
