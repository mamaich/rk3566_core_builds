#!/bin/bash

##################################################################
# Created by Christian Haitian for use to easily update          #
# various standalone emulators, libretro cores, and other        #
# various programs for the RK3566 platform for various Linux     #
# based distributions.                                           #
# See the LICENSE.md file at the top-level directory of this     #
# repository.                                                    #
##################################################################

cur_wd="$PWD"
bitness="$(getconf LONG_BIT)"
# master of 2026-11-02 (e8c4246, 16 commits after c4856ead of 2026-10-31), by its
# full id: on the console the ND Demo 49.1 fps against 49.5 for c4856ead, three
# rounds each, within the spread; c4856ead was within 2609a's spread too
# master of 2026-11-04 (584366c, 10 commits after e8c4246)
# master of 2026-11-06 (4a70679, 11 commits after 584366c): bounds on FIFO memory updates
# and on legacy savestate LZO decompression, a monotonic clock for sockets
# master of 2026-11-11 (db2afcb, 15 commits after 4a70679), the owner's word of 2026-11-12, for its
# two CRT post-processing shaders (Sys/Shaders/crt_pi.glsl, made for slow GPUs, and
# crt_lottes_fast.glsl; chosen with PostProcessingShader in GFX.ini). The rest: macOS packaging,
# Skylanders audio, one game's setting, glslang's headers under clang.
# master of 2026-11-21 (b2c2c21, 97 commits after db2afcb): the JIT's icache invalidated only
# on dcbf, an Arm64 emitter fix, EFB/XFB clears faster, interpreter carry fixes, AX surround and
# de-pop fixes, GameCube microphone settings, a hang of quickly stopped games fixed. The ND Demo:
# 50.3 and 50.2 fps against 50.3 and 49.4 for db2afcb, the same picture (2026-11-21).
# master of 2026-12-14 (a33da04, 79 commits after b2c2c21), the owner's word of 2026-12-17 (take if not
# worse): an ARM64 JIT fix (fctiwx NaN), the JIT register cache reworked, evdev polling with poll(),
# NetPlay and BBA bounds checks, a fix of Load State Last N. Master removed the ALSA and PulseAudio
# sound backends, so cubeb is on now (ENABLE_CUBEB, its ALSA backend; ENABLE_ALSA is gone). Cubeb's
# source comes by CMake's FetchContent at configure (github.com/mozilla/cubeb at the commit Dolphin
# names, and its submodules): the build needs the network there too. On an RG52 Mini (2026-12-17),
# both with sound, after a warm-up, 3 rounds: Galaxy 2 from the owner's savestate 25.80 fps against
# 25.93 for b2c2c21, the Soulcalibur II demo with SyncGPU 27.97 against 27.70, the same CPU (40-41%);
# Metroid Prime 27.3 against 27.2, the ND Demo 50.2 / 50.1 against 50.1 / 50.0; sound playing, a clean
# exit on SIGTERM, no GPU faults.
# master of 2026-12-22 (413bd3d, 22 commits after a33da04, for 1.15): bounds checks (BBA's receive ring, DDS
# textures, the traversal server), a bad StereoMode setting falls back to off, Shadow the Hedgehog's bloom
# definitions, the sensor bar at the bottom by default; our patches apply. Built with a33da04's profile
# (below, not trained again): on an RG52 Mini (2026-12-23), after a warm-up, 3 rounds against 1.15's
# a33da04: Metroid Prime 26.77 fps against 26.77, the ND Demo 49.93 against 50.03, the same CPU; sound
# playing, a clean exit on SIGTERM, no GPU faults.
# master of 2026-12-23 (9548f1e, 26 commits after 413bd3d; the upstream check of 2026-12-23, owner: take as
# before): the ARM64 JIT flushes the instruction cache of its far code after the common routines are
# made, a PAL game without PAL60 boots without progressive scan, game settings for a dozen games (No
# More Heroes 2, GoldenEye 007, Finest Hour...); none of the files our patches touch. Built with the same
# profile; not measured on its own: the image's smoke run has the ND Demo (1.15's second test build: 47.9).
# master of 2026-12-27 (53f2f92, 129 commits after 9548f1e; the upstream check of 2026-12-27, the owner: take
# everything, the heavy ones after measuring): x64's JIT and DSP JIT, Android, Qt, bounds checks (FIFO, ELF, disc
# extraction, NetPlay), cleanups. Externals (SDL 3.4.22, lz4, glslang, liblzma, libusb, zlib-ng, gettext) moved
# to CMake's FetchContent: like cubeb they download at configure. Savestates are version 194 (192 before): those
# of 1.14 and of the 1.15 test images do not load (the owner, 2026-12-27: not a concern). Our patches apply.
# Built with the same profile; on an RG52 Mini (2026-12-27), after a warm-up, 2 rounds against 9548f1e: the ND
# Demo 50.1 / 49.3 fps against 50.1 / 49.2, Metroid Prime from boot 37.4 / 37.2 against 37.6 / 37.0, the
# Soulcalibur II demo from boot 36.1 / 36.0 against 36.2 / 36.1, the same CPU; sound playing, no GPU faults.
# OpenGL on the screen (2026-12-30, patches 015 and 016; for dArkOS's panfrost GPU mode, which sets it):
# the backend's context comes from the system's SDL2 (pkg-config sdl2 at configure, libSDL2-2.0.so.0 at
# run time; ENABLE_SDL below is Dolphin's SDL3 controller backend and stays off), and a draw names its
# index range. In the panfrost mode (Mesa 26.3.3) the ND Demo runs at 25.5 fps on OpenGL against 16.4 on
# PanVK, the Soulcalibur II demo at 25.7 against 24.9 with the GPU 45 % busy instead of 98 %. ARM's
# driver on Vulkan is as before (the ND Demo 48.1). The profile below has no OpenGL run in it.
# master of 2026-12-29 (eb28281, 15 commits after 53f2f92; the upstream check of 2026-12-30, for 1.17): DSP
# LLE clean-ups, the broadband adapter's netmask, a libusb include, a CPU feature of Apple's: nothing for
# this console, and none of the files our patches touch. Savestates are version 195 (194 at 53f2f92): those
# of 1.15 and 1.16 do not load (the owner, 2026-12-31: take it, and say so in the README). Built with the
# same profile (2026-12-30); on an RG52 Mini, 2 rounds against 53f2f92: the ND Demo 46.7 / 46.7 fps against
# 47.6 / 46.1.
# master of 2026-12-30 (c0e9ed3), 6 commits after eb28281 (the upstream check of 2027-01-01, the owner: take
# them in 1.17): one change for AMD's Windows driver, one for Android's overlay, watcher by CMake's
# FetchContent like the other externals. The save state version and the files our patches touch stay.
TAG="c0e9ed325a686c258f027355a357ca069d0a6229"
# Built with clang and a profile for its profile-guided optimisation (for 1.13, the owner's word of
# 2026-11-22). The profile: an instrumented build of this recipe, in this tree's path, playing Super
# Mario Galaxy 2 and Metroid Prime from the owner's savestates and the ND Demo from boot (150 s each)
# on an RG52 Mini. Galaxy 2 from its savestate, 2 rounds: gcc (before) 24.1 fps, clang alone 25.2,
# clang with the profile 26.1 (+8%); the Soulcalibur II demo, not in the training: level (27.6 / 27.7).
# File-local functions are named in the profile by the path of their source, so it fits only a build
# in /home/ark/rk3562_core_builds/dolphin (the image build's chroot). A new profile changes these lines
# and with them the recipe's cache key.
# a33da04's profile (2026-12-17): the same three games, trained on this recipe's tree and options.
PGO="pgo/dolphin-a33da04-20261217.profdata.gz"
PGO_SHA256="5ceaba0382b260e488fd63f68c449cbcb6bd4c24038faef346cea6bafc3ff089"
	# dolphin Standalone build
	if [[ "$var" == "dolphinsa" ]] && [[ "$bitness" == "64" ]]; then
	 cd $cur_wd
	  if [ "$(sha256sum ${PGO} | cut -c1-64)" != "${PGO_SHA256}" ]; then
		echo " "
		echo "The dolphin PGO profile ${PGO} is missing or not the one this recipe names.  Stopping here."
		exit 1
	  fi
	  # clang reads the profile (llvm-profdata 19 made it; Debian trixie's clang is 19); lld links
	  # its ThinLTO, llvm-ar archives the bitcode objects
	  if ! dpkg -s clang lld llvm &>/dev/null; then
		apt-get -y update && apt-get -y install clang lld llvm
		if [[ $? != "0" ]]; then
		  echo " "
		  echo "Could not install clang, lld and llvm.  Stopping here."
		  exit 1
		fi
	  fi

	  # Now we'll start the clone and build of dolphin standalone
	  if [ ! -d "dolphin/" ]; then
		git clone https://github.com/dolphin-emu/dolphin

		if [[ $? != "0" ]]; then
		  echo " "
		  echo "There was an error while cloning the dolphin standalone git.  Is Internet active or did the git location change?  Stopping here."
		  exit 1
		fi
		cp patches/dolphinsa-patch* dolphin/.
		gunzip -c ${PGO} > dolphin/dolphin.profdata
	  else
		echo " "
		echo "A dolphin standalone subfolder already exists.  Stopping here to not impact anything in the folder that may be needed.  If not needed, please remove the dolphin standalone folder and rerun this script."
		echo " "
		exit 1
	  fi

	 cd dolphin
	 git checkout ${TAG}
	 git submodule update --init --recursive
	 dolphin_patches=$(find *.patch)

	 if [[ ! -z "$dolphin_patches" ]]; then
	  for patching in dolphinsa-patch*
	  do
		   patch -Np1 < "$patching"
		   if [[ $? != "0" ]]; then
			echo " "
			echo "There was an error while applying $patching.  Stopping here."
			exit 1
		   fi
		   rm "$patching"
	  done
	  fi

           if [ ! -d "build" ]; then
             mkdir build
             cd build

             # CLANG_CC/CLANG_CXX: dArkOS's image build hands in the amd64 build of this clang,
             # mounted into its arm64 chroot, which runs without qemu (its xtool.sh); the same
             # compiler, so the same binary. -fuse-ld=lld is in the compile flags too: CMake's
             # LTO check links its test project with those alone, and bfd ld has no LLVMgold
             # here (the build would go on without LTO).
             cc=${CLANG_CC:-/usr/bin/clang}; cxx=${CLANG_CXX:-/usr/bin/clang++}; llvm_bin=$(dirname $cc)
             dflags="-march=armv8-a -moutline-atomics -fuse-ld=lld -Wno-unused-command-line-argument -fprofile-use=$cur_wd/dolphin/dolphin.profdata -Wno-profile-instr-unprofiled -Wno-profile-instr-out-of-date -Wno-backend-plugin"
             cmake -DCMAKE_C_COMPILER=$cc -DCMAKE_CXX_COMPILER=$cxx \
             -DCMAKE_AR=$llvm_bin/llvm-ar -DCMAKE_RANLIB=$llvm_bin/llvm-ranlib \
             -DCMAKE_C_COMPILER_AR=$llvm_bin/llvm-ar -DCMAKE_CXX_COMPILER_AR=$llvm_bin/llvm-ar \
             -DCMAKE_C_COMPILER_RANLIB=$llvm_bin/llvm-ranlib -DCMAKE_CXX_COMPILER_RANLIB=$llvm_bin/llvm-ranlib \
             -DCMAKE_C_FLAGS="$dflags" -DCMAKE_CXX_FLAGS="$dflags" \
             -DCMAKE_EXE_LINKER_FLAGS=-fuse-ld=lld -DCMAKE_SHARED_LINKER_FLAGS=-fuse-ld=lld \
             -DENABLE_HEADLESS=ON \
             -DENABLE_EGL=ON \
             -DENABLE_EVDEV=ON \
             -DENABLE_TESTS=OFF \
             -DENABLE_LLVM=OFF \
             -DENABLE_ANALYTICS=OFF \
             -DENABLE_X11=OFF \
             -DENABLE_LTO=ON \
             -DENABLE_VULKAN=ON \
             -DENABLE_QT=OFF \
             -DENABLE_NOGUI=ON \
             -DCMAKE_BUILD_TYPE=Release \
             -DDISTRIBUTOR="dArkOS" \
             -DENABLE_CLI_TOOL=OFF \
             -DENABLE_AUTOUPDATE=OFF \
             -DUSE_RETRO_ACHIEVEMENTS=OFF \
             -DUSE_DISCORD_PRESENCE=OFF \
             -DENABLE_DRM=ON \
             -DUSE_MGBA=OFF \
             -DENABLE_SDL=OFF \
             -DUSE_SYSTEM_FMT=OFF \
             -DUSE_SYSTEM_GLSLANG=OFF \
             -DUSE_SYSTEM_XXHASH=OFF \
             -DUSE_UPNP=OFF \
             -DENABLE_CUBEB=ON \
             -DENCODE_FRAMEDUMPS=OFF ..

             if [[ $? != "0" ]]; then
		       echo " "
		       echo "There was an error that occured while verifying the necessary dependancies to build the newest dolphin standalone.  Stopping here."
               exit 1
             fi
           fi

           #if [[ "$0" == *"builds-alt"* ]]; then
             #mkdir -p /opt/dolphin/lib
	     #cp ../../mali/aarch64/libmali-bifrost-g52-g2p0-gbm.so /opt/dolphin/lib/libmali.so
	     #sed -i 's|/usr/local/lib/aarch64-linux-gnu/libGLESv2\.so|/opt/dolphin/lib/libmali.so|g' CMakeCache.txt
             #sed -i 's|/usr/local/lib/aarch64-linux-gnu/libGLESv3\.so|/opt/dolphin/lib/libmali.so|g' CMakeCache.txt
             #sed -i 's|/usr/local/lib/aarch64-linux-gnu/libgbm\.so|/opt/dolphin/lib/libmali.so|g' CMakeCache.txt
             #sed -i 's|/usr/lib/aarch64-linux-gnu/libgbm\.so|/opt/dolphin/lib/libmali.so|g' CMakeCache.txt
             #sed -i 's|/usr/local/lib/aarch64-linux-gnu/libEGL\.so|/opt/dolphin/lib/libmali.so|g' CMakeCache.txt
             #sed -i 's|/usr/lib/aarch64-linux-gnu/libEGL\.so|/opt/dolphin/lib/libmali.so|g' CMakeCache.txt
	   #fi
           make -j$(nproc) dolphin-nogui
           if [[ $? != "0" ]]; then
		     echo " "
		     echo "There was an error that occured while making the dolphin standalone.  Stopping here."
             exit 1
           fi
           strip Binaries/dolphin-emu-nogui

           if [ ! -d "../../dolphinsa$bitness/" ]; then
		     mkdir -v ../../dolphinsa$bitness
	       fi

	       cp Binaries/dolphin-emu-nogui ../../dolphinsa$bitness/dolphin-emu-nogui

	       echo " "
	       echo "The dolphin standalone executable has been created and has been placed in the rk3566_core_builds/dolphinsa$bitness subfolder"

	fi
