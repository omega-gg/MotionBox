SK = $$_PRO_FILE_PWD_/../Sky

SK_CORE       = $$SK/src/SkCore/src
SK_GUI        = $$SK/src/SkGui/src
SK_BARCODE    = $$SK/src/SkBarcode/src
SK_BACKEND    = $$SK/src/SkBackend/src
SK_MEDIA      = $$SK/src/SkMedia/src
SK_MULTIMEDIA = $$SK/src/SkMultimedia/src
SK_TORRENT    = $$SK/src/SkTorrent/src

TARGET = MotionBox

DESTDIR = $$_PRO_FILE_PWD_/bin

contains(QT_MAJOR_VERSION, 4) {
    QT += opengl declarative network script xml xmlpatterns svg

} else:contains(QT_MAJOR_VERSION, 5) {

    QT += opengl quick network xml xmlpatterns svg multimedia

    win32:QT += winextras

    unix:!macx:!ios:!android:QT += x11extras

    android:QT += androidextras
} else {
    QT += opengl quick network xml svg multimedia core5compat

    #----------------------------------------------------------------------------------------------
    # NOTE Qt6.3: We need the widgets for QApplication and QFileDialog(s).

    win32:QT += widgets

    macx:QT += widgets

    unix:!android:QT += widgets
}

greaterThan(QT_MAJOR_VERSION, 4) {
    unix:!macx:!ios:!android:QT += dbus
}

# C++17
contains(QT_MAJOR_VERSION, 4) {
    QMAKE_CXXFLAGS += -std=c++1z
} else {
    CONFIG += c++1z
}

DEFINES += QUAZIP_BUILD \
           SK_CORE_LIBRARY SK_GUI_LIBRARY SK_BARCODE_LIBRARY SK_BACKEND_LIBRARY SK_MEDIA_LIBRARY \
           SK_MULTIMEDIA_LIBRARY SK_TORRENT_LIBRARY \
           SK_CHARSET SK_BACKEND_LOCAL #SK_BACKEND_LOG

win32|macx:contains(QT_MAJOR_VERSION, 6) {
    DEFINES += QWK_CORE_LIBRARY QWK_QUICK_LIBRARY
}

win32-msvc* {
    # libtorrent: This fixes the winsock2 and std::min errors.
    DEFINES += WIN32_LEAN_AND_MEAN NOMINMAX

    # Boost: This prevents an issue with linking
    DEFINES += BOOST_ALL_NO_LIB
}

!win32-msvc*:!ios:!android:DEFINES += CAN_COMPILE_SSE2

#DEFINES += SK_SOFTWARE

win32|macx:contains(QT_MAJOR_VERSION, 6) {
    DEFINES += SK_WINDOW_NATIVE
}

deploy|android {
    DEFINES += SK_DEPLOY

    RESOURCES = dist/qrc/MotionBox.qrc
}

!win32-msvc*:!ios:!android:QMAKE_CXXFLAGS += -msse

unix:QMAKE_LFLAGS += "-Wl,-rpath,'\$$ORIGIN'"

include($$SK/src/Sk.pri)
include(src/global/global.pri)
include(src/controllers/controllers.pri)
include(src/kernel/kernel.pri)
include(src/io/io.pri)
include(src/thread/thread.pri)
include(src/network/network.pri)
include(src/image/image.pri)
include(src/graphicsview/graphicsview.pri)
include(src/declarative/declarative.pri)
include(src/models/models.pri)
include(src/media/media.pri)

contains(DEFINES, SK_VLC) {
    include(src/vlc/vlc.pri)
} else {
    include(src/ffmpeg/ffmpeg.pri)
}

include(src/torrent/torrent.pri)

include(src/3rdparty/qtsingleapplication/qtsingleapplication.pri)
include(src/3rdparty/zlib/zlib.pri)
include(src/3rdparty/quazip/quazip.pri)
include(src/3rdparty/libcharsetdetect/libcharsetdetect.pri)
include(src/3rdparty/zxing-cpp/zxing-cpp.pri)

win32|macx:contains(QT_MAJOR_VERSION, 6) {
    include(src/3rdparty/qwindowkit/qwindowkit.pri)
}

INCLUDEPATH += $$SK/include/SkCore \
               $$SK/include/SkGui \
               $$SK/include/SkBarcode \
               $$SK/include/SkBackend \
               $$SK/include/SkMedia \
               $$SK/include/SkMultimedia \
               $$SK/include/SkTorrent \
               $$SK/include \
               src/controllers \
               src/io

!contains(DEFINES, SK_VLC):INCLUDEPATH += $$SK/include/ffmpeg

