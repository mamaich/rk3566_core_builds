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

# Pinned (dArkOS, 2026-12-27): 21727fe (2026-12-23), the commit the 1.15 test images were built from.
# The recipe used to build master's head; on 2026-12-27 upstream dropped SDL2 from sa2 (977d361, SDL3
# only, with SDL_ENABLE_OLD_NAMES gone in 02a9d8a) and the build-fix patch no longer applied, which
# would have stopped the image build. A newer commit is a deliberate update (to SDL3), not whatever
# master holds on the build's day.
commit="21727fe017b629d21245af9ac150ab233c97b133"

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
		cp patches/AppleWinsa-patch* AppleWin/.
	  else
		echo " "
		echo "A applewin standalone subfolder already exists.  Stopping here to not impact anything in the folder that may be needed.  If not needed, please remove the applewin folder and rerun this script."
		echo " "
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
             cmake -DCMAKE_BUILD_TYPE=RELEASE -DBUILD_SA2=ON ..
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
	       cp sa2 ../../applewinsa-$bitness/applewin/.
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
