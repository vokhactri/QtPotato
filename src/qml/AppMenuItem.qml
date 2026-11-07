// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

MenuItem {
    id: root

    property int textElide: Text.ElideRight

    // org.kde.desktop sets these on its MenuItem, but other Plasma styles such
    // as org.kde.union do not, which would leave the label below empty.
    Kirigami.MnemonicData.enabled: enabled && visible
    Kirigami.MnemonicData.controlType: Kirigami.MnemonicData.MenuItem
    Kirigami.MnemonicData.label: text

    // The content includes the submenu arrow slot, so do not add it again as
    // the desktop style does. Keep the style's background and indicator sizing.
    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)

    contentItem: Item {
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight
        baselineOffset: row.y + label.y + label.baselineOffset

        RowLayout {
            id: row
            width: parent.width
            anchors.verticalCenter: parent.verticalCenter
            spacing: Kirigami.Units.smallSpacing
            layoutDirection: root.mirrored ? Qt.RightToLeft : Qt.LeftToRight

            Item {
                Layout.preferredWidth: (root.menu && root.menu.hasCheckables) || root.checkable
                    ? root.indicator.width : Kirigami.Units.smallSpacing
            }

            // Reserve the icon column even for rows without an icon.
            Item {
                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                Layout.preferredHeight: Layout.preferredWidth
                Layout.alignment: Qt.AlignVCenter

                Kirigami.Icon {
                    anchors.fill: parent
                    visible: root.icon.name !== "" || root.icon.source.toString() !== ""
                    source: root.icon.name !== "" ? root.icon.name : root.icon.source
                    color: root.icon.color
                    selected: root.pressed
                }
            }

            Label {
                id: label
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignBaseline
                text: root.Kirigami.MnemonicData.richTextLabel
                // StyledText keeps mnemonic underlines without RichText's
                // different line metrics relative to the shortcut label.
                textFormat: Text.StyledText
                font: root.font
                color: root.pressed ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                elide: root.textElide
                horizontalAlignment: root.mirrored ? Text.AlignRight : Text.AlignLeft
            }

            Label {
                id: shortcut
                Layout.leftMargin: root.mirrored ? 0 : Kirigami.Units.largeSpacing - row.spacing
                Layout.rightMargin: root.mirrored ? Kirigami.Units.largeSpacing - row.spacing : 0
                Layout.alignment: Qt.AlignBaseline
                visible: !root.subMenu && root.action && root.action.shortcut !== undefined
                text: visible ? itemShortcut.nativeText : ""
                textFormat: Text.PlainText
                font: root.font
                color: label.color
                horizontalAlignment: Text.AlignRight

                Shortcut {
                    id: itemShortcut
                    sequence: shortcut.visible && root.action ? root.action.shortcut : ""
                }
            }

            // The inherited arrow sits over this slot. Without a submenu,
            // shortcut text reaches the very same trailing edge.
            Item {
                visible: root.subMenu !== null
                Layout.preferredWidth: root.arrow ? root.arrow.width : 0
            }
        }
    }
}
