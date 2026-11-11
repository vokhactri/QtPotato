// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.ki18n
import org.kde.kirigami as Kirigami

// Playback controls below the video. In the "floating" style, and in full screen, they
// sit over the video and show up when the pointer moves near the bottom.
Item {
    id: root

    // Space activates the focused control before the window's playback action. The
    // controls take focus only from Tab, so a click leaves Space for playback.
    Keys.onShortcutOverride: event => {
        if (event.key === Qt.Key_Space && event.modifiers === Qt.NoModifier) {
            event.accepted = true
        }
    }

    required property Actions actions
    required property MpvVideo mpv
    property bool fullscreen: false
    // The window's header and menu bar are hidden, so the footer offers their menu.
    property bool showMenuButton: false

    readonly property bool isFloating: QtPotatoSettings.footerStyle === "floating"
    // Takes space below the video (instead of covering it).
    readonly property bool isDocked: !isFloating && !fullscreen
    readonly property bool isSmallSize: width < Kirigami.Units.gridUnit * 30
    readonly property int buttonSize: isSmallSize ? Kirigami.Units.iconSizes.small : Kirigami.Units.iconSizes.smallMedium
    readonly property bool busy: footer.hovered || hamburgerMenu.isOpen || seekBar.chaptersPopupOpen || seekBar.pressed || controlHasFocus
    readonly property bool controlHasFocus: {
        let item = root.Window.window?.activeFocusItem
        while (item) {
            if (item === footer) return true
            item = item.parent
        }
        return false
    }
    property bool shown: true

    implicitHeight: isFloating
                    ? footer.height + Kirigami.Units.largeSpacing * (isSmallSize ? 1 : 2)
                    : footer.height

    function formatTime(totalSeconds: real): string {
        return seekBar.formatTime(totalSeconds)
    }

    // Called when the pointer moves over the video.
    function pointerMoved(y: real) {
        if (root.isDocked) {
            return
        }
        const nearBottom = y > root.mpv.height - footer.height * 2
        if (root.isFloating) {
            // Every movement reveals the floating footer for a moment; it stays while
            // the pointer is near it.
            root.shown = true
            if (nearBottom) {
                hideTimer.stop()
            } else {
                hideTimer.restart()
            }
            return
        }
        // Docked style in full screen: only near the bottom edge.
        root.shown = nearBottom || root.busy
    }

    function pointerLeft() {
        if (!root.isDocked) {
            hideTimer.restart()
        }
    }

    onIsDockedChanged: {
        hideTimer.stop()
        shown = isDocked || !mpv.fileLoaded
    }

    Connections {
        target: root.mpv
        function onFileLoadedChanged() {
            if (!root.mpv.fileLoaded) {
                root.shown = true
            }
        }
    }

    Timer {
        id: hideTimer
        interval: 1000
        onTriggered: {
            if (root.isDocked || root.busy || !root.mpv.fileLoaded) {
                return
            }
            root.shown = false
        }
    }

    ToolBar {
        id: footer

        x: (root.width - width) / 2
        width: root.isFloating
               ? Math.min(root.width - Kirigami.Units.largeSpacing * (root.isSmallSize ? 2 : 4), Kirigami.Units.gridUnit * 50)
               : root.width
        state: root.shown ? "visible" : "hidden"
        padding: Kirigami.Units.smallSpacing
        position: ToolBar.Footer
        hoverEnabled: true

        background: Rectangle {
            color: Qt.alpha(Kirigami.Theme.backgroundColor, root.isDocked ? 1.0 : 0.8)
            radius: root.isFloating ? Kirigami.Units.cornerRadius : 0
        }

        onHoveredChanged: {
            if (!hovered) {
                root.pointerLeft()
            }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: Kirigami.Units.smallSpacing

            RowLayout {
                spacing: Kirigami.Units.mediumSpacing

                HamburgerMenu {
                    id: hamburgerMenu
                    actions: root.actions
                    mpv: root.mpv
                    inFooter: true
                    focusPolicy: Qt.TabFocus
                    visible: root.showMenuButton
                    icon.width: root.buttonSize
                    icon.height: root.buttonSize
                }

                ToolButton {
                    id: playPauseButton
                    action: root.actions.playPause
                    display: AbstractButton.IconOnly
                    icon.width: root.buttonSize
                    icon.height: root.buttonSize
                    focusPolicy: Qt.TabFocus

                    ToolTip.text: root.mpv.paused ? KI18n.i18nc("@info:tooltip", "Start playback") : KI18n.i18nc("@info:tooltip", "Pause playback")
                    ToolTip.visible: hovered
                    ToolTip.delay: Kirigami.Units.toolTipDelay
                }

                ToolButton {
                    action: root.actions.playPreviousFile
                    icon.name: footer.LayoutMirroring.enabled ? "media-skip-forward" : "media-skip-backward"
                    icon.width: root.buttonSize
                    icon.height: root.buttonSize
                    display: AbstractButton.IconOnly
                    focusPolicy: Qt.TabFocus

                    ToolTip.text: KI18n.i18nc("@info:tooltip", "Play previous file")
                    ToolTip.visible: hovered
                    ToolTip.delay: Kirigami.Units.toolTipDelay
                }

                ToolButton {
                    action: root.actions.playNextFile
                    icon.name: footer.LayoutMirroring.enabled ? "media-skip-backward" : "media-skip-forward"
                    icon.width: root.buttonSize
                    icon.height: root.buttonSize
                    display: AbstractButton.IconOnly
                    focusPolicy: Qt.TabFocus

                    ToolTip.text: KI18n.i18nc("@info:tooltip", "Play next file")
                    ToolTip.visible: hovered
                    ToolTip.delay: Kirigami.Units.toolTipDelay
                }

                SeekBar {
                    id: seekBar
                    mpv: root.mpv
                    actions: root.actions
                    Layout.fillWidth: true
                }

                ToolButton {
                    action: root.actions.mute
                    icon.name: root.mpv.mute || root.mpv.volume === 0 ? "player-volume-muted" : "player-volume"
                    icon.width: root.buttonSize
                    icon.height: root.buttonSize
                    display: AbstractButton.IconOnly
                    focusPolicy: Qt.TabFocus

                    ToolTip.text: root.actions.mute.text
                    ToolTip.visible: hovered
                    ToolTip.delay: Kirigami.Units.toolTipDelay
                }

                VolumeSlider {
                    id: volumeSlider
                    mpv: root.mpv
                    Layout.preferredWidth: Kirigami.Units.gridUnit * (root.isSmallSize ? 3 : 5)
                }

                Label {
                    text: root.mpv.mute ? KI18n.i18nc("@info volume muted", "Muted") : KI18n.i18nc("@info volume percentage", "%1%", Math.round(volumeSlider.value))
                    font: Kirigami.Theme.smallFont
                    Layout.minimumWidth: volumeTextMetrics.width

                    TextMetrics {
                        id: volumeTextMetrics
                        font: Kirigami.Theme.smallFont
                        text: KI18n.i18nc("@info volume percentage", "%1%", root.mpv.volumeMax)
                    }
                }

                ToolButton {
                    action: root.actions.togglePlaylist
                    icon.width: root.buttonSize
                    icon.height: root.buttonSize
                    display: AbstractButton.IconOnly
                    focusPolicy: Qt.TabFocus
                    visible: !QtPotatoSettings.playlistToggleWithMouse

                    ToolTip.text: text
                    ToolTip.visible: hovered
                    ToolTip.delay: Kirigami.Units.toolTipDelay
                }
            }

            RowLayout {
                spacing: Kirigami.Units.largeSpacing

                LabelWithTooltip {
                    text: root.mpv.mediaTitle
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                LabelWithTooltip {
                    id: timeInfo
                    text: "%1 / %2".arg(root.formatTime(root.mpv.position)).arg(root.formatTime(root.mpv.duration))
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    font.features: { "tnum": 1 }
                    toolTipText: KI18n.i18nc("@info:tooltip", "Remaining: %1", root.formatTime(root.mpv.duration - root.mpv.position))
                    alwaysShowToolTip: true
                    horizontalAlignment: Qt.AlignHCenter
                    Layout.minimumWidth: textMetrics.width

                    TextMetrics {
                        id: textMetrics
                        font: timeInfo.font
                        text: "000:00:00 / 000:00:00"
                    }
                }
            }
        }

        states: [
            State {
                name: "hidden"
                PropertyChanges {
                    footer.y: root.height
                    footer.visible: false
                }
            },
            State {
                name: "visible"
                PropertyChanges {
                    footer.y: 0
                    footer.visible: true
                }
            }
        ]

        transitions: [
            Transition {
                from: "visible"
                to: "hidden"
                SequentialAnimation {
                    NumberAnimation {
                        target: footer
                        property: "y"
                        duration: Kirigami.Units.shortDuration
                        easing.type: Easing.Linear
                    }
                    PropertyAction {
                        target: footer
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
                        target: footer
                        property: "visible"
                        value: true
                    }
                    NumberAnimation {
                        target: footer
                        property: "y"
                        duration: Kirigami.Units.shortDuration
                        easing.type: Easing.Linear
                    }
                }
            }
        ]
    }
}
