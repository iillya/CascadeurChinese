@echo off
setlocal
set "ROOT=%~dp0.."
set "QT=%~1"
if not defined QT exit /b 2
set "MODE=%~2"
if not defined MODE set "MODE=late"
set "DELAY=%~3"
if not defined DELAY set "DELAY=0"
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul
if errorlevel 1 exit /b 1
set "OUT=%ROOT%\build\runtime-load-qt6"
if not exist "%OUT%" mkdir "%OUT%"
cl /nologo /EHsc /std:c++17 /Zc:__cplusplus /permissive- /O2 /W4 /WX /utf-8 /MD /DQT_NO_DEBUG ^
 /external:I"%QT%\include" /external:W0 "%ROOT%\source\analysis\runtime_load_test.cpp" ^
 /Fo"%OUT%\test.obj" /Fe:"%OUT%\test.exe" ^
 /link /LIBPATH:"%QT%\lib" Qt6Core.lib Qt6Gui.lib Qt6Qml.lib Qt6Quick.lib user32.lib
if errorlevel 1 exit /b 1
set "PATH=%QT%\bin;%PATH%"
set "QT_PLUGIN_PATH=%QT%\plugins"
set "QML2_IMPORT_PATH=%QT%\qml"
set "QML_IMPORT_PATH=%QT%\qml"
set "QT_QPA_PLATFORM=offscreen"
set "QT_QUICK_BACKEND=software"
set "QSG_RENDER_LOOP=basic"
"%OUT%\test.exe" "%ROOT%\build\out\CascadeurChineseHook.dll" "%MODE%" "%DELAY%"
exit /b %errorlevel%
