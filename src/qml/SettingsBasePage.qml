// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import org.kde.kirigami as Kirigami

// Page of the settings window. Changes are saved as they are made.
Kirigami.ScrollablePage {
    padding: Kirigami.Units.largeSpacing
    globalToolBarStyle: Kirigami.ApplicationHeaderStyle.None
    Component.onDestruction: QtPotatoSettings.save()
}
