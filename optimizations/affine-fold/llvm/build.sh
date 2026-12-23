#!/bin/sh
# Requires matching LLVM 22 development headers and Clang on Linux.
set -eu
cd "$(dirname "$0")"
: "${CLANG:=clang}" "${CXX:=clang++}" "${LLVM_CONFIG:=llvm-config}"
mkdir -p build
"$LLVM_CONFIG" --version
"$CXX" $("$LLVM_CONFIG" --cxxflags) -O2 -shared -fPIC AffineFold.cpp \
    -o build/AffineFold.so $("$LLVM_CONFIG" --ldflags --libs core passes analysis --system-libs)
"$CLANG" -O3 -fPIC -shared driver.c -o build/driver.so

for source in affine.c skip.cpp; do
    for build in stock plugin; do
        out="build/${source%.*}-$build"
        case "$source" in
            *.cpp) set -- "$CXX" -std=c++17 -O3 -fPIC ;;
            *.c)   set -- "$CLANG" -O3 -fPIC ;;
        esac
        if [ "$build" = plugin ]; then set -- "$@" -fpass-plugin=./build/AffineFold.so; fi
        "$@" -S -emit-llvm "$source" -o "$out.ll"
        "$@" -S "$source" -o "$out.s"
        "$@" -shared "$source" -o "$out.so"
    done
done
