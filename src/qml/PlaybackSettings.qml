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
            text: KI18n.i18nc("@title", "Seeking")
            Layout.fillWidth: true
        }

        SpinBox {
            Kirigami.FormData.label: KI18n.i18nc("@label:spinbox", "Small step")
            from: 1
            to: 600
            value: QtPotatoSettings.seekSmallStep
            textFromValue: (value, locale) => KI18n.i18ncp("@item:valuesuffix", "%1 second", "%1 seconds", value)
            valueFromText: (text, locale) => parseInt(text) || 1
            onValueModified: {
                QtPotatoSettings.seekSmallStep = value
                QtPotatoSettings.save()
            }
        }

        SpinBox {
            Kirigami.FormData.label: KI18n.i18nc("@label:spinbox", "Medium step")
            from: 1
            to: 600
            value: QtPotatoSettings.seekMediumStep
            textFromValue: (value, locale) => KI18n.i18ncp("@item:valuesuffix", "%1 second", "%1 seconds", value)
            valueFromText: (text, locale) => parseInt(text) || 1
            onValueModified: {
                QtPotatoSettings.seekMediumStep = value
                QtPotatoSettings.save()
            }
        }

        SpinBox {
            Kirigami.FormData.label: KI18n.i18nc("@label:spinbox", "Big step")
            from: 1
            to: 600
            value: QtPotatoSettings.seekBigStep
            textFromValue: (value, locale) => KI18n.i18ncp("@item:valuesuffix", "%1 second", "%1 seconds", value)
            valueFromText: (text, locale) => parseInt(text) || 1
            onValueModified: {
                QtPotatoSettings.seekBigStep = value
                QtPotatoSettings.save()
            }
        }

        SettingsHeader {
            text: KI18n.i18nc("@title", "Audio")
            Layout.fillWidth: true
        }

        SpinBox {
            Kirigami.FormData.label: KI18n.i18nc("@label:spinbox", "Volume step")
            from: 1
            to: 100
            value: QtPotatoSettings.volumeStep
            onValueModified: {
                QtPotatoSettings.volumeStep = value
                QtPotatoSettings.save()
            }
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Kirigami.FormData.label: KI18n.i18nc("@label:textbox", "Preferred languages")
            Kirigami.FormData.buddyFor: audioLanguagesField

            TextField {
                id: audioLanguagesField
                text: QtPotatoSettings.preferredAudioLanguages.join(", ")
                placeholderText: KI18n.i18nc("@info:placeholder language codes", "e.g. ja, en")
                onEditingFinished: {
                    QtPotatoSettings.preferredAudioLanguages = text.split(/[,;\s]+/).filter(Boolean)
                    QtPotatoSettings.save()
                }
            }

            ToolTipButton {
                toolTipText: KI18n.i18nc("@info:tooltip", "Audio track turned on when a file opens, first match wins. Use language codes or English names, separated by commas. Leave empty to keep the file's default track.")
            }
        }
    }
}
