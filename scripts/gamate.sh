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
# rg52mini: christianhaitian's rk3326_core_builds recipe (acb5b63), pinned, built for the Cortex-A53.
# v0.8.0 (2d3672a, 2026-12-12): since v0.7.0 the core carries superwhizkid's own clean-room "SWK"
# BIOS and runs a game without the Bit/UMC BIOS dumps (it uses them when they are in the BIOS
# folder); rg503's build (0cb25eb, 2026-11-21) stops without them. The SWK BIOS is assembled at
# build time: the chroot needs cc65 (build_retroarch.sh installs it) and python3.
commit="2d3672a8777525ad8fac86680cb63738b934e651"

	# superwhizkid libretro core build
	if [[ "$var" == "gamate"  || "$var" == "all" ]] && [[ "$bitness" == "64" ]]; then
	 cd $cur_wd

	  # Now we'll start the clone and build of superwhizkid
	  if [ ! -d "superwhizkid/" ]; then
		git clone --recursive https://github.com/ryanmsartor/superwhizkid.git &&
		git -C superwhizkid checkout -q $commit && git -C superwhizkid submodule update -q --init --recursive
		if [[ $? != "0" ]]; then
		  echo " "
		  echo "There was an error while cloning the superwhizkid libretro git.  Is Internet active or did the git location change?  Stopping here."
		  exit 1
		fi
		cp patches/superwhizkid-patch* superwhizkid/.
	  else
		echo " "
		echo "A superwhizkid subfolder already exists.  Stopping here to not impact anything in the folder that may be needed.  If not needed, please remove the superwhizkid folder and rerun this script."
		echo " "
		exit 1
	  fi

	 cd superwhizkid
	 
	 superwhizkid_core_patches=$(find *.patch)
	 
	 if [[ ! -z "$superwhizkid_core_patches" ]]; then
	  for patching in superwhizkid-patch*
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

	 cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF \
	     -DCMAKE_C_FLAGS="-march=armv8-a+crc -mtune=cortex-a53"
	 cmake --build build --target superwhizkid_libretro -j$(nproc)

	  if [[ $? != "0" ]]; then
		echo " "
		echo "There was an error while building the newest superwhizkid libretro core.  Stopping here."
		exit 1
	  fi

	  strip build/superwhizkid_libretro.so

	  if [ ! -d "../cores$bitness/" ]; then
		mkdir -v ../cores$bitness
	  fi

	  cp build/superwhizkid_libretro.so ../cores$bitness/.
	  cp build/superwhizkid_libretro.info ../cores$bitness/.

	  gitcommit=$(git log | grep -m 1 commit | cut -c -14 | cut -c 8-)
	  echo $gitcommit > ../cores$bitness/superwhizkid_libretro.so.commit
	  
	  echo " "
	  echo "superwhizkid_libretro.so executable has been created and has been placed in the rk3562_core_builds/cores$bitness subfolder"

	fi
