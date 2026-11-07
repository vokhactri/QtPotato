// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import org.kde.kirigami as Kirigami

// FormLayout supplies the standard section heading and group spacing.
Item {
    property string text: ""

    Kirigami.FormData.label: text
    Kirigami.FormData.isSection: true
}
