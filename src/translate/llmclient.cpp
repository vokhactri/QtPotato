#include "llmclient.h"

#include "translationpresets.h"

#include <KLocalizedString>

#include <QCoroNetworkReply>

#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QRegularExpression>

#include <memory>

using namespace Qt::Literals::StringLiterals;

namespace
{
constexpr int RequestTimeoutMs = 180 * 1000;

struct ReplyDeleter {
    void operator()(QNetworkReply *reply) const
    {
        reply->deleteLater();
    }
};
using ReplyPtr = std::unique_ptr<QNetworkReply, ReplyDeleter>;

QString systemPrompt(const QString &language, const QString &presetId, const QString &glossaryText, const QString &customInstructions)
{
    const auto &preset = TranslationPresets::find(presetId);
    QString prompt = uR"(You are a professional subtitle translator. Translate subtitles into %1.

The user sends a JSON object:
- "title": the video title, for context.
- "context": the subtitle lines right before this batch, for context only. Do not translate them.
- "lines": an object that maps ids to subtitle lines.

Translate every entry of "lines" into natural, spoken %1 that fits the scene and the speaker. Translate each entry on its own; never merge, split, skip or reorder entries.

Style guidance:
%2

)"_s
        .arg(language, preset.guidance);
    if (!glossaryText.trimmed().isEmpty()) {
        prompt += u"Glossary — always use these renderings exactly:\n"_s;
        prompt += glossaryText.trimmed() + u"\n\n"_s;
    }
    if (!customInstructions.trimmed().isEmpty()) {
        prompt += u"Additional instructions from the user (follow them unless they conflict with the reply format):\n"_s;
        prompt += customInstructions.trimmed();
    }
    prompt += u"\n\nReply with only a JSON object that maps every id to its translation, for example {\"1\": \"...\", \"2\": \"...\"}. No explanations, no Markdown."_s;
    return prompt;
}

// Pulls the error message out of an OpenAI-style error body, falling back to the raw text.
QString describeHttpError(QNetworkReply *reply, const QByteArray &body)
{
    const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    const QJsonObject json = QJsonDocument::fromJson(body).object();
    QString message = json.value("error"_L1).toObject().value("message"_L1).toString();
    if (message.isEmpty()) {
        message = json.value("error"_L1).toString();
    }
    if (message.isEmpty()) {
        message = QString::fromUtf8(body.left(300)).simplified();
    }
    if (message.isEmpty()) {
        message = reply->errorString();
    }
    return status > 0 ? i18n("HTTP %1: %2", status, message) : message;
}

bool isRetryable(QNetworkReply *reply)
{
    const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    if (status == 429 || status >= 500) {
        return true;
    }
    switch (reply->error()) {
    case QNetworkReply::TimeoutError:
    case QNetworkReply::OperationCanceledError: // transfer timeout reports this
    case QNetworkReply::RemoteHostClosedError:
    case QNetworkReply::TemporaryNetworkFailureError:
    case QNetworkReply::NetworkSessionFailedError:
        return true;
    default:
        return false;
    }
}

// Models sometimes wrap the JSON in Markdown fences or prepend their reasoning.
QJsonObject extractJsonObject(QString content)
{
    static const QRegularExpression thinkBlock(u"<think>.*?</think>"_s, QRegularExpression::DotMatchesEverythingOption);
    content.remove(thinkBlock);
    const qsizetype start = content.indexOf(u'{');
    const qsizetype end = content.lastIndexOf(u'}');
    if (start < 0 || end <= start) {
        return {};
    }
    return QJsonDocument::fromJson(QStringView(content).mid(start, end - start + 1).toUtf8()).object();
}
}

LlmClient::LlmClient(QNetworkAccessManager *network, Config config)
    : m_network(network)
    , m_config(std::move(config))
{
}

QUrl LlmClient::normalizedBaseUrl(const QString &url)
{
    QString base = url.trimmed();
    while (base.endsWith(u'/')) {
        base.chop(1);
    }
    if (base.endsWith(u"/chat/completions"_s)) {
        base.chop(u"/chat/completions"_s.size());
    }
    return QUrl(base);
}

void LlmClient::abort()
{
    // Copy: aborting finishes the reply, which resumes its coroutine and edits the list.
    const auto replies = m_replies;
    for (const QPointer<QNetworkReply> &reply : replies) {
        if (reply) {
            reply->abort();
        }
    }
}

