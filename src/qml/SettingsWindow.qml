// SPDX-FileCopyrightText: 2020 George Florea Bănuș <georgefb899@gmail.com>
// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import org.kde.ki18n
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons

// Separate settings window with the list of pages on the left, as in Haruna. Created
// when first opened and destroyed when closed.
Loader {
    id: root

    required property MpvItem mpv
    required property TranslationService translator

    property string activePage: "general"

    function openPage(page: string) {
        root.activePage = page
        if (!root.active) {
            root.active = true
            return
        }
        const window = root.item as Kirigami.ApplicationWindow
        window.showPage(page)
        window.raise()
        window.requestActivate()
    }

    active: false

    sourceComponent: Kirigami.ApplicationWindow {
        id: settingsWindow

        readonly property list<QtObject> pages: [
            QtObject {
                readonly property string name: "general"
                readonly property string text: KI18n.i18nc("@action", "General")
                readonly property string iconName: "configure"
                readonly property Component component: Component {
                    GeneralSettings { mpv: root.mpv }
                }
            },
            QtObject {
                readonly property string name: "playback"
                readonly property string text: KI18n.i18nc("@action", "Playback")
                readonly property string iconName: "media-playback-start"
                readonly property Component component: Component {
                    PlaybackSettings {}
                }
            },
            QtObject {
                readonly property string name: "subtitles"
                readonly property string text: KI18n.i18nc("@action", "Subtitles")
                readonly property string iconName: "add-subtitle"
                readonly property Component component: Component {
                    SubtitlesSettings {}
                }
            },
            QtObject {
                readonly property string name: "translation"
                readonly property string text: KI18n.i18nc("@action", "Translation")
                readonly property string iconName: "translate"
                readonly property Component component: Component {
                    TranslationSettings { translator: root.translator }
                }
            },
            QtObject {
                readonly property string name: "playlist"
                readonly property string text: KI18n.i18nc("@action", "Playlist")
                readonly property string iconName: "view-media-playlist"
                readonly property Component component: Component {
                    PlaylistSettings {}
                }
            },
            QtObject {
                readonly property string name: "about"
                readonly property string text: KI18n.i18nc("@action", "About")
                readonly property string iconName: "help-about"
                readonly property Component component: Component {
                    Kirigami.AboutPage {
                        globalToolBarStyle: Kirigami.ApplicationHeaderStyle.None
                        aboutData: KCoreAddons.AboutData
                    }
                }
            }
        ]

        function showPage(name: string) {
            let index = 0
            for (let i = 0; i < pages.length; ++i) {
                if (pages[i].name === name) {
                    index = i
                }
            }
            pageList.currentIndex = index
            pageStack.pop(pageStack.items[0])
            // Created here, with a parent in the scene; pages that the page stack
            // creates from a component start without one, which Qt warns about.
            currentPage?.destroy()
            currentPage = pages[index].component.createObject(pageStack)
            pageStack.push(currentPage)
        }

        property Item currentPage: null

        width: Kirigami.Units.gridUnit * 45
        height: Kirigami.Units.gridUnit * 34
        minimumWidth: Kirigami.Units.gridUnit * 41
        minimumHeight: Kirigami.Units.gridUnit * 22
        title: KI18n.i18nc("@title:window", "Settings")
        visible: true

        pageStack.globalToolBar.style: Kirigami.ApplicationHeaderStyle.None
        pageStack.initialPage: Kirigami.ScrollablePage {
            globalToolBarStyle: Kirigami.ApplicationHeaderStyle.None
            padding: 0
            Kirigami.Theme.colorSet: Kirigami.Theme.View

            ListView {
                id: pageList
                model: settingsWindow.pages
                delegate: ItemDelegate {
                    required property int index
                    required property QtObject modelData
                    width: ListView.view.width
                    text: modelData.text
                    icon.name: modelData.iconName
                    highlighted: index === ListView.view.currentIndex
                    font.bold: highlighted
                    onClicked: settingsWindow.showPage(modelData.name)
                }
            }
        }

        Component.onCompleted: {
            pageStack.columnView.columnWidth = Kirigami.Units.gridUnit * 12
            showPage(root.activePage)
        }

        onClosing: {
            QtPotatoSettings.save()
            root.active = false
        }

        Shortcut {
            sequence: "Esc"
            onActivated: settingsWindow.close()
        }
    }
}
