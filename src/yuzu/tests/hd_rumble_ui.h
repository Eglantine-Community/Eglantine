// SPDX-FileCopyrightText: Copyright 2027 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

class FakeHdRumble : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool libraryLoaded READ libraryLoaded CONSTANT)
    Q_PROPERTY(QString libraryStatus READ libraryStatus CONSTANT)
    Q_PROPERTY(QString libraryFileName READ libraryFileName CONSTANT)
    Q_PROPERTY(QString libraryFoundVersion READ libraryFoundVersion CONSTANT)
    Q_PROPERTY(QString libraryRequiredVersion READ libraryRequiredVersion CONSTANT)
    Q_PROPERTY(QString libraryNames READ libraryNames CONSTANT)
    Q_PROPERTY(bool controllerConnected READ controllerConnected CONSTANT)
    Q_PROPERTY(QVariantList cards READ cards CONSTANT)
    Q_PROPERTY(QVariantList rows READ rows NOTIFY valuesChanged)
    Q_PROPERTY(bool xboxNoTriggers READ xboxNoTriggers CONSTANT)
    Q_PROPERTY(bool rawInputOffered READ rawInputOffered CONSTANT)
    Q_PROPERTY(bool sw2Available READ sw2Available CONSTANT)
    Q_PROPERTY(bool sw2Connected READ sw2Connected CONSTANT)
    Q_PROPERTY(QString sw2StatusSummary READ sw2StatusSummary CONSTANT)
    Q_PROPERTY(QVariantList sw2Tests READ sw2Tests CONSTANT)
    Q_PROPERTY(QVariantMap sw2Settings READ sw2Settings CONSTANT)
    Q_PROPERTY(QVariantList sw2Finders READ sw2Finders CONSTANT)

public:
    explicit FakeHdRumble(QObject* parent = nullptr);

    bool library_loaded{};
    QString library_status{QStringLiteral("missing")};
    QString library_file_name{QStringLiteral("renhdrum.dll")};
    QString library_found_version{QStringLiteral("unknown")};
    QString library_required_version{QStringLiteral("0.9.3")};
    QString library_names{
        QStringLiteral("<b>renhdrum.dll</b> (Linux: librenhdrum.so, macOS: librenhdrum.dylib)")};
    bool controller_connected{};
    QVariantList card_list;
    QVariantList row_list;

    [[nodiscard]] bool libraryLoaded() const {
        return library_loaded;
    }
    [[nodiscard]] QString libraryStatus() const {
        return library_status;
    }
    [[nodiscard]] QString libraryFileName() const {
        return library_file_name;
    }
    [[nodiscard]] QString libraryFoundVersion() const {
        return library_found_version;
    }
    [[nodiscard]] QString libraryRequiredVersion() const {
        return library_required_version;
    }
    [[nodiscard]] QString libraryNames() const {
        return library_names;
    }
    [[nodiscard]] bool controllerConnected() const {
        return controller_connected;
    }
    [[nodiscard]] QVariantList cards() const {
        return card_list;
    }
    [[nodiscard]] QVariantList rows() const {
        return row_list;
    }
    [[nodiscard]] bool xboxNoTriggers() const {
        return false;
    }
    [[nodiscard]] bool rawInputOffered() const {
        return false;
    }
    [[nodiscard]] bool sw2Available() const {
        return false;
    }
    [[nodiscard]] bool sw2Connected() const {
        return false;
    }
    [[nodiscard]] QString sw2StatusSummary() const {
        return {};
    }
    [[nodiscard]] QVariantList sw2Tests() const {
        return {};
    }
    [[nodiscard]] QVariantMap sw2Settings() const {
        return {};
    }
    [[nodiscard]] QVariantList sw2Finders() const {
        return {};
    }

    Q_INVOKABLE void setValue(const QString&, int) {}
    Q_INVOKABLE void setSw2Setting(const QString&, int) {}
    Q_INVOKABLE void runSw2RumbleTest(int) {}
    Q_INVOKABLE void sw2FinderTap(int) {}
    Q_INVOKABLE void sw2FinderHold(int) {}
    Q_INVOKABLE void sw2FinderRing(int) {}
    Q_INVOKABLE void sw2FinderStop() {}
    Q_INVOKABLE void restoreDefaults() {}
    Q_INVOKABLE void testRumble() {}
    Q_INVOKABLE void showSupportedHardware() {}
    Q_INVOKABLE void enableRawInput() {}

signals:
    void valuesChanged();
};

class HdRumbleUiTest : public QObject {
    Q_OBJECT

private slots:
    void missingLibraryShowsMissingMessage();
    void incompatibleLibraryShowsVersionMismatchMessage();
    void loadedLibraryHidesStatusMessages();
};
