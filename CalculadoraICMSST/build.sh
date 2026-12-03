#!/usr/bin/env bash
# Gera dist/CalculadoraICMSST.exe (Windows, .NET Framework 4.x já incluso no Windows 10/11).
# Requer o compilador Mono:  sudo apt-get install mono-mcs mono-devel
set -euo pipefail
cd "$(dirname "$0")"
API=/usr/lib/mono/4.8-api
REFS="-r:$API/mscorlib.dll -r:$API/System.dll -r:$API/System.Core.dll -r:$API/System.Drawing.dll -r:$API/System.Windows.Forms.dll"

mkdir -p dist build

# 1) Testes do cálculo
mcs -nologo -codepage:utf8 -nostdlib $REFS -out:build/testes.exe \
    src/Num.cs src/Calculo.cs src/Estados.cs testes/Testes.cs
mono build/testes.exe

# 2) Programa
mcs -nologo -codepage:utf8 -nostdlib $REFS -target:winexe -platform:anycpu -optimize+ \
    -win32icon:src/icone.ico -out:dist/CalculadoraICMSST.exe src/*.cs

echo "Gerado: dist/CalculadoraICMSST.exe"
