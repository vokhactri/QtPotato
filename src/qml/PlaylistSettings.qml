// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.ki18n

SettingsBasePage {
    id: root

    GridLayout {
        columns: 2

        Label {
            text: KI18n.i18nc("@label:listbox", "Position")
            Layout.alignment: Qt.AlignRight
        }

        ComboBox {
            textRole: "text"
            valueRole: "value"
            model: [
                { text: KI18n.i18nc("@item:inlistbox playlist position", "Left"), value: "left" },
                { text: KI18n.i18nc("@item:inlistbox playlist position", "Right"), value: "right" }
            ]
            Component.onCompleted: currentIndex = indexOfValue(QtPotatoSettings.playlistPosition)
            onActivated: {
                QtPotatoSettings.playlistPosition = currentValue
                QtPotatoSettings.save()
            }
        }

        Label {
            text: KI18n.i18nc("@label:listbox", "When a file ends")
            Layout.alignment: Qt.AlignRight
        }

        ComboBox {
            textRole: "text"
            valueRole: "value"
            model: [
                { text: KI18n.i18nc("@item:inlistbox playback behavior", "Play the next file, stop after the last"), value: "StopAfterLast" },
                { text: KI18n.i18nc("@item:inlistbox playback behavior", "Play the next file, repeat the playlist"), value: "RepeatPlaylist" },
                { text: KI18n.i18nc("@item:inlistbox playback behavior", "Stop"), value: "StopAfterItem" },
                { text: KI18n.i18nc("@item:inlistbox playback behavior", "Repeat the file"), value: "RepeatItem" }
            ]
            Component.onCompleted: currentIndex = indexOfValue(QtPotatoSettings.playbackBehavior)
            onActivated: {
                QtPotatoSettings.playbackBehavior = currentValue
                QtPotatoSettings.save()
            }
        }

        Item { Layout.preferredWidth: 1 }

        RowLayout {
            CheckBox {
                text: KI18n.i18nc("@option:check", "Add the other files of the folder")
                checked: QtPotatoSettings.playlistLoadSiblings
                onClicked: {
                    QtPotatoSettings.playlistLoadSiblings = checked
                    QtPotatoSettings.save()
                }
            }

            ToolTipButton {
                toolTipText: KI18n.i18nc("@info:tooltip", "Opening a file fills the playlist with the videos and audio files of its folder, sorted by name, so the next episode plays when one ends.")
            }
        }

        Item { Layout.preferredWidth: 1 }

        CheckBox {
            text: KI18n.i18nc("@option:check", "Overlay video")
            checked: QtPotatoSettings.playlistOverlayVideo
            onClicked: {
                QtPotatoSettings.playlistOverlayVideo = checked
                QtPotatoSettings.save()
            }
        }

        Item { Layout.preferredWidth: 1 }

        RowLayout {
            CheckBox {
                text: KI18n.i18nc("@option:check", "Open with the mouse")
                checked: QtPotatoSettings.playlistToggleWithMouse
                onClicked: {
                    QtPotatoSettings.playlistToggleWithMouse = checked
                    QtPotatoSettings.save()
                }
            }

            ToolTipButton {
                toolTipText: KI18n.i18nc("@info:tooltip", "The playlist opens when the mouse reaches its edge of the video, and closes when it leaves. When off, use the Playlist button in the footer or press P.")
            }
        }

        Item { Layout.preferredWidth: 1 }

        CheckBox {
            text: KI18n.i18nc("@option:check", "Show row numbers")
            checked: QtPotatoSettings.playlistShowRowNumber
            onClicked: {
                QtPotatoSettings.playlistShowRowNumber = checked
                QtPotatoSettings.save()
            }
        }
    }
}
