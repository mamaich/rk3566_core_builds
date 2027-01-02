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

# Pinned (dArkOS, 2026-12-27). The recipe used to build master's head; on 2026-12-27 upstream made sa2
# SDL3-only (977d361 "sa2: drop SDL2", 02a9d8a) and the SDL2-era build-fix patch no longer applied. The
# owner: take it as its author has it. So 27fb3fb (master of 2026-12-27) on the image's real SDL3
# (dArkOS build_sdl3.sh, which runs before this now) with SDL3_image, which sa2 needs (the embedded
# bitmaps) and the image does not have: built here from its release with no external image libraries
# (BMP and the rest built in, PNG and JPEG by stb) and kept private to sa2 in /opt/applewin/lib, found
# through its RUNPATH. No patch of ours is needed at this commit. A newer commit is a deliberate update.
# master of 2026-12-30 (4271373), 6 commits after 27fb3fb (the upstream check of 2026-12-30): AppleWin's
# SSI263 speech chip made faster, a missing header. On an RG52 Mini (2026-12-31), the DOS 3.3 master disk
# as ES starts it, one pair: 60 fps with either, the same picture, sa2 at 33 % of a core against 48 %.
# master of 2027-01-01 (2f7570f), 17 commits after 4271373 (the upstream check of 2027-01-01, the owner:
# take them in 1.17): AppleWin 1.33's Appletini card for slot 7, a save state named by the disk in the
# drive, the auxiliary slot's banks in an old state, compiler fixes.
# master of 2027-01-01 (0e2da97), 5 commits after 2f7570f (the upstream check of 2027-01-02, the owner:
# take it in 1.17): vsync set through the renderer that is in use, a timer when there is none.
commit="0e2da973011e30613e66e30add025a91a62ff655"
SDL_IMAGE_TAG="release-3.4.10"

	# applewin standalone package
	if [[ "$var" == "applewinsa" ]] && [[ "$bitness" == "64" ]]; then
	 cd $cur_wd

	  # Now we'll start the clone and build of applewin
	  if [ ! -d "AppleWin/" ]; then
		git clone --recursive https://github.com/audetto/AppleWin.git

		if [[ $? != "0" ]]; then
		  echo " "
		  echo "There was an error while cloning the applewin standalone git.  Is Internet active or did the git location change?  Stopping here."
		  exit 1
		fi
		git clone --depth=1 https://github.com/libsdl-org/SDL_image.git -b ${SDL_IMAGE_TAG} AppleWin/SDL_image
		if [[ $? != "0" ]]; then
		  echo " "
		  echo "There was an error while cloning SDL_image ${SDL_IMAGE_TAG}.  Is Internet active or did the git location change?  Stopping here."
		  exit 1
		fi
		ls patches/AppleWinsa-patch* > /dev/null 2>&1 && cp patches/AppleWinsa-patch* AppleWin/.
	  else
		echo " "
		echo "A applewin standalone subfolder already exists.  Stopping here to not impact anything in the folder that may be needed.  If not needed, please remove the applewin folder and rerun this script."
		echo " "
		exit 1
	  fi

	 # sa2 is SDL3-only: the image's SDL3 (dArkOS build_sdl3.sh) has to be in /usr already
	 if [ ! -f /usr/lib/aarch64-linux-gnu/cmake/SDL3/SDL3Config.cmake ]; then
		echo " "
		echo "No SDL3 in /usr (dArkOS build_sdl3.sh builds it before this).  Stopping here."
		exit 1
	 fi

	 # Ensure dependencies are installed and available
     neededlibs=( libyaml-dev libminizip-dev )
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

	 cd AppleWin
	 git checkout $commit && git submodule update --init --recursive
	 if [[ $? != "0" ]]; then
		echo " "
		echo "There was an error while checking out applewin at $commit.  Stopping here."
		exit 1
	 fi

	 # SDL3_image, private to sa2: no external image libraries (AVIF, JPEG XL, TIFF, WebP off; stb for PNG/JPEG)
	 cmake -S SDL_image -B SDL_image/build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PWD/sdl3image" \
		-DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_C_FLAGS="-O2 -mcpu=cortex-a53" -DBUILD_SHARED_LIBS=ON \
		-DSDLIMAGE_VENDORED=OFF -DSDLIMAGE_BACKEND_STB=ON -DSDLIMAGE_AVIF=OFF -DSDLIMAGE_JXL=OFF \
		-DSDLIMAGE_TIF=OFF -DSDLIMAGE_WEBP=OFF -DSDLIMAGE_SAMPLES=OFF -DSDLIMAGE_TESTS=OFF -DSDLIMAGE_INSTALL=ON &&
	   cmake --build SDL_image/build -j$(nproc) && cmake --install SDL_image/build
	 if [[ $? != "0" ]]; then
		echo " "
		echo "There was an error while building SDL3_image.  Stopping here."
		exit 1
	 fi
	 
	 applewinsa_patches=$(find *.patch)
	 
	 if [[ ! -z "$applewinsa_patches" ]]; then
	  for patching in AppleWinsa-patch*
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
             update-alternatives --set gcc "/usr/local/bin/gcc"
             update-alternatives --set g++ "/usr/local/bin/g++"
	   fi
           if [ ! -d "build" ]; then
             mkdir build
             cd build
             cmake -DCMAKE_BUILD_TYPE=RELEASE -DBUILD_SA2=ON -DCMAKE_PREFIX_PATH="$PWD/../sdl3image" \
               -DCMAKE_SKIP_BUILD_RPATH=ON -DCMAKE_EXE_LINKER_FLAGS="-Wl,-rpath,/opt/applewin/lib" ..
             if [[ $? != "0" ]]; then
		       echo " "
		       echo "There was an error that occured while verifying the necessary dependancies to build the applewin standalone.  Stopping here."
               exit 1
             fi
           fi

           make -j$(nproc)

           if [[ $? != "0" ]]; then
	     echo " "
             if [[ "$0" != *"builds-alt"* ]]; then
               update-alternatives --set gcc "/usr/bin/gcc-8"
               update-alternatives --set g++ "/usr/bin/g++-8"
	     fi
	     echo "There was an error that occured while making the applewin standalone.  Stopping here."
             exit 1
           fi
	   if [[ "$0" != *"builds-alt"* ]]; then
             update-alternatives --set gcc "/usr/bin/gcc-8"
             update-alternatives --set g++ "/usr/bin/g++-8"
	   fi
           strip sa2

           if [ ! -d "../../applewinsa-$bitness/" ]; then
		     mkdir -v ../../applewinsa-$bitness
	       fi

	       mkdir ../../applewinsa-$bitness/applewin
	       mkdir ../../applewinsa-$bitness/bin
	       mkdir ../../applewinsa-$bitness/resource
	       mkdir ../../applewinsa-$bitness/lib
	       cp sa2 ../../applewinsa-$bitness/applewin/.
	       cp -L ../sdl3image/lib/libSDL3_image.so.0 ../../applewinsa-$bitness/lib/.
	       cp ../SDL_image/LICENSE.txt ../../applewinsa-$bitness/SDL3_image-LICENSE.txt
	       cp -R ../bin/* ../../applewinsa-$bitness/bin/.
	       cp -R ../resource/* ../../applewinsa-$bitness/resource/.
	       if [[ "$0" != *"builds-alt"* ]]; then
	         mkdir ../../applewinsa-$bitness/libs
	         cp /usr/local/lib/aarch64-linux-gnu/libslirp.so.0 ../../applewinsa-$bitness/libs/.
	         cp /usr/lib/aarch64-linux-gnu/libboost_program_options.so.1.67.0 ../../applewinsa-$bitness/libs/.
                 tar -zchvf ../../applewinsa-$bitness/applewinsa_pkg_$(git rev-parse HEAD | cut -c -7).tar.gz ../../applewinsa-$bitness/applewin/sa2 ../../applewinsa-$bitness/libs/ ../../applewinsa-$bitness/bin/ ../../applewinsa-$bitness/resource/
	       fi

	       echo " "
	       echo "The applewin standalone executable has been created and has been placed in the rk3566_core_builds/applewinsa-$bitness subfolder"

	fi
