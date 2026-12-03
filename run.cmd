@echo off
setlocal
set PATH=d:\tools\haxe;d:\tools\hashlink;d:\tools\neko;%PATH%
set HAXE_STD_PATH=d:\tools\haxe\std

if not exist bin mkdir bin
if not exist bin\strike_protocol_dx.hl (
    echo Building DirectX target...
    haxe build.dx.hxml
    if errorlevel 1 exit /b 1
)
hl bin\strike_protocol_dx.hl
