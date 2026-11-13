// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.ki18n

SettingsBasePage {
    id: root

    Kirigami.FormLayout {

        SettingsHeader {
            text: KI18n.i18nc("@title", "Track Selection")
            Layout.fillWidth: true
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Kirigami.FormData.label: KI18n.i18nc("@label:textbox", "Preferred languages")
            Kirigami.FormData.buddyFor: subtitleLanguagesField

            TextField {
                id: subtitleLanguagesField
                text: QtPotatoSettings.preferredSubtitleLanguages.join(", ")
                placeholderText: KI18n.i18nc("@info:placeholder language codes", "e.g. vi, en")
                onEditingFinished: {
                    QtPotatoSettings.preferredSubtitleLanguages = text.split(/[,;\s]+/).filter(Boolean)
                    QtPotatoSettings.save()
                }
            }

            ToolTipButton {
                toolTipText: KI18n.i18nc("@info:tooltip", "Subtitle turned on when a file opens, first match wins. Use language codes or English names, separated by commas. Subtitle files next to the video count too.")
            }
        }

        CheckBox {
            text: KI18n.i18nc("@option:check", "Turn on a subtitle when none matches")
            checked: QtPotatoSettings.autoSelectSubtitle
            onToggled: {
                QtPotatoSettings.autoSelectSubtitle = checked
                QtPotatoSettings.save()
            }

            ToolTip.text: KI18n.i18nc("@info:tooltip", "Many files have no default subtitle, so they open with subtitles off. Picks one in the system language instead, then English, then the audio language.")
            ToolTip.visible: hovered
            ToolTip.delay: Kirigami.Units.toolTipDelay
        }

        SettingsHeader {
            text: KI18n.i18nc("@title", "Appearance")
            Layout.fillWidth: true
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Kirigami.FormData.label: KI18n.i18nc("@label:spinbox", "Font size")
            Kirigami.FormData.buddyFor: fontSizeSpin
            SpinBox {
                id: fontSizeSpin
                from: 20
                to: 150
                stepSize: 2
                value: QtPotatoSettings.subtitleFontSize
                onValueModified: {
                    QtPotatoSettings.subtitleFontSize = value
                    QtPotatoSettings.save()
                }
            }

            ToolTipButton {
                toolTipText: KI18n.i18nc("@info:tooltip", "Font size and outline apply to translated and plain-text subtitles. Styled subtitles (ASS) keep the look they were made with. The font itself comes from sub-font in mpv.conf.")
            }
        }

        SpinBox {
            Kirigami.FormData.label: KI18n.i18nc("@label:spinbox", "Outline size")
            from: 0
            to: 10
            value: QtPotatoSettings.subtitleOutlineSize
            onValueModified: {
                QtPotatoSettings.subtitleOutlineSize = value
                QtPotatoSettings.save()
            }
        }
    }
}
