#!/bin/sh
# Build the solitaire GDNative library and copy it into bin/ (the
# solitaire_godot3.gdnlib points at res://bin/). The crate lives in
# godot/solitaire_godot3/rust and registers KlondikeCore from one init.
#
# Pass --no-default-features via NO_DEFAULT_FEATURES=1 to build against
# the vendored gdnative_api.json (no Godot 3 binary needed at build
# time); the default features regenerate the API JSON from a GODOT3
# binary.
#
# ./build.sh           host build -> bin/ (dll on Windows; .so elsewhere;
#                      .so lands in bin/arm32/ on a 32-bit ARM host so it
#                      doesn't clobber the 64-bit X11.64 entry)
# ./build.sh --android cross-compile for Android: needs the NDK
#                      (ANDROID_NDK_HOME/ANDROID_NDK_ROOT, else the newest
#                      NDK under the usual SDK dir) and the rust targets
#                      aarch64-linux-android + armv7-linux-androideabi.
#                      Stages .so files under bin/android/<abi>/.
set -eu
cd "$(dirname "$0")"

features=""
if [ "${NO_DEFAULT_FEATURES:-0}" = "1" ]; then
	features="--no-default-features"
fi

# Min SDK the NDK clang wrappers encode in their file name; 21 is the
# first API with 64-bit ABIs and Godot 3.6's floor for arm64.
ANDROID_API="${ANDROID_API:-21}"

find_ndk() {
	for var in ANDROID_NDK_HOME ANDROID_NDK_ROOT ANDROID_NDK; do
		eval "dir=\${$var:-}"
		if [ -n "$dir" ] && [ -d "$dir/toolchains/llvm/prebuilt" ]; then
			echo "$dir"
			return 0
		fi
	done
	# Fall back to the newest NDK installed under an Android SDK.
	for sdk in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" \
		"$HOME/AppData/Local/Android/Sdk" "$HOME/Android/Sdk" \
		"${LOCALAPPDATA:-}/Android/Sdk"; do
		for ndk in "$sdk"/ndk/*; do
			if [ -d "$ndk/toolchains/llvm/prebuilt" ]; then
				echo "$ndk"
				return 0
			fi
		done
	done
	return 1
}

# Paths passed to libclang/cargo must be real OS paths: MSYS-style
# "/c/..." and backslashes both break them. cygpath -m normalizes to
# "C:/..." on Windows hosts and is absent on POSIX ones.
ospath() {
	if command -v cygpath >/dev/null 2>&1; then
		cygpath -m "$1"
	else
		echo "$1"
	fi
}

# The NDK ships a clang driver per ABI+API; Windows hosts get .cmd
# wrappers instead of the POSIX scripts.
clang_driver() {
	local abi="$1" bin_dir="$2" ext=""
	if [ -f "$bin_dir/${abi}${ANDROID_API}-clang.cmd" ]; then
		ext=".cmd"
	fi
	if [ -f "$bin_dir/${abi}${ANDROID_API}-clang$ext" ]; then
		echo "$bin_dir/${abi}${ANDROID_API}-clang$ext"
		return 0
	fi
	return 1
}

build_android() {
	local ndk
	ndk="$(find_ndk)" || {
		echo "error: Android NDK not found - set ANDROID_NDK_HOME" >&2
		exit 1
	}
	ndk="$(ospath "$ndk")"
	local prebuilt
	prebuilt="$(ls -d "$ndk"/toolchains/llvm/prebuilt/*/ | head -1)"
	local cc_arm64 cc_armv7
	cc_arm64="$(clang_driver aarch64-linux-android "$prebuilt/bin")" || {
		echo "error: no aarch64-linux-android${ANDROID_API}-clang in $prebuilt/bin" >&2
		exit 1
	}
	cc_armv7="$(clang_driver armv7a-linux-androideabi "$prebuilt/bin")" || {
		echo "error: no armv7a-linux-androideabi${ANDROID_API}-clang in $prebuilt/bin" >&2
		exit 1
	}
	echo "NDK: $ndk"

	# gdnative-sys' build script locates the NDK itself via
	# ANDROID_SDK_ROOT/ndk/<version>; derive it from the found NDK so
	# bindgen and the linker agree on the same toolchain. Export
	# ANDROID_NDK_VERSION so multi-NDK SDKs pick the same one.
	if [ -z "${ANDROID_SDK_ROOT:-}" ]; then
		case "$(basename "$ndk")" in
		ndk-bundle) ANDROID_SDK_ROOT="$(dirname "$ndk")" ;;
		*) ANDROID_SDK_ROOT="$(dirname "$(dirname "$ndk")")" ;;
		esac
		export ANDROID_SDK_ROOT
	fi
	export ANDROID_NDK_VERSION="$(basename "$ndk")"

	# bindgen drives the host's libclang, which doesn't know the NDK
	# clang's builtin header dir (stdbool.h & friends) - point it there,
	# and pass the ABI's versioned target triple or the NDK sysroot
	# headers bail out on "unversioned target triples".
	local clang_include
	clang_include="$(ls -d "$prebuilt"lib/clang/*/include | head -1)"

	(
		cd rust
		BINDGEN_EXTRA_CLANG_ARGS="--target=aarch64-linux-android$ANDROID_API -I$clang_include" \
		CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER="$cc_arm64" \
			cargo build $features --target aarch64-linux-android
		# armv7's per-ABI sysroot dir is arm-linux-androideabi, not the
		# armv7-linux-androideabi triple gdnative-sys' build script uses.
		BINDGEN_EXTRA_CLANG_ARGS="--target=armv7a-linux-androideabi$ANDROID_API -I$clang_include -I${prebuilt}sysroot/usr/include/arm-linux-androideabi" \
		CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_LINKER="$cc_armv7" \
			cargo build $features --target armv7-linux-androideabi
	)

	mkdir -p bin/android/arm64-v8a bin/android/armeabi-v7a
	cp rust/target/aarch64-linux-android/debug/libsolitaire_godot3.so \
		bin/android/arm64-v8a/
	cp rust/target/armv7-linux-androideabi/debug/libsolitaire_godot3.so \
		bin/android/armeabi-v7a/
	echo "GDNative library copied into bin/android/{arm64-v8a,armeabi-v7a}/."
}

if [ "${1:-}" = "--android" ]; then
	build_android
	exit 0
fi

mkdir -p bin
(
	cd rust
	cargo build $features
)
if [ -f rust/target/debug/solitaire_godot3.dll ]; then
	cp rust/target/debug/solitaire_godot3.dll bin/solitaire_godot3.dll
elif [ -f rust/target/debug/libsolitaire_godot3.so ]; then
	case "$(uname -m)" in
	armv6l|armv7l|armhf)
		# 32-bit ARM (arm32 Pi OS): the gdnlib's X11.32 entry has its
		# own dir so a native build can't clobber the 64-bit .so.
		mkdir -p bin/arm32
		cp rust/target/debug/libsolitaire_godot3.so bin/arm32/libsolitaire_godot3.so
		;;
	*)
		cp rust/target/debug/libsolitaire_godot3.so bin/libsolitaire_godot3.so
		;;
	esac
else
	echo "error: no library produced for solitaire_godot3" >&2
	exit 1
fi
echo "GDNative library copied into bin/."
