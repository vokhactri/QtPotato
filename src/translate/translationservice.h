#pragma once

#include "llmclient.h"
#include "subtitleextractor.h"
#include "glossarystore.h"

#include <QCoroTask>

#include <QObject>
#include <QStringList>
#include <QUrl>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

#include <atomic>
#include <memory>

class QNetworkAccessManager;

// Translates a whole subtitle track with an LLM, batch by batch, caches the result as an
// .srt file and saves a copy next to the video (see TranslationStore).
class TranslationService : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool busy READ isBusy NOTIFY busyChanged)
    Q_PROPERTY(double progress READ progress NOTIFY progressChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusTextChanged)
    Q_PROPERTY(QString errorText READ errorText NOTIFY errorTextChanged)
    Q_PROPERTY(QStringList availableModels READ availableModels NOTIFY availableModelsChanged)
    Q_PROPERTY(QVariantList translationPresets READ translationPresets CONSTANT)
    Q_PROPERTY(bool fetchingModels READ isFetchingModels NOTIFY fetchingModelsChanged)
    Q_PROPERTY(QVariantList glossaryEntries READ glossaryEntries NOTIFY glossaryChanged)
    Q_PROPERTY(QString glossaryDirectory READ glossaryDirectory NOTIFY glossaryChanged)
    Q_PROPERTY(QString glossaryEpisode READ glossaryEpisode NOTIFY glossaryChanged)
    Q_PROPERTY(QStringList glossaryEpisodes READ glossaryEpisodes NOTIFY glossaryChanged)
    Q_PROPERTY(QString glossaryError READ glossaryError NOTIFY glossaryErrorChanged)

public:
    explicit TranslationService(QObject *parent = nullptr);
    ~TranslationService() override;

    bool isBusy() const;
    double progress() const;
    QString statusText() const;
    QString errorText() const;
    QStringList availableModels() const;
    QVariantList translationPresets() const;
    bool isFetchingModels() const;
    QVariantList glossaryEntries() const;
    QString glossaryDirectory() const;
    QString glossaryEpisode() const;
    QStringList glossaryEpisodes() const;
    QString glossaryError() const;

    // \a track is an entry of MpvItem::subtitleTracks.
    Q_INVOKABLE void translate(const QUrl &videoUrl, const QVariantMap &track, const QString &mediaTitle);
    Q_INVOKABLE void cancel();
    // Asks the API configured in the settings for its models.
    Q_INVOKABLE void fetchModels();
    Q_INVOKABLE void clearError();
    Q_INVOKABLE void forgetTranslation();
    // Path of the translation of \a videoUrl into the target language set in Settings,
    // or an empty string when there is none.
    Q_INVOKABLE QString savedTranslation(const QUrl &videoUrl) const;
    Q_INVOKABLE void loadGlossary(const QUrl &videoUrl);
    Q_INVOKABLE bool saveGlossary(const QVariantList &entries, const QStringList &episodes = {});
    Q_INVOKABLE void clearGlossary();
    // File operations use the dialog draft; import only commits when Save is clicked.
    Q_INVOKABLE QVariantMap importGlossaryFile(const QUrl &url, const QVariantList &entries, const QStringList &episodes);
    Q_INVOKABLE QVariantMap exportGlossaryFile(const QUrl &url, const QVariantList &entries, const QStringList &episodes);
    Q_INVOKABLE QStringList sortedGlossaryEpisodes(const QStringList &episodes) const;

Q_SIGNALS:
    void busyChanged();
    void progressChanged();
    void statusTextChanged();
    void errorTextChanged();
    void availableModelsChanged();
    void fetchingModelsChanged();
    void glossaryChanged();
    void glossaryErrorChanged();
    void translated(const QUrl &subtitleUrl, bool fromCache);

private:
    struct Job;
    struct Batches;

    QCoro::Task<> run(QUrl videoUrl, QVariantMap track);
    QCoro::Task<> runFetchModels();
    // Translates \a lines, retrying failures and asking again for lines the model skipped.
    QCoro::Task<LlmClient::BatchResult> translateLines(std::shared_ptr<Job> job, QStringList lines, QStringList context);
    // Takes batches from \a batches until none are left; several run side by side.
    QCoro::Task<> translateBatches(std::shared_ptr<Job> job, std::shared_ptr<Batches> batches);
    QCoro::Task<Subtitles::ExtractResult> loadCues(std::shared_ptr<Job> job, QUrl videoUrl, QVariantMap track);

    // Reads the settings and the API key. The second value is an error message when
    // something is missing.
    QCoro::Task<std::pair<LlmClient::Config, QString>> loadConfig();
    void fail(const std::shared_ptr<Job> &job, const QString &error);
    // Saves the translation in \a cacheFile where players find it and announces it.
    void finish(const std::shared_ptr<Job> &job, const QUrl &videoUrl, const QString &suffix, const QString &configKey, const QString &cacheFile, bool fromCache);

    void setBusy(bool busy);
    void setProgress(double progress);
    void setStatusText(const QString &text);
    void setErrorText(const QString &text);
    void setFetchingModels(bool fetching);
    void applyGlossaryEdits(const GlossaryStore::Glossary &previous, const GlossaryStore::Glossary &updated);

    QNetworkAccessManager *m_network;
    std::shared_ptr<Job> m_job;
    bool m_busy = false;
    double m_progress = 0.0;
    QString m_statusText;
    QString m_errorText;
    QString m_glossaryError;
    QStringList m_availableModels;
    bool m_fetchingModels = false;
    GlossaryStore::Glossary m_glossary;
    QString m_glossaryEpisode;
    QString m_lastTranslationPath;
};
