#include <QApplication>
#include <QCommandLineParser>
#include <QDir>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QUrl>

#include <KAboutData>
#include <KCrash>
#include <KLocalizedQmlContext>
#include <KLocalizedString>

#include <clocale>

using namespace Qt::Literals::StringLiterals;

int main(int argc, char *argv[])
{
    // MpvQt renders through an OpenGL framebuffer object, so Qt Quick must use OpenGL
    // (not Vulkan). Has to be set before any window exists.
    QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);

    QApplication app(argc, argv);

    // libmpv parses numbers with the C locale; Qt sets the locale from the environment.
    std::setlocale(LC_NUMERIC, "C");

    // On Plasma the platform theme has already picked the QtQuick style that matches the
    // widget style (org.kde.union, org.kde.breeze, ...). Forcing org.kde.desktop over it
    // renders controls as scaled QStyle pixmaps: blurry at fractional scales and without
    // proper padding or hover/focus states. Only fall back to it when nothing was chosen.
    if (qEnvironmentVariableIsEmpty("QT_QUICK_CONTROLS_STYLE") && QQuickStyle::name().isEmpty()) {
        QQuickStyle::setStyle(u"org.kde.desktop"_s);
    }

    KLocalizedString::setApplicationDomain("qtpotato");

    KAboutData aboutData(u"qtpotato"_s,
                         i18nc("@title", "QtPotato"),
                         QStringLiteral(QTPOTATO_VERSION_STRING),
                         i18n("Video player with subtitle translation"),
                         KAboutLicense::GPL_V3,
                         i18n("© 2026 Tri Vo Khac"));
    aboutData.addAuthor(i18n("Tri Vo Khac"), i18nc("@info:credit", "Author"), QString(), u"https://github.com/vokhactri"_s);
    aboutData.setDesktopFileName(u"dev.trivk.qtpotato"_s);
    const QIcon appIcon = QIcon::fromTheme(u"dev.trivk.qtpotato"_s, QIcon(u":/dev.trivk.qtpotato.svg"_s));
    aboutData.setProgramLogo(appIcon);
    aboutData.setHomepage(u"https://github.com/vokhactri/QtPotato"_s);
    aboutData.setBugAddress("https://github.com/vokhactri/QtPotato/issues");
    aboutData.setOrganizationDomain("trivk.dev");
    KAboutData::setApplicationData(aboutData);
    QApplication::setWindowIcon(appIcon);

    KCrash::initialize();

    QCommandLineParser parser;
    aboutData.setupCommandLine(&parser);
    parser.addPositionalArgument(u"file"_s, i18n("Video file or folder to open"), u"[file]"_s);
    parser.process(app);
    aboutData.processCommandLine(&parser);

    QUrl initialUrl;
    if (const QStringList args = parser.positionalArguments(); !args.isEmpty()) {
        initialUrl = QUrl::fromUserInput(args.first(), QDir::currentPath(), QUrl::AssumeLocalFile);
    }

    QQmlApplicationEngine engine;
    KLocalization::setupLocalizedContext(&engine);
    engine.setInitialProperties({{u"initialUrl"_s, initialUrl}});
    engine.loadFromModule("dev.trivk.qtpotato", "Main");

    if (engine.rootObjects().isEmpty()) {
        return -1;
    }

    return app.exec();
}
