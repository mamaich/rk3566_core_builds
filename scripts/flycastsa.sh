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
# patch 009 (2026-12-17, for 1.14): EasyCast 0.3.2's fast-forward of the Dreamcast SDK's wait loops
# in the arm64 dynarec; the same fps, the SH4 thread at 69% of a core instead of 83% in Crazy Taxi's
# attract mode and 26% instead of 48% on its title screen (FLYCAST_IDLE_SKIP=0 turns it off).
# patch 010 (2026-12-18, for 1.14): EasyCast 0.3.3's SH4 recompiler side (SH4 registers kept in host
# registers, a 4 GiB window over guest RAM, FIPR/FTRV in the JIT, cached MMU pages); the same fps,
# the four cores 22% instead of 30% in Hyper Final Fight 3 and 29% instead of 33% in Crazy Taxi;
# a game's first picture comes about 4 s later.
# patch 011 (2026-12-26, for 1.15): upstream's 7db29cc2f (dev, 2026-09-03), framebuffer writes by the
# CPU watched at the last two framebuffer addresses, a write counted only when it changes the pixel;
# Resident Evil 2's (WinCE) "press A to apply the display mode" screen was black on v2.7, so the
# game went black for good when that screen timed out. v2.7's save-state format is kept.
# patch 012 (2026-12-26, for 1.15): ours, Full MMU (WinCE games): the recompiler's address table is
# flushed by clearing only the entries filled since the last flush, not with memset (32 KiB on each
# address space change, ~2800 a frame); Resident Evil 2's "load game" screen 21 fps instead of 14
# (FLYCAST_LUT_DIRTY=0 turns it off).
# patch 013 (2026-12-26, for 1.15): upstream's 09efa700 (dev, 2026-12-20, EasyCast's #2680): the
# Vulkan texture uploads' command pool keeps its allocations from frame to frame.
# patch 014 (2026-12-27, for 1.15): upstream's #2706 (merged 2026-12-26), its common part: when Full MMU
# turns on during a game (a TLB mapping after MMUCR.AT, KallistiOS homebrew such as the Dreamcast port of
# Super Mario 64), the code compiled before is thrown away, as on the MMUCR write; it ran on untranslated.
TAG="v2.7"

	# flycastsa build
	if [[ "$var" == "flycastsa" || "$var" == "all" ]] && [[ "$bitness" == "64" ]]; then
	 cd $cur_wd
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
	 sed -i 's/\-O[23]/-Ofast/' CMakeLists.txt
	 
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

      if [[ "$0" != *"builds-alt"* ]]; then
        update-alternatives --set gcc "/usr/local/bin/aarch64-linux-gnu-gcc-13"
        update-alternatives --set g++ "/usr/local/bin/aarch64-linux-gnu-g++-13"
        export CPLUS_INCLUDE_PATH=/usr/include/c++/13:/usr/include/c++/13/backward:/usr/local/include/c++/13/aarch64-linux-gnu
      fi

	  cd ..
	  mkdir flycast-build
	  cd flycast-build

	  export CXXFLAGS="${CXXFLAGS} -Wno-error=array-bounds"
	  cmake -S ../flycast \
	    -DCMAKE_RULE_MESSAGES=OFF \
	    -DCMAKE_VERBOSE_MAKEFILE:BOOL=ON \
	    -DCMAKE_BUILD_TYPE="Release" \
	    -DCMAKE_C_FLAGS_RELEASE="-O3 -DNDEBUG -march=armv8-a+crc -mtune=cortex-a53" \
	    -DCMAKE_CXX_FLAGS_RELEASE="-O3 -DNDEBUG -march=armv8-a+crc -mtune=cortex-a53" \
	    -DWITH_SYSTEM_ZLIB=ON \
	    -DUSE_PULSEAUDIO=OFF \
	    -DUSE_OPENMP=ON \
	    -DUSE_VULKAN=ON \
	    -DUSE_HOST_SDL=ON \
	    -DUSE_GLES=ON -B .
	  
	  make -j$(nproc)

	  if [[ $? != "0" ]]; then
        if [[ "$0" != *"builds-alt"* ]]; then
		  update-alternatives --set gcc "/usr/bin/gcc-8"
		  update-alternatives --set g++ "/usr/bin/g++-8"
		  unset CPLUS_INCLUDE_PATH
	    fi
		echo " "
		echo "There was an error while building the newest flycast standalone emulator.  Stopping here."
		exit 1
	  fi

      if [[ "$0" != *"builds-alt"* ]]; then
	    update-alternatives --set gcc "/usr/bin/gcc-8"
	    update-alternatives --set g++ "/usr/bin/g++-8"
	    unset CPLUS_INCLUDE_PATH
      fi

	  strip flycast

	  if [ ! -d "../flycastsa-$(getconf LONG_BIT)/" ]; then
		mkdir -v ../flycastsa-$(getconf LONG_BIT)
	  fi

	  cp flycast ../flycastsa-$(getconf LONG_BIT)/flycast

	  echo " "
	  echo "Flycast standalone has been created and has been placed in the rk3566_core_builds/flycastsa-$(getconf LONG_BIT) subfolder"
	fi