QCoro::Task<LlmClient::BatchResult> LlmClient::translate(QStringList lines, QStringList context, QString mediaTitle)
{
    QJsonObject linesObject;
    for (qsizetype i = 0; i < lines.size(); ++i) {
        linesObject.insert(QString::number(i + 1), lines.at(i));
    }
    const QJsonObject userContent{
        {"title"_L1, mediaTitle},
        {"context"_L1, QJsonArray::fromStringList(context)},
        {"lines"_L1, linesObject},
    };
    const QJsonObject body{
        {"model"_L1, m_config.model},
        {"messages"_L1,
         QJsonArray{
             QJsonObject{{"role"_L1, "system"_L1}, {"content"_L1, systemPrompt(m_config.targetLanguage, m_config.translationPreset, m_config.glossaryText, m_config.customInstructions)}},
             QJsonObject{{"role"_L1, "user"_L1}, {"content"_L1, QString::fromUtf8(QJsonDocument(userContent).toJson(QJsonDocument::Compact))}},
         }},
    };

    QNetworkRequest request(QUrl(m_config.baseUrl.toString() + u"/chat/completions"_s));
    request.setHeader(QNetworkRequest::ContentTypeHeader, u"application/json"_s);
    if (!m_config.apiKey.isEmpty()) {
        request.setRawHeader("Authorization", "Bearer " + m_config.apiKey.toUtf8());
    }
    request.setTransferTimeout(RequestTimeoutMs);

    ReplyPtr reply(m_network->post(request, QJsonDocument(body).toJson(QJsonDocument::Compact)));
    m_replies.append(reply.get());
    co_await reply.get();
    m_replies.removeAll(reply.get());

    const QByteArray responseBody = reply->readAll();
    if (reply->error() != QNetworkReply::NoError) {
        co_return BatchResult{{}, describeHttpError(reply.get(), responseBody), isRetryable(reply.get())};
    }

    const QJsonObject response = QJsonDocument::fromJson(responseBody).object();
    const QString content = response.value("choices"_L1).toArray().at(0).toObject().value("message"_L1).toObject().value("content"_L1).toString();
    if (content.isEmpty()) {
        co_return BatchResult{{}, i18n("The API returned no message: %1", QString::fromUtf8(responseBody.left(300)).simplified()), false};
    }

    const QJsonObject translated = extractJsonObject(content);
    if (translated.isEmpty()) {
        // Malformed output is often a one-off; asking again usually works.
        co_return BatchResult{{}, i18n("The model did not reply with JSON: %1", content.left(300).simplified()), true};
    }

    BatchResult result;
    result.translations.reserve(lines.size());
    for (qsizetype i = 0; i < lines.size(); ++i) {
        const QJsonValue value = translated.value(QString::number(i + 1));
        result.translations.append(value.isString() && !value.toString().trimmed().isEmpty() ? value.toString().trimmed() : QString());
    }
    co_return result;
}

QCoro::Task<LlmClient::BatchResult> LlmClient::extractGlossary(QStringList lines, QString mediaTitle)
{
    const auto &preset = TranslationPresets::find(m_config.translationPreset);
    const QString prompt = u"Identify recurring proper nouns and special terms in these subtitles. Return only JSON of the form {\"entries\":[{\"source\":\"...\",\"target\":\"...\"}]}. Include people, places, sects/clans, techniques, ranks and recurring special terms; omit ordinary words. Follow the target language and style preset.\nTarget language: "_s + m_config.targetLanguage + u"\nStyle guidance:\n"_s + preset.guidance;
    const QJsonObject userContent{{"title"_L1, mediaTitle}, {"lines"_L1, QJsonArray::fromStringList(lines)}};
    const QJsonObject body{{"model"_L1, m_config.model}, {"messages"_L1, QJsonArray{
        QJsonObject{{"role"_L1, "system"_L1}, {"content"_L1, prompt}},
        QJsonObject{{"role"_L1, "user"_L1}, {"content"_L1, QString::fromUtf8(QJsonDocument(userContent).toJson(QJsonDocument::Compact))}},
    }}};
    QNetworkRequest request(QUrl(m_config.baseUrl.toString() + u"/chat/completions"_s));
    request.setHeader(QNetworkRequest::ContentTypeHeader, u"application/json"_s);
    if (!m_config.apiKey.isEmpty()) request.setRawHeader("Authorization", "Bearer " + m_config.apiKey.toUtf8());
    request.setTransferTimeout(RequestTimeoutMs);
    ReplyPtr reply(m_network->post(request, QJsonDocument(body).toJson(QJsonDocument::Compact)));
    m_replies.append(reply.get());
    co_await reply.get();
    m_replies.removeAll(reply.get());
    const QByteArray responseBody = reply->readAll();
    if (reply->error() != QNetworkReply::NoError) co_return BatchResult{{}, describeHttpError(reply.get(), responseBody), isRetryable(reply.get())};
    const QJsonObject response = QJsonDocument::fromJson(responseBody).object();
    const QString content = response.value("choices"_L1).toArray().at(0).toObject().value("message"_L1).toObject().value("content"_L1).toString();
    const QJsonObject object = extractJsonObject(content);
    if (!object.contains("entries"_L1)) co_return BatchResult{{}, i18n("The model did not return a glossary: %1", content.left(300).simplified()), true};
    QStringList encoded;
    for (const QJsonValue &value : object.value("entries"_L1).toArray()) {
        const QJsonObject entry = value.toObject();
        const QString source = entry.value("source"_L1).toString().trimmed();
        const QString target = entry.value("target"_L1).toString().trimmed();
        if (!source.isEmpty() && !target.isEmpty()) encoded.append(source + u"\t"_s + target);
    }
    co_return BatchResult{encoded, {}, false};
}

QCoro::Task<LlmClient::ModelsResult> LlmClient::listModels()
{
    QNetworkRequest request(QUrl(m_config.baseUrl.toString() + u"/models"_s));
    if (!m_config.apiKey.isEmpty()) {
        request.setRawHeader("Authorization", "Bearer " + m_config.apiKey.toUtf8());
    }
    request.setTransferTimeout(30 * 1000);

    ReplyPtr reply(m_network->get(request));
    m_replies.append(reply.get());
    co_await reply.get();
    m_replies.removeAll(reply.get());

    const QByteArray body = reply->readAll();
    if (reply->error() != QNetworkReply::NoError) {
        co_return ModelsResult{{}, describeHttpError(reply.get(), body)};
    }

    ModelsResult result;
    for (const QJsonValue &model : QJsonDocument::fromJson(body).object().value("data"_L1).toArray()) {
        const QString id = model.toObject().value("id"_L1).toString();
        if (!id.isEmpty()) {
            result.models.append(id);
        }
    }
    result.models.sort(Qt::CaseInsensitive);
    if (result.models.isEmpty()) {
        result.error = i18n("The API returned no models: %1", QString::fromUtf8(body.left(300)).simplified());
    }
    co_return result;
}
