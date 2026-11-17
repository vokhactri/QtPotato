// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.ki18n
import org.kde.kirigami as Kirigami

SettingsBasePage {
    id: root

    required property MpvItem mpv

    Kirigami.FormLayout {

        SettingsHeader {
            text: KI18n.i18nc("@title", "Interface")
            Layout.fillWidth: true
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Kirigami.FormData.label: KI18n.i18nc("@label:listbox", "Footer style")
            Kirigami.FormData.buddyFor: footerStyleCombo
            ComboBox {
                id: footerStyleCombo
                textRole: "text"
                valueRole: "value"
                model: [
                    { text: KI18n.i18nc("@item:inlistbox footer style", "Default"), value: "default" },
                    { text: KI18n.i18nc("@item:inlistbox footer style", "Floating"), value: "floating" }
                ]
                Component.onCompleted: currentIndex = indexOfValue(QtPotatoSettings.footerStyle)
                onActivated: {
                    QtPotatoSettings.footerStyle = currentValue
                    QtPotatoSettings.save()
                }
            }

            ToolTipButton {
                toolTipText: KI18n.i18nc("@info:tooltip", "Default: the controls sit below the video.<br>Floating: the controls float over the video and hide when the mouse rests.")
            }
        }

        Switch {
            text: KI18n.i18nc("@option:check", "Show menu bar")
            checked: QtPotatoSettings.showMenuBar
            onClicked: {
                QtPotatoSettings.showMenuBar = checked
                QtPotatoSettings.save()
            }
        }

        Switch {
            text: KI18n.i18nc("@option:check", "Show toolbar")
            checked: QtPotatoSettings.showHeader
            onClicked: {
                QtPotatoSettings.showHeader = checked
                QtPotatoSettings.save()
            }
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Kirigami.FormData.label: KI18n.i18nc("@label:spinbox", "Maximum recent files")
            Kirigami.FormData.buddyFor: maxRecentSpin
            SpinBox {
                id: maxRecentSpin
                from: 0
                to: 50
                value: QtPotatoSettings.maxRecentFiles
                onValueModified: {
                    QtPotatoSettings.maxRecentFiles = value
                    QtPotatoSettings.save()
                }
            }

            ToolTipButton {
                toolTipText: KI18n.i18nc("@info:tooltip", "The number of recent files to list. Enter 0 (zero) to hide the list.")
            }
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Switch {
                text: KI18n.i18nc("@option:check", "Continue where you left off")
                checked: QtPotatoSettings.resumeLastSession
                onClicked: {
                    QtPotatoSettings.resumeLastSession = checked
                    QtPotatoSettings.save()
                }
            }

            ToolTipButton {
                toolTipText: KI18n.i18nc("@info:tooltip", "At startup, reopen the last video, or the last folder at the video that was playing, from where it stopped.")
            }
        }

        SettingsHeader {
            text: KI18n.i18nc("@title", "mpv")
            Layout.fillWidth: true
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Switch {
                text: KI18n.i18nc("@option:check", "Use mpv.conf")
                checked: QtPotatoSettings.loadMpvConfig
                onClicked: {
                    QtPotatoSettings.loadMpvConfig = checked
                    QtPotatoSettings.save()
                }
            }

            ToolTipButton {
                toolTipText: KI18n.i18nc("@info:tooltip", "Reads mpv.conf from %1, like the mpv player does. Changes apply the next time QtPotato starts. The subtitle size and outline from the Subtitles page take precedence.", root.mpv.userConfigDir)
            }
        }

        Label {
            text: KI18n.i18nc("@info", "Restart QtPotato to apply changes to this setting or to mpv.conf.")
            wrapMode: Text.WordWrap
            font: Kirigami.Theme.smallFont
            color: Kirigami.Theme.disabledTextColor
            Layout.fillWidth: true
        }

        Label {
            text: root.mpv.loadedUserConfigFiles.length > 0
                ? KI18n.i18nc("@info", "Loaded: %1", root.mpv.loadedUserConfigFiles.join(", "))
                : (QtPotatoSettings.loadMpvConfig
                    ? KI18n.i18nc("@info", "No mpv.conf found")
                    : KI18n.i18nc("@info", "mpv.conf is not used"))
            wrapMode: Text.WordWrap
            opacity: 0.7
            Layout.fillWidth: true
        }

        Label {
            visible: root.mpv.skippedUserOptions.length > 0
            text: KI18n.i18nc("@info", "Ignored because they would break the built-in player: %1", root.mpv.skippedUserOptions.join(", "))
            wrapMode: Text.WordWrap
            opacity: 0.7
            Layout.fillWidth: true
        }
    }
}
