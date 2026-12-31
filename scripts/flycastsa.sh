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
# v2.7 with two sets of patches (for 1.17, from the upstream check of 2026-12-30):
# 001-010: christianhaitian's set of 2026-12-27 (rk3566_core_builds 5b65abe, jokubasver's work): the host's
# SDL, an ALSA writer thread with a time stretch (SoundTouch), AICA on a thread of its own, guest memory
# read and written directly by the recompiled code, SH4 registers kept in fixed host registers, the wait
# loops of Windows CE games, on-chip RAM, Vulkan's depth and sorting, OpenGL's draws and presenter. Their
# 011 (other defaults, and the settings in a file of its own, emu-v2.7.cfg) is not taken: this image has
# one Flycast, and its settings and defaults stay.
# 020-027: ours that are not in that set, as up to 1.16 under the numbers 003, 005-008, 011, 013, 014:
# the SDL controller fix, the Atomiswave BIOS of 64 KiB, the ARM7 recompiler's V flag, render-to-texture
# tile clipping and its Vulkan layout, upstream's 7db29cc2f (framebuffer writes by the CPU: Resident
# Evil 2 for Windows CE was black), upstream's 09efa700 (the Vulkan texture uploads' command pool),
# upstream's #2706 (code compiled before Full MMU turned on is thrown away).
# Gone, being in 001-010 in a newer form: EasyCast's idle skip (009) and recompiler side (010) of 1.14,
# and our address table flush (012) of 1.15.
# Built with clang, ThinLTO and their profile (pgo/flycast-v2.7.profdata.xz, made on an RK3566 from
# the 001-011 source; functions our 020-027 change are compiled without it), for the Cortex-A53.
# On an RG52 Mini (2026-12-30/31), against 1.16's build, one pair each, as EmulationStation starts
# the game: Crazy Taxi and Dead or Alive 2 at the same frame rate; Resident Evil 2 (Windows CE) 59.9
# fps against 60.0 with the emulation thread at 28% of a core instead of 87%; an Atomiswave game (Knights
# of Valour) 54.3 fps against 43.8 while it loads; picture and sound in each, no crash. No patch
# touches the save-state code, and a save state made by 1.16's build loads (2026-12-31, Dead or Alive 2:
# "Loaded state ver 854", 60 fps from the first second).
# The set's ALSA writer is not what plays the sound in dArkOS: emu.cfg says "backend = auto" (upstream
# dArkOS's too), and Flycast's auto takes SDL2 when it is built in. Chosen by hand ("backend = alsa") the
# writer holds its tempo near 0.97 and the game runs that much slower on an RG52 Mini (Dead or Alive 2 at
# 57.9 fps against 59.9, Knights of Valour at 56.5 against 58.3; "ALSA: average tempo ..., underruns ..."
# in the journal every five seconds): not a default to change as it is.
TAG="v2.7"
SOUNDTOUCH="b281fda49645c158c2085e1f2e0c3b82c84379ac"

	# flycastsa build
	if [[ "$var" == "flycastsa" || "$var" == "all" ]] && [[ "$bitness" == "64" ]]; then
	 cd $cur_wd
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
	  if [ ! -d "flycast/" ]; then
		git clone https://github.com/flyinghead/flycast.git
		if [[ $? != "0" ]]; then
		  echo " "
		  echo "There was an error while cloning the flycast standalone git.  Is Internet active or did the git location change?  Stopping here."
		  exit 1
		 fi
		cp patches/flycastsa-patch* flycast/.
	  fi

	 cd flycast/
	 git checkout ${TAG}
	 # 2.7's DreamPicoPort-API and tinygettext have submodules of their own
	 git submodule update --init --recursive
	 # patch 001's ALSA backend stretches the sound with SoundTouch
	 if [ ! -d "core/deps/soundtouch" ]; then
	   git clone -q https://github.com/stenzek/soundtouch.git core/deps/soundtouch &&
	   git -C core/deps/soundtouch checkout -q ${SOUNDTOUCH}
	   if [[ $? != "0" ]]; then
	     echo " "
	     echo "There was an error while cloning SoundTouch for flycast standalone.  Stopping here."
	     exit 1
	   fi
	 fi

	 flycastsa_patches=$(find *.patch)

	 if [[ ! -z "$flycastsa_patches" ]]; then
	  for patching in flycastsa-patch*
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

	  xz -dc "${cur_wd}/pgo/flycast-${TAG}.profdata.xz" > "${cur_wd}/flycast/flycast.profdata"
	  if [[ $? != "0" ]]; then
	    echo " "
	    echo "The profile pgo/flycast-${TAG}.profdata.xz could not be unpacked.  Stopping here."
	    exit 1
	  fi

	  cd ..
	  mkdir flycast-build
	  cd flycast-build

	  # CLANG_CC/CLANG_CXX: dArkOS's image build hands in the amd64 build of this clang, mounted
	  # into its arm64 chroot, which runs without qemu (its xtool.sh); the same compiler, so the
	  # same binary. -fuse-ld=lld is in the compile flags too (CMake's checks link with those).
	  cc=${CLANG_CC:-/usr/bin/clang}; cxx=${CLANG_CXX:-/usr/bin/clang++}; llvm_bin=$(dirname $cc)
	  fflags="-O3 -DNDEBUG -march=armv8-a+crc -mtune=cortex-a53 -mno-outline-atomics -fno-plt -fno-strict-aliasing -flto=thin -fuse-ld=lld -Wno-unused-command-line-argument"
	  fflags+=" -fprofile-use=${cur_wd}/flycast/flycast.profdata -mllvm -static-func-full-module-prefix=false"
	  fflags+=" -Wno-profile-instr-unprofiled -Wno-profile-instr-out-of-date -Wno-backend-plugin"
	  cmake -S ../flycast \
	    -DCMAKE_RULE_MESSAGES=OFF \
	    -DCMAKE_VERBOSE_MAKEFILE:BOOL=ON \
	    -DCMAKE_BUILD_TYPE="Release" \
	    -DCMAKE_C_COMPILER=$cc -DCMAKE_CXX_COMPILER=$cxx \
	    -DCMAKE_C_COMPILER_TARGET=aarch64-linux-gnu \
	    -DCMAKE_CXX_COMPILER_TARGET=aarch64-linux-gnu \
	    -DCMAKE_AR=$llvm_bin/llvm-ar -DCMAKE_RANLIB=$llvm_bin/llvm-ranlib \
	    -DCMAKE_C_COMPILER_AR=$llvm_bin/llvm-ar -DCMAKE_CXX_COMPILER_AR=$llvm_bin/llvm-ar \
	    -DCMAKE_C_COMPILER_RANLIB=$llvm_bin/llvm-ranlib -DCMAKE_CXX_COMPILER_RANLIB=$llvm_bin/llvm-ranlib \
	    -DCMAKE_C_FLAGS_RELEASE="$fflags" \
	    -DCMAKE_CXX_FLAGS_RELEASE="$fflags" \
	    -DCMAKE_EXE_LINKER_FLAGS=-fuse-ld=lld -DCMAKE_SHARED_LINKER_FLAGS=-fuse-ld=lld \
	    -DARCHITECTURE=arm64 \
	    -DWITH_SYSTEM_ZLIB=ON \
	    -DUSE_HOST_LIBZIP=ON \
	    -DUSE_PULSEAUDIO=OFF \
	    -DUSE_OPENMP=ON \
	    -DUSE_VULKAN=ON \
	    -DUSE_HOST_SDL=ON \
	    -DUSE_GLES2=OFF \
	    -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
	    -DUSE_GLES=ON -B .

	  make -j$(nproc)

	  if [[ $? != "0" ]]; then
		echo " "
		echo "There was an error while building the newest flycast standalone emulator.  Stopping here."
		exit 1
	  fi

	  $llvm_bin/llvm-strip flycast || strip flycast

	  if [ ! -d "../flycastsa-$(getconf LONG_BIT)/" ]; then
		mkdir -v ../flycastsa-$(getconf LONG_BIT)
	  fi

	  cp flycast ../flycastsa-$(getconf LONG_BIT)/flycast

	  echo " "
	  echo "Flycast standalone has been created and has been placed in the rk3566_core_builds/flycastsa-$(getconf LONG_BIT) subfolder"
	fi
