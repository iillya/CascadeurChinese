// Actual packaged DLL acceptance in an isolated, offscreen Qt Quick process.
// Frames below belong only to this synthetic window, never the user's desktop.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <QtCore/QElapsedTimer>
#include <QtCore/QFileInfo>
#include <QtCore/QStandardPaths>
#include <QtGui/QFontMetrics>
#include <QtGui/QGuiApplication>
#include <QtGui/QImage>
#include <QtGui/QTextOption>
#include <QtQml/QQmlComponent>
#include <QtQml/QQmlEngine>
#include <QtQuick/QQuickWindow>
#include <cstdio>
#include <cstdlib>
#include <memory>

#define CHECK(x) do { if (!(x)) { std::fprintf(stderr,"FAIL %d: %s\n",__LINE__,#x); return 1; } } while(false)

int main(int argc, char** argv) {
    QStandardPaths::setTestModeEnabled(true);
    CHECK(argc >= 3);
    const QByteArray mode = argv[2];
    const DWORD delay = argc > 3 ? DWORD(std::strtoul(argv[3], nullptr, 10)) : 200;
    const QFileInfo hook(QString::fromLocal8Bit(argv[1]));
    const std::wstring path = hook.absoluteFilePath().toStdWString();
    HMODULE module = nullptr;
    if (mode == "early" || mode == "early-shutdown" || mode == "no-app-exit") {
        module = LoadLibraryW(path.c_str()); CHECK(module);
        Sleep(mode == "early-shutdown" ? 200 : delay);
        if (mode == "no-app-exit") {
            std::printf("PASS Qt %s: actual release DLL before QGuiApplication, process exit while worker waits\n", qVersion());
            return 0;
        }
    }
    auto application = std::make_unique<QGuiApplication>(argc, argv);
    if (mode == "early-shutdown") {
        Sleep(delay); application.reset(); Sleep(250);
        std::printf("PASS Qt %s: early release DLL, QGuiApplication destruction without dispatch, delay=%lu\n",qVersion(),delay);
        return 0;
    }
    auto settle = [](int milliseconds) {
        QElapsedTimer timer; timer.start();
        while(timer.elapsed() < milliseconds) { QCoreApplication::processEvents(); Sleep(5); }
    };
    if (mode == "delayed-gui") {
        module = LoadLibraryW(path.c_str()); CHECK(module); settle(500);
    }
    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(R"QML(
import QtQuick 2.15
import QtQuick.Controls 2.15
ApplicationWindow {
 width: 700; height: 260; visible: true; color: "#303030"
 menuBar: MenuBar { Menu { title: "File" } Menu { title: "Help" } }
 Text { objectName: "label"; text: "File"; x: 10; y: 10; color: "white"; font.pixelSize: 24 }
 TextInput { objectName: "input"; text: "File"; x: 10; y: 80; color: "white"; font.pixelSize: 24 }
 Item {
  property bool blockSelectionFollowing: false
  property bool blockSelectionExpanding: false
  y: 150; width: 300; height: 50
  Text { objectName: "scene"; text: "Armature"; x: 10; color: "white"; font.pixelSize: 24 }
 }
})QML",QUrl("qrc:/acceptance.qml"));
    std::unique_ptr<QObject> object(component.create());
    if(!object) std::fprintf(stderr,"%s\n",qPrintable(component.errorString()));
    auto* window = qobject_cast<QQuickWindow*>(object.get()); CHECK(window);
    if(!module) { module = LoadLibraryW(path.c_str()); CHECK(module); }
    QObject* toggle = nullptr;
    QElapsedTimer timer; timer.start();
    while(!toggle && timer.elapsed()<5000) {
        settle(10); toggle=window->findChild<QObject*>("qt_chinese_language");
    }
    CHECK(toggle);
    auto frame=[&] { settle(30); return window->grabWindow(); };
    const QImage chinese=frame(); CHECK(!chinese.isNull());
    auto* label=window->findChild<QObject*>("label");
    auto* input=window->findChild<QObject*>("input");
    auto* scene=window->findChild<QObject*>("scene");
    CHECK(label && input && scene);
    CHECK(label->property("text").toString()=="File");
    CHECK(input->property("text").toString()=="File");
    CHECK(scene->property("text").toString()=="Armature");
    QFont font; font.setPixelSize(24);
    const QFontMetrics metrics(font); const QFontMetricsF metricsF(font);
    const QString target=QStringLiteral("文件"), source=QStringLiteral("File");
    const int pad=metrics.horizontalAdvance(QStringLiteral("中"))/2;
    const qreal padF=metricsF.horizontalAdvance(QStringLiteral("中"));
    CHECK(metrics.horizontalAdvance(source)==metrics.horizontalAdvance(target)+pad+pad);
    CHECK(qAbs(metricsF.horizontalAdvance(source)-metricsF.horizontalAdvance(target)-padF)<0.01);
    const QTextOption option;
    CHECK(metrics.horizontalAdvance(source,option)==metrics.horizontalAdvance(target,option)+pad+pad);
    CHECK(qAbs(metricsF.horizontalAdvance(source,option)-metricsF.horizontalAdvance(target,option)-padF)<0.01);
    CHECK(QMetaObject::invokeMethod(toggle,"clicked",Qt::DirectConnection));
    const QImage english=frame(); CHECK(!english.isNull() && english!=chinese);
    const int englishWidth=metrics.horizontalAdvance(source);
    CHECK(englishWidth!=metrics.horizontalAdvance(target)+pad+pad);
    // Protected editable and scene-name rows must be identical through toggles.
    CHECK(chinese.copy(0,100,700,130)==english.copy(0,100,700,130));
    CHECK(QMetaObject::invokeMethod(toggle,"clicked",Qt::DirectConnection));
    CHECK(frame()==chinese);
    CHECK(metrics.horizontalAdvance(source)==metrics.horizontalAdvance(target)+pad+pad);
    CHECK(label->property("text").toString()=="File" && input->property("text").toString()=="File");
    CHECK(scene->property("text").toString()=="Armature");
    CHECK(FreeLibrary(module));
    CHECK(GetModuleHandleW(hook.fileName().toStdWString().c_str())==module);
    object.reset(); settle(30);
    std::printf("PASS Qt %s release DLL (%s): GUI initialization, real Quick CN/EN/CN, four width overloads, original source/input/scene, lifetime pin, close\n",qVersion(),mode.constData());
    return 0;
}
