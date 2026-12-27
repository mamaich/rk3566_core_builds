#!/bin/bash

##################################################################
# Created by Christian Haitian for use to easily update          #
# various standalone emulators, libretro cores, and other        #
# various programs for the RK3326 platform for various Linux     #
# based distributions.                                           #
# See the LICENSE.md file at the top-level directory of this     #
# repository.                                                    #
##################################################################

# PPSSPP 2.x standalone, beside PPSSPP 1.20 (ppsspp.sh): SDL3 instead of SDL2. It needs the image's SDL3
# (dArkOS build_sdl3.sh, before this) and SDL3_ttf, which is built here from its release and kept private
# to the emulator: it goes to /opt/ppsspp2/lib, found through the binary's RPATH.
# Patches: patches/ppsspp2-patch-*, ours for 1.20 ported to 2.0 (001-010) and 011, Smart Auto Frameskip
# from EasyPSP 0.0.5 (artmanul7/easypsp, GPL-2.0-or-later); first of them 000, jokubasver's performance
# patch from christianhaitian's rk3566_core_builds (91a8a17, 2026-12-26): the GE on a thread of its own,
# ARM64 JIT and draw-engine work; its parts left out and the console's numbers are in its header.

cur_wd="$PWD"
bitness="$(getconf LONG_BIT)"
# v2.0.2 (2026-12-22, for 1.15): 203 commits of fixes after v2.0.1 (crashes, Vulkan swapchain recreation);
# the patches apply (006, 008 and 010 with offsets; 011 regenerated on v2.0.2, no fuzz).
TAG="v2.0.2"
SDL_TTF_TAG="release-3.2.2"

	# PPSSPP 2 Standalone build
	if [[ "$var" == "ppsspp2" ]] && [[ "$bitness" == "64" ]]; then
	 cd $cur_wd

	  if [ ! -d "ppsspp2/" ]; then
		git clone --recursive --depth=1 --shallow-submodules https://github.com/hrydgard/ppsspp.git -b ${TAG} ppsspp2 &&
		  git clone --depth=1 https://github.com/libsdl-org/SDL_ttf.git -b ${SDL_TTF_TAG} ppsspp2/SDL_ttf

		if [[ $? != "0" ]]; then
		  echo " "
		  echo "There was an error while cloning PPSSPP ${TAG} or SDL_ttf ${SDL_TTF_TAG}.  Is Internet active or did the git location change?  Stopping here."
		  exit 1
		fi
		cp patches/ppsspp2-patch* ppsspp2/.
	  else
		echo " "
		echo "A ppsspp2 subfolder already exists.  Stopping here to not impact anything in the folder that may be needed.  If not needed, please remove the ppsspp2 folder and rerun this script."
		echo " "
		exit 1
	  fi

	 # Ensure dependencies are installed and available
     neededlibs=( git clang cmake libudev-dev libdrm-dev zlib1g-dev pkg-config libasound2-dev libfreetype6-dev libfontconfig-dev )
     updateapt="N"
     for libs in "${neededlibs[@]}"
     do
          dpkg -s "${libs}" &>/dev/null
          if [[ $? != "0" ]]; then
           if [[ "$updateapt" == "N" ]]; then
            apt-get -y update
            updateapt="Y"
           fi
           apt-get -y install "${libs}"
           if [[ $? != "0" ]]; then
            echo " "
            echo "Could not install needed library ${libs}.  Stopping here so this can be reviewed."
            exit 1
           fi
          fi
     done
	 if [ ! -f /usr/lib/aarch64-linux-gnu/cmake/SDL3/SDL3Config.cmake ]; then
		echo " "
		echo "PPSSPP 2 needs SDL3 (dArkOS build_sdl3.sh).  Stopping here."
		exit 1
	 fi

	 cd ppsspp2

	 # SDL3_ttf: FreeType from the system, no HarfBuzz or plutosvg (PPSSPP draws plain UI text with it).
	 # Installed into a prefix of its own, so the image gets the library only, beside PPSSPP.
	 cmake -S SDL_ttf -B SDL_ttf/build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PWD/sdl3ttf" \
		-DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_C_FLAGS="-O2 -mcpu=cortex-a53" -DBUILD_SHARED_LIBS=ON \
		-DSDLTTF_VENDORED=OFF -DSDLTTF_HARFBUZZ=OFF -DSDLTTF_PLUTOSVG=OFF -DSDLTTF_SAMPLES=OFF -DSDLTTF_INSTALL=ON &&
	   cmake --build SDL_ttf/build -j$(nproc) && cmake --install SDL_ttf/build
	 if [[ $? != "0" ]]; then
		echo " "
		echo "There was an error while building SDL3_ttf.  Stopping here."
		exit 1
	 fi

	 for patching in ppsspp2-patch*
	 do
		   patch -Np1 < "$patching"
		   if [[ $? != "0" ]]; then
			echo " "
			echo "There was an error while applying $patching.  Stopping here."
			exit 1
		   fi
		   rm "$patching"
	 done

	  # The compiler and flags of ppsspp.sh (clang, -Ofast, no stack protector or fortify). SDL3_ttf's headers
	  # by hand: CMake gives them to PPSSPPSDL only, and Common includes SDL3_ttf/SDL_ttf.h too.
	  mkdir build
	  cd build
	  cmake -DUSING_EGL=OFF \
		-DCMAKE_BUILD_TYPE=Release \
		-DUSING_GLES2=ON \
		-DUSE_FFMPEG=YES \
		-DUSE_SYSTEM_FFMPEG=NO \
		-DUSE_SYSTEM_LIBPNG=OFF \
		-DCMAKE_PREFIX_PATH="$PWD/../sdl3ttf" \
		-DCMAKE_SKIP_BUILD_RPATH=ON \
		-DCMAKE_EXE_LINKER_FLAGS="-Wl,-rpath,/opt/ppsspp2/lib" \
		-DUSE_VULKAN_DISPLAY_KHR=ON \
		-DVULKAN=ON \
		-DEGL_NO_X11=1 \
		-DMESA_EGL_NO_X11_HEADERS=1 \
		-DUSING_X11_VULKAN=OFF \
		-DUSE_WAYLAND_WSI=OFF \
		-DUSING_FBDEV=ON \
		-DCMAKE_C_COMPILER=/usr/bin/clang \
		-DCMAKE_CXX_COMPILER=/usr/bin/clang++ \
		-DCMAKE_C_FLAGS="-Ofast -fno-tree-slp-vectorize -D_NDEBUG -march=armv8-a+crc -mtune=cortex-a53 -ftree-vectorize -funsafe-math-optimizations -fno-stack-protector -U_FORTIFY_SOURCE -I$PWD/../sdl3ttf/include" \
		-DCMAKE_CXX_FLAGS="-Ofast -fno-tree-slp-vectorize -D_NDEBUG -march=armv8-a+crc -mtune=cortex-a53 -ftree-vectorize -funsafe-math-optimizations -fpermissive -fno-stack-protector -U_FORTIFY_SOURCE -I$PWD/../sdl3ttf/include" \
		-DUSE_MINIUPNPC=OFF \
		-DUSING_QT_UI=OFF \
		-DUSE_DISCORD=OFF ../.
	  make -j$(nproc) PPSSPPSDL

	  if [[ $? != "0" ]]; then
		echo " "
		echo "There was an error while building PPSSPP ${TAG}.  Stopping here."
		exit 1
	  fi

	  strip PPSSPPSDL
	  echo " "
	  echo "PPSSPPSDL ${TAG} has been built in ppsspp2/build, SDL3_ttf in ppsspp2/sdl3ttf/lib"

	fi
