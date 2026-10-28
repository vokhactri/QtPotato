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

        SettingsHeader {
            text: KI18n.i18nc("@title", "Seeking")
            topMargin: 0
            Layout.columnSpan: 2
            Layout.fillWidth: true
        }

        Label {
            text: KI18n.i18nc("@label:spinbox", "Small step")
            Layout.alignment: Qt.AlignRight
        }

        SpinBox {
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

        Label {
            text: KI18n.i18nc("@label:spinbox", "Medium step")
            Layout.alignment: Qt.AlignRight
        }

        SpinBox {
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

        Label {
            text: KI18n.i18nc("@label:spinbox", "Big step")
            Layout.alignment: Qt.AlignRight
        }

        SpinBox {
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
            Layout.columnSpan: 2
            Layout.fillWidth: true
        }

        Label {
            text: KI18n.i18nc("@label:spinbox", "Volume step")
            Layout.alignment: Qt.AlignRight
        }

        SpinBox {
            from: 1
            to: 100
            value: QtPotatoSettings.volumeStep
            onValueModified: {
                QtPotatoSettings.volumeStep = value
                QtPotatoSettings.save()
            }
        }
    }
}
