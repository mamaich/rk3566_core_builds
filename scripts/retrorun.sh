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
# 3.2.5 and one after (4eeeedd, 2026-11-05): OSD themes, native GO2 CRT/scanline/aspect fixes,
# faster software scanline uploads, Flycast LE profiles, SDL controls and loading screen fixed
# 3.2.6 and one after (9d9c220, 2026-12-30), 13 commits after 4eeeedd (the upstream check of 2026-12-30):
# threaded N64 input and a clean native shutdown, DOSBox Pure's options and audio start, GO2 portrait
# viewports and MAME's internal rotation, ARM64 SIMD registers kept across a core's frame call, the panel's
# rotation kept out of save-state previews, a question before a resume. Its new Vulkan path is a build
# option (VULKAN=1) this recipe does not set. Both patches apply (0002 with offsets). On an RG52 Mini
# (2026-12-31), Dead or Alive 2 in flycast, one pair: 57.2 fps against 56.8 for 4eeeedd, the picture the
# right way up on the panel. On HDMI the picture was turned by 90 degrees with either, the turn of patch
# 0002 being the panel's. Patch 0003 (2026-12-31): with a connected HDMI connector the RG52 Mini counts as a
# device with a landscape scanout and the half turn is left out. On a TV, Dead or Alive 2, one pair: turned
# with 9d9c220 as it was, upright with the patch, 58.8 fps against 58.5; on the panel 58.6 against 58.7, the
# same picture (dArkOS docs/KNOWN-ISSUES.md, "retrorun on a TV").
# master of 2026-12-31 (2e2ca9f), 2 commits after 9d9c220 (the upstream check of 2027-01-01, the owner: take
# them in 1.17): the audio thread's buffers allocated once, and a Vulkan renderer for Flycast behind the
# build option this recipe does not set.
commit="2e2ca9fe66d3b6df2b23ee5d9230be2ce5639683"

	# Retrorun build
	if [[ "$var" == "retrorun" ]]; then
	 cd $cur_wd
	  if [ ! -d "retrorun/" ]; then
		git clone --recursive https://github.com/navy1978/retrorun.git
		if [[ $? != "0" ]]; then
		  echo " "
		  echo "There was an error while cloning the retrorun git.  Is Internet active or did the git location change?  Stopping here."
		  exit 1
		fi
		cp patches/retrorun-patch* retrorun/.
	  fi
	fi

	 cd retrorun/
	 # The pin above is what is built: master moves under the patches.
	 git checkout -f ${commit} && git submodule update --init --recursive
	 if [[ $? != "0" ]]; then
	   echo " "
	   echo "There was an error while checking out retrorun ${commit}.  Stopping here."
	   exit 1
	 fi

	 retrorun_patches=$(find *.patch)
	 
	 if [[ ! -z "$retrorun_patches" ]]; then
	  for patching in retrorun-patch*
	  do
	        if [[ $patching == *"miniloong"* ]]; then
	          echo " "
	          echo "Skipping the $patching for now and making a note to apply that later"
	          sleep 3
	          retrorun_miniloongpatch="yes"
	        else
		   patch -Np1 < "$patching"
		   if [[ $? != "0" ]]; then
			echo " "
			echo "There was an error while applying $patching.  Stopping here."
			exit 1
		   fi
		   rm "$patching" 
		fi
	  done
	 fi

	 make config=release -j$(nproc)

	 if [[ $? != "0" ]]; then
		echo " "
		echo "There was an error while building the newest retrorun.  Stopping here."
		exit 1
	 fi

	 strip retrorun

	 if [ ! -d "../retrorun-$bitness/" ]; then
		mkdir -v ../retrorun-$bitness
	 fi

	 cp retrorun ../retrorun-$bitness/retrorun

	 if [[ "$bitness" == "32" ]]; then
		mv ../retrorun-$bitness/retrorun ../retrorun-$bitness/retrorun32
	 fi

	 echo " "
	 if [[ "$bitness" == "32" ]]; then
		echo "retrorun32 has been created and has been placed in the rk3566_core_builds/retrorun-$bitness subfolder"
	 else
		echo "retrorun has been created and has been placed in the rk3566_core_builds/retrorun-$bitness subfolder"
	 fi

          if [[ $retrorun_miniloongpatch == "yes" ]]; then
	      make clean
	      git checkout -f miniloong
    	      for patching in retrorun-patch*
      	      do
       	        #patch -Np1 < "$patching"
       		    if [[ $? != "0" ]]; then
       		      echo " "
       		      echo "There was an error while applying $patching.  Stopping here."
       		      exit 1
       		    fi
       		    rm "$patching"
       	      done

	      make -j$(nproc)

	      if [[ $? != "0" ]]; then
		    echo " "
		    echo "There was an error while building the newest retrorun with the miniloong  patch.  Stopping here."
		    exit 1
	      fi

	      strip retrorun

             if [ ! -d "../retrorun-$bitness/" ]; then
                    mkdir -v ../retrorun-$bitness
             fi

             cp retrorun ../retrorun-$bitness/retrorun-miniloong

             if [[ "$bitness" == "32" ]]; then
                    mv ../retrorun-$bitness/retrorun-miniloong ../retrorun-$bitness/retrorun32-miniloong
             fi

             echo " "
             if [[ "$bitness" == "32" ]]; then
                    echo "retrorun32-miniloong has been created and has been placed in the rk3566_core_builds/retrorun-$bitness subfolder"
             else
                    echo "retrorun-miniloong has been created and has been placed in the rk3566_core_builds/retrorun-$bitness subfolder"
             fi
          fi