unix:contains(QT_MAJOR_VERSION, 4) {
    INCLUDEPATH += $$SK/include/$$QTX \
                   $$SK/include/$$QTX/QtCore \
                   $$SK/include/$$QTX/QtGui \
                   $$SK/include/$$QTX/QtDeclarative
}

greaterThan(QT_MAJOR_VERSION, 4) {
    INCLUDEPATH += $$SK/include/$$QTX \
                   $$SK/include/$$QTX/QtCore \
                   $$SK/include/$$QTX/QtGui \
                   $$SK/include/$$QTX/QtQml \
                   $$SK/include/$$QTX/QtQuick
}

unix:!macx:!ios:!android:greaterThan(QT_MAJOR_VERSION, 4) {
    INCLUDEPATH += $$SK/include/$$QTX/QtDBus
}

win32|macx:contains(QT_MAJOR_VERSION, 6) {
    INCLUDEPATH += $$SK/include/SkGui/QWKCore \
                   $$SK/include/SkGui/QWKCore/private \
                   $$SK/include/SkGui/QWKQuick \
                   $$SK/include/SkGui/QWKQuick/private
}

#win32:contains(QT_MAJOR_VERSION, 5) {
#    LIBS += -lopengl32
#}

contains(DEFINES, SK_VLC) {

    ENGINE = -lvlc

    win32:ENGINE = -llibvlc
} else {
    # NOTE: Our FFmpeg libraries are prefixed with sk beside Qt Multimedia's FFmpeg.

    ENGINE = -lsk-avformat \
             -lsk-avcodec \
             -lsk-avfilter \
             -lsk-avutil \
             -lsk-swscale \
             -lsk-swresample
}

win32:LIBS += -L$$SK/lib $$ENGINE \
              -lmswsock -lws2_32

win32:LIBS += -L$$SK/lib -ltorrent

# Windows dependency for qwindowkit
win32:LIBS += -lgdi32

# Boost dependencies
win32-msvc*:LIBS += Advapi32.lib Iphlpapi.lib

# Windows dependency for ShellExecuteA and SystemParametersInfo
win32-msvc*:LIBS += shell32.lib User32.lib

unix:!ios:!android:LIBS += -L$$SK/lib $$ENGINE \
                           -L$$SK/lib -ltorrent-rasterbar

android:LIBS += -L$$SK/lib/$$ABI $$ENGINE \
                -L$$SK/lib/$$ABI -ltorrent-rasterbar \
                -L$$SK/lib/$$ABI -ltry_signal

unix:!macx:!ios:!android:contains(QT_MAJOR_VERSION, 4) {
    LIBS += -lX11
}

macx {
    PATH=$${DESTDIR}/$${TARGET}.app/Contents/MacOS

contains(DEFINES, SK_VLC) {
    QMAKE_POST_LINK = install_name_tool -change @rpath/libvlccore.dylib \
                      @loader_path/libvlccore.dylib $${DESTDIR}/libvlc.dylib;

    QMAKE_POST_LINK += install_name_tool -change @rpath/libvlc.dylib \
                       @loader_path/libvlc.dylib $$PATH/$${TARGET};
} else {
    QMAKE_POST_LINK = install_name_tool -add_rpath @loader_path $$PATH/$${TARGET};
}

    QMAKE_POST_LINK += install_name_tool -change libtorrent-rasterbar.dylib.2.1.0 \
                       @loader_path/libtorrent-rasterbar.dylib $$PATH/$${TARGET};

contains(DEFINES, SK_VLC) {
    QMAKE_POST_LINK += $${QMAKE_COPY} -r $${DESTDIR}/plugins $$PATH;

    QMAKE_POST_LINK += $${QMAKE_COPY} $${DESTDIR}/libvlc.dylib     $$PATH;
    QMAKE_POST_LINK += $${QMAKE_COPY} $${DESTDIR}/libvlccore.dylib $$PATH;
} else {
    QMAKE_POST_LINK += $${QMAKE_COPY} -P $${DESTDIR}/libsk-* $$PATH;
}
}

macx:ICON = dist/icon.icns

RC_FILE = dist/MotionBox.rc

