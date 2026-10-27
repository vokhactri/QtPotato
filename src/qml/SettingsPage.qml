import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard
import org.kde.ki18n

FormCard.FormCardPage {
    id: page

    required property TranslationService translator
    required property MpvItem mpvItem

    title: KI18n.i18nc("@title", "Settings")

    // Fields write to the settings object as they change; this writes it to disk.
    Component.onDestruction: QtPotatoSettings.save()

    Kirigami.InlineMessage {
        Layout.fillWidth: true
        Layout.topMargin: Kirigami.Units.largeSpacing
        Layout.leftMargin: Kirigami.Units.largeSpacing
        Layout.rightMargin: Kirigami.Units.largeSpacing
        type: Kirigami.MessageType.Error
        text: page.translator.errorText || ApiKeyStore.error
        visible: text.length > 0
        showCloseButton: true
        onVisibleChanged: if (!visible) page.translator.clearError()
    }

    FormCard.FormHeader {
        title: KI18n.i18nc("@title:group", "Player")
    }

    FormCard.FormCard {
        FormCard.FormSwitchDelegate {
            text: KI18n.i18nc("@option:check", "Use mpv.conf")
            description: KI18n.i18nc("@info", "Reads mpv.conf from %1, like the mpv player does. Changes apply the next time QtPotato starts. Subtitle text size and outline set below take precedence.", page.mpvItem.userConfigDir)
            checked: QtPotatoSettings.loadMpvConfig
            onToggled: QtPotatoSettings.loadMpvConfig = checked
        }

        FormCard.FormDelegateSeparator {}

        FormCard.FormTextDelegate {
            text: page.mpvItem.loadedUserConfigFiles.length > 0
                ? KI18n.i18nc("@info", "Loaded: %1", page.mpvItem.loadedUserConfigFiles.join(", "))
                : (QtPotatoSettings.loadMpvConfig
                    ? KI18n.i18nc("@info", "No mpv.conf found")
                    : KI18n.i18nc("@info", "mpv.conf is not used"))
            description: page.mpvItem.skippedUserOptions.length > 0
                ? KI18n.i18nc("@info", "Ignored because they would break the built-in player: %1", page.mpvItem.skippedUserOptions.join(", "))
                : ""
        }
    }

    FormCard.FormHeader {
        title: KI18n.i18nc("@title:group", "Subtitles")
    }

    FormCard.FormCard {
        FormCard.FormSpinBoxDelegate {
            label: KI18n.i18nc("@label:spinbox", "Text size")
            description: KI18n.i18nc("@info", "Text size and outline apply to translated and plain-text subtitles. Styled subtitles (ASS) keep the look they were made with.")
            from: 20
            to: 150
            stepSize: 2
            value: QtPotatoSettings.subtitleFontSize
            onValueModified: QtPotatoSettings.subtitleFontSize = value
        }

        FormCard.FormDelegateSeparator {}

        FormCard.FormSpinBoxDelegate {
            label: KI18n.i18nc("@label:spinbox", "Outline size")
            from: 0
            to: 10
            value: QtPotatoSettings.subtitleOutlineSize
            onValueModified: QtPotatoSettings.subtitleOutlineSize = value
        }
    }

    FormCard.FormHeader {
        title: KI18n.i18nc("@title:group", "Subtitle Translation")
    }

    FormCard.FormCard {
        FormCard.FormTextFieldDelegate {
            label: KI18n.i18nc("@label:textbox", "API base URL")
            placeholderText: "https://example.com/v1"
            text: QtPotatoSettings.apiBaseUrl
            inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase
            onTextEdited: QtPotatoSettings.apiBaseUrl = text.trim()
        }

        FormCard.FormDelegateSeparator {}

        FormCard.FormPasswordFieldDelegate {
            id: apiKeyField
            label: KI18n.i18nc("@label:textbox", "API key")
            placeholderText: ApiKeyStore.hasKey
                ? KI18n.i18nc("@info:placeholder", "Saved in the wallet. Type a new key to replace it.")
                : KI18n.i18nc("@info:placeholder", "Not set")
            onEditingFinished: {
                if (text.trim().length > 0) {
                    ApiKeyStore.setKey(text)
                    text = ""
                }
            }
        }

        FormCard.FormButtonDelegate {
            visible: ApiKeyStore.hasKey
            icon.name: "edit-delete-remove"
            text: KI18n.i18nc("@action:button", "Remove Saved API Key")
            onClicked: ApiKeyStore.setKey("")
        }

        FormCard.FormDelegateSeparator {}

        FormCard.FormComboBoxDelegate {
            id: modelCombo

            // Swapping the list makes the combo box jump to its first entry; that must
            // not overwrite the model the user chose.
            property bool updatingList: false

            function showModels() {
                const chosen = QtPotatoSettings.model
                updatingList = true
                model = page.translator.availableModels
                currentIndex = page.translator.availableModels.indexOf(chosen)
                editText = chosen
                updatingList = false
            }

            text: KI18n.i18nc("@label:listbox", "Model")
            editable: true
            onEditTextChanged: if (!updatingList) QtPotatoSettings.model = editText.trim()
            Component.onCompleted: showModels()

            Connections {
                target: page.translator
                function onAvailableModelsChanged() {
                    modelCombo.showModels()
                }
            }
        }

        FormCard.FormButtonDelegate {
            icon.name: "view-refresh"
            text: page.translator.fetchingModels
                ? KI18n.i18nc("@action:button", "Loading Models…")
                : KI18n.i18nc("@action:button", "Load Models from the API")
            description: page.translator.availableModels.length > 0
                ? KI18n.i18ncp("@info", "%1 model available", "%1 models available", page.translator.availableModels.length)
                : ""
            enabled: !page.translator.fetchingModels
            onClicked: page.translator.fetchModels()
        }

        FormCard.FormDelegateSeparator {}

        FormCard.FormTextFieldDelegate {
            label: KI18n.i18nc("@label:textbox", "Translate into")
            text: QtPotatoSettings.targetLanguage
            onTextEdited: QtPotatoSettings.targetLanguage = text.trim()
        }

        FormCard.FormDelegateSeparator {}

        FormCard.FormSpinBoxDelegate {
            label: KI18n.i18nc("@label:spinbox", "Lines per request")
            from: 5
            to: 200
            stepSize: 5
            value: QtPotatoSettings.batchSize
            onValueModified: QtPotatoSettings.batchSize = value
        }
    }

    FormCard.FormSectionText {
        text: KI18n.i18nc("@info", "Works with any OpenAI-compatible API. The whole subtitle track is translated in batches before it is shown, and the result is kept so the same track is never translated twice.")
    }
}
