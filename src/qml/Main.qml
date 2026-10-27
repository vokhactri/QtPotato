import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

Kirigami.ApplicationWindow {
    id: root

    // Set from C++ (main.cpp) when a file is passed on the command line.
    required property url initialUrl

    width: Kirigami.Units.gridUnit * 50
    height: Kirigami.Units.gridUnit * 32
    minimumWidth: Kirigami.Units.gridUnit * 20
    minimumHeight: Kirigami.Units.gridUnit * 14

    title: player.mediaTitle.length > 0 ? player.mediaTitle : "QtPotato"

    pageStack.initialPage: PlayerPage {
        id: player
        initialUrl: root.initialUrl
        fullScreen: root.visibility === Window.FullScreen
        onAboutRequested: root.pageStack.layers.push(aboutPage)
        onSettingsRequested: root.pageStack.layers.push(settingsPage)
        onFullScreenToggled: root.visibility = root.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen
    }

    pageStack.globalToolBar.style: Kirigami.ApplicationHeaderStyle.ToolBar
    pageStack.columnView.columnResizeMode: Kirigami.ColumnView.SingleColumn

    onClosing: QtPotatoSettings.save()

    Component {
        id: settingsPage
        SettingsPage {
            translator: player.translator
            mpvItem: player.mpvItem
        }
    }

    Component {
        id: aboutPage
        FormCard.AboutPage {}
    }
}