OTHER_FILES += 3rdparty.sh \
               configure.sh \
               build.sh \
               deploy.sh \
               environment.sh \
               README.md \
               LICENSE.md \
               AUTHORS.md \
               .azure-pipelines.yml \
               .github/workflows/build.yml \
               .appveyor.yml \
               content/text/credits.txt \
               content/generate.sh \
               content/icons.sh \
               content/Main.qml \
               content/StyleApplication.qml \
               content/Splash.qml \
               content/Gui.qml \
               content/AreaContextualApplication.qml \
               content/AreaDrag.qml \
               content/ItemNew.qml \
               content/TextLogo.qml \
               content/BasePanelSettings.qml \
               content/PanelSettingsAction.qml \
               content/PanelSettingsSplit.qml \
               content/PanelSearch.qml \
               content/PanelLibrary.qml \
               content/PanelFolder.qml \
               content/PanelTracks.qml \
               content/PanelPlayer.qml \
               content/PanelBrowse.qml \
               content/PanelRelated.qml \
               #content/PanelCover.qml \
               content/PanelTag.qml \
               content/PanelSettings.qml \
               content/PanelSubtitles.qml \
               content/PanelOutput.qml \
               content/PanelDownloads.qml \
               content/PanelAccount.qml \
               content/PanelEdit.qml \
               content/PanelAdd.qml \
               content/PanelPreview.qml \
               content/PanelAssociate.qml \
               content/PanelCodeInput.qml \
               content/BarWindowApplication.qml \
               content/BarTop.qml \
               content/BarControls.qml \
               content/BarSettings.qml \
               content/ButtonPianoTitle.qml \
               content/ButtonLogo.qml \
               content/ButtonOutput.qml \
               content/ButtonWideSource.qml \
               content/ButtonAction.qml \
               content/ButtonActionFull.qml \
               content/ButtonsAction.qml \
               content/LabelAction.qml \
               content/ButtonSettings.qml \
               content/ButtonSettingsAction.qml \
               content/ButtonSettingsExtra.qml \
               content/ButtonCheckSettings.qml \
               content/ButtonsBrowse.qml \
               content/LineEditSearch.qml \
               content/ListFolder.qml \
               content/ListPlaylist.qml \
               content/ScrollFolder.qml \
               content/ScrollFolderCreate.qml \
               content/ScrollPlaylist.qml \
               content/ScrollPlaylistCreate.qml \
               #content/ComponentDiscover.qml \
               content/ComponentLibraryItem.qml \
               content/ComponentTrack.qml \
               content/ComponentDownload.qml \
               content/ComponentFolder.qml \
               content/ItemDownloadProgress.qml \
               content/PageCamera.qml \
               content/PageTag.qml \
               content/PageGrid.qml \
               content/PageApplication.qml \
               content/BasePageSettings.qml \
               content/PageSettingsProxy.qml \
               content/PageSettingsTorrent.qml \
               content/PageVideo.qml \
               content/PageAdvanced.qml \
               content/PageConsole.qml \
               content/PageAbout.qml \
               content/PageAboutMain.qml \
               content/PageAboutText.qml \
               content/PageAboutCredits.qml \
               content/PageSubtitles.qml \
               content/PageSubtitlesSearch.qml \
               content/PageSubtitlesView.qml \
               content/PageOutput.qml \
               content/PageOutputSettings.qml \
               content/PageOutputAdvanced.qml \
               content/PageDownloads.qml \
               content/PageAccount.qml \
               content/PageAccountLogin.qml \
               content/PageAccountDevice.qml \
               content/PageAccountUser.qml \
               content/PageAmbient.qml \
               content/BaseContextualList.qml \
               content/ContextualFolder.qml \
               content/ContextualTrack.qml \
               content/ContextualTracks.qml \
               content/ContextualTab.qml \
               content/ContextualBrowse.qml \
               content/ContextualTag.qml \
               content/ContextualSettings.qml \
               content/ContextualMode.qml \
               content/BaseContextualLinks.qml \
               content/ContextualSources.qml \
               content/ContextualDownload.qml \
               dist/MotionBox.rc \
               dist/script/start.sh \
               dist/extension/chromium/manifest.json \
               dist/extension/chromium/background.js \
               dist/doc/readme.md \
               dist/doc/shortcuts.md \
               dist/doc/about.md \
               dist/doc/license.md \
               dist/doc/fr/readme.md \
               dist/doc/fr/shortcuts.md \
               dist/doc/fr/about.md \
               dist/changes/1.0.1.md \
               dist/changes/1.1.0.md \
               dist/changes/1.1.1.md \
               dist/changes/1.1.2.md \
               dist/changes/1.2.0.md \
               dist/changes/1.3.0.md \
               dist/changes/1.4.0.md \
               dist/changes/1.5.0.md \
               dist/changes/1.6.0.md \
               dist/changes/1.7.0.md \
               dist/changes/1.8.0.md \
               dist/changes/2.0.0.md \
               dist/changes/3.0.0.md \
               dist/changes/4.0.0.md \
               dist/changes/4.1.0.md \
