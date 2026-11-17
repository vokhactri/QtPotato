// SPDX-FileCopyrightText: 2026 Tri Vo Khac
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QAbstractListModel>
#include <QList>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

// Recently opened files and folders, newest first, kept in the application's state file.
class RecentFilesModel : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(int count READ count NOTIFY countChanged)
    // Rows beyond this are hidden (but kept, in case it is raised again).
    Q_PROPERTY(int maxCount READ maxCount WRITE setMaxCount NOTIFY maxCountChanged)

public:
    enum Roles {
        UrlRole = Qt::UserRole + 1,
        NameRole,
        PathRole,
        // A folder, file type or stream icon.
        IconNameRole,
    };
    Q_ENUM(Roles)

    explicit RecentFilesModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    int count() const;
    int maxCount() const;
    void setMaxCount(int maxCount);

    // Moves \a url to the top, adding it if needed.
    Q_INVOKABLE void add(const QUrl &url);
    Q_INVOKABLE void clear();

Q_SIGNALS:
    void countChanged();
    void maxCountChanged();

private:
    void save() const;

    QList<QUrl> m_urls;
    int m_maxCount = 10;
};
