#!/bin/sh
# Builds module/frro.jar (classes.dex) from src/hos/Frro.java.
# needs: JDK 11+, dx from Maven Central (com.jakewharton.android.repackaged:dalvik-dx:16.0.1)
#   curl -fsSLo dx.jar https://repo1.maven.org/maven2/com/jakewharton/android/repackaged/dalvik-dx/16.0.1/dalvik-dx-16.0.1.jar
# usage: build.sh <dx.jar>
set -e
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
javac --release 8 -nowarn -d "$tmp" "$here/src/hos/Frro.java"
java -cp "$1" com.android.dx.command.Main --dex --min-sdk-version=26 --output="$here/../module/frro.jar" "$tmp"
rm -rf "$tmp"
echo "$here/../module/frro.jar"
