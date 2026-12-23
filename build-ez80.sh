#!/bin/sh
# Usage: build-ez80.sh [tag]   (optional version suffix)
# Override LLVM_PROJECT to build another checkout, or BUILD_DIR to relocate the build.
set -eu

tag=${1-}
case "$tag" in
    [!a-zA-Z0-9]*|*[!a-zA-Z0-9._+-]*) echo "Invalid tag: $tag" >&2; exit 2 ;;
esac
if [ "$#" -gt 1 ]; then
    echo "Usage: $0 [tag]" >&2
    exit 2
fi

root=${LLVM_PROJECT:-"$HOME/source/llvm-project"}
arch=$(uname -m)
case $(uname -s) in
    Darwin) os=macOS ;;
    Linux)
        os=linux
        if [ -r /etc/os-release ]; then
            os=$(. /etc/os-release && printf '%s' "${ID:-linux}")
        fi ;;
    *) echo "Supported hosts are Linux and macOS" >&2; exit 1 ;;
esac
platform=${os}_${arch}
build=${BUILD_DIR:-"$root/build-ez80-$platform"}
archive=ez80-clang_${platform}${tag:+_$tag}.zip

export CC=clang CXX=clang++ CFLAGS=-std=c17 CXXFLAGS=-std=c++17
launcher=
if command -v sccache >/dev/null 2>&1; then
    launcher=sccache
fi
# Avoid Ninja relinking installed tools when CMake cannot detect ELF support.
set --
if [ "$(uname -s)" = Linux ]; then
    set -- -DCMAKE_BUILD_WITH_INSTALL_RPATH=ON
fi
cmake -S "$root/llvm" -B "$build" -G Ninja "$@" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_COMPILER_LAUNCHER="$launcher" \
    -DCMAKE_CXX_COMPILER_LAUNCHER="$launcher" \
    -DLLVM_ENABLE_PROJECTS=clang \
    -DLLVM_TARGETS_TO_BUILD= \
    -DLLVM_EXPERIMENTAL_TARGETS_TO_BUILD=Z80 \
    -DLLVM_TARGET_ARCH=ez80 \
    -DLLVM_PARALLEL_LINK_JOBS=1 \
    -DLLVM_STATIC_LINK_CXX_STDLIB=ON \
    -DLLVM_ENABLE_LTO=OFF \
    -DLLVM_ENABLE_ZSTD=OFF \
    -DLLVM_INCLUDE_EXAMPLES=OFF \
    -DLLVM_INCLUDE_TESTS=OFF \
    -DCLANG_INCLUDE_TESTS=OFF \
    -DBUILD_SHARED_LIBS=OFF \
    -DLLVM_LINK_LLVM_DYLIB=OFF \
    -DCLANG_LINK_CLANG_DYLIB=OFF

cmake --build "$build" --target clang llvm-link --parallel

# Strip only the packaged copies. Start with a fresh ZIP on every run.
stage=$(mktemp -d "$build/package.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
cp "$build/bin/clang" "$stage/ez80-clang"
cp "$build/bin/llvm-link" "$stage/ez80-link"
(
    cd "$stage"
    strip ez80-clang ez80-link
    zip "$archive" ez80-clang ez80-link
)
mv -f "$stage/$archive" "$build/$archive"
printf 'Created %s\n' "$build/$archive"
