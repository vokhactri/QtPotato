// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import org.kde.ki18n

AppMenu {
    id: root
    icon.name: "folder"

    required property Actions actions
    // The hamburger must not instantiate application management commands.
    property bool includeQuit: true

    title: KI18n.i18nc("@title:menu", "&File")

    AppMenuItem { action: root.actions.openFile }
    AppMenuItem { action: root.actions.openFolder }
    AppMenuItem { action: root.actions.openUrl }
    RecentFilesMenu { actions: root.actions }
    Instantiator {
        model: root.includeQuit ? 1 : 0
        delegate: MenuSeparator {}
        onObjectAdded: (index, object) => root.insertItem(4, object)
        onObjectRemoved: (index, object) => root.removeItem(object)
    }
    Instantiator {
        model: root.includeQuit ? 1 : 0
        delegate: AppMenuItem { action: root.actions.quit }
        onObjectAdded: (index, object) => root.insertItem(5, object)
        onObjectRemoved: (index, object) => root.removeItem(object)
    }
}
