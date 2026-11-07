#pragma once

#include <QCoroTask>

#include <QList>
#include <QPointer>
#include <QStringList>
#include <QUrl>

class QNetworkAccessManager;
class QNetworkReply;

// Talks to an OpenAI-compatible API (POST {base}/chat/completions, GET {base}/models).
class LlmClient
{
public:
    struct Config {
        QUrl baseUrl;
        QString apiKey;
        QString model;
        QString targetLanguage;
        QString translationPreset;
        QString customInstructions;
        QString glossaryText;
    };

    struct BatchResult {
        // Same size as the input; a null QString marks a line the model left out.
        QStringList translations;
        QString error;
        // Worth trying the same request again (rate limit, server or network error).
        bool retryable = false;
    };

    struct ModelsResult {
        QStringList models;
        QString error;
    };

    LlmClient(QNetworkAccessManager *network, Config config);

    // Translates \a lines. \a context holds the source lines right before them, so the
    // model can follow the conversation; they are not translated.
    QCoro::Task<BatchResult> translate(QStringList lines, QStringList context, QString mediaTitle);
    QCoro::Task<BatchResult> extractGlossary(QStringList lines, QString mediaTitle);
    QCoro::Task<ModelsResult> listModels();

    // Aborts every request in flight.
    void abort();

    // Accepts ".../v1", ".../v1/" and ".../v1/chat/completions".
    static QUrl normalizedBaseUrl(const QString &url);

private:
    QNetworkAccessManager *m_network;
    Config m_config;
    QList<QPointer<QNetworkReply>> m_replies;
};
