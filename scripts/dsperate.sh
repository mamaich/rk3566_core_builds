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
# Pinned (dArkOS): a newer upstream commit is a deliberate update, not whatever
# main is on the day of a build. e04b806 was the one 1.3 to 1.4 shipped; f608b4c
# (2026-10-31) was tried on the dual-boot card: the ARM9 IPC FIFO delivered at
# send time, the lean rasterizer's attributes as the DS has them, the frontend no
# longer realtime, scanout buffers off CMA where the display has an IOMMU.
# v3.2.0 (f8a575f, 2026-11-02): refreshed PGO profiles, 3D fixes (W-buffered depth
# in the GLES raster, the span walk before the submit for capture frames), the
# enhanced anti-aliasing mode by default, builds with GCC 8.
# v3.3.0 (99618eb, 2026-11-04): PGO profiles refreshed, the Vulkan pipeline cache kept
# between runs, 4x MSAA for video.aa on the GPU raster, DS_MSAA_SHARP.
# main a165843 (2026-11-07), 8 commits after v3.3.0: a menu language setting and gettext
# catalogs, menu glyphs for Cyrillic/CJK from the built-in DSi fonts, a firmware.bin of no real
# size refused (touch calibration no longer collapses to 0,0), dma-buf pitch padded to 64 bytes.
# main ff08a3c (2026-11-08), v3.4.0 (aabc4b0) and 6 commits after it: PGO profiles refreshed,
# incremental VRAMCNT remap, bilinear/seam blend/chunky on the GPU presenters, colour correction
# (video.colour nds/nds_lite) on the Vulkan present's thread; then the ARM9 stopped in system
# sleep, a paused game's emulation thread out of the real-time class, SIGINT and SIGTERM to one
# waiting thread, rcheevos reset with the power-off reboot, Release by default, zh_CN.
# main 0688b41 (2026-11-09), v3.4.1 (add9693) and 6 commits after it: PGO profiles refreshed, the
# display-engine framebuffers cleared before the UI's layer returns, DS_CHEEVOS_HOST; then
# writes to VCOUNT honoured (local wireless: a guest's frames line up with the host's, one MP
# exchange per frame), a --lan-join guest keeps trying until its host answers, the LAN MP wait
# configurable.
# v3.5.0 (3a2bcd2, 2026-11-20), 17 commits after 0688b41: GPU 3D at 1x, 2x and 4x merged by
# the present, the RGA present gone, the KMS sink turning the picture itself where SDL reports
# the panel turned (by 270 unless DS_ROTATE says otherwise: nds.sh sets 90 on the RG52 Mini's
# panel, whose picture came out upside down), notices while GPU shaders compile, PGO profiles
# refreshed. Diddy Kong Racing DS: 59.9 fps, the CPU at 18% of the four cores against 29% (2026-11-21).
# v4.0.2 (70af4fc, 2026-11-24), v4.0.0 and v4.0.1 and 122 commits after v3.5.0: saves, states and the config
# written to a temporary file and renamed into place (a .sav that cannot be read stops the launch), NAND
# saves (WarioWare: D.I.Y.), DeSmuME .dsv saves used as they are, the motion accessories, the DSi's sound
# processor and cameras, DSi-enhanced cards (off by default), a turbo CPU timing, recompiler and hardware
# accuracy fixes, the GPU 3D rasters' cracks filled, faster DSi Menu launches and video memory remaps, a
# hardware audio filter and a plain small screen as options, sound back after its device returns (HDMI),
# PGO profiles refreshed; FAAD2 and teakra vendored. Nothing new is linked; our patch applies with an
# offset; the config keys we set are unchanged. Diddy Kong Racing DS: 60 fps, the CPU at 25% of the four
# cores against 28% with v3.5.0 (2026-11-25).
# v4.6.0 (6e87946, 2026-12-13), for 1.14 (the owner, 2026-12-17: take the light updates).
commit="6e87946d10732cd6d56b6399bdf4d53029086b42"

	# DSperate Standalone build
	if [[ "$var" == "dsperate" ]]  && [[ "$bitness" == "64" ]]; then
	 cd $cur_wd

	  # Now we'll start the clone and build of dsperate
	  if [ ! -d "DSperate/" ]; then
		git clone --recursive https://github.com/beebono/DSperate.git

		if [[ $? != "0" ]]; then
		  echo " "
		  echo "There was an error while cloning the dsperate standalone git.  Is Internet active or did the git location change?  Stopping here."
		  exit 1
		fi
		cp patches/dsperate-patch* DSperate/.
	  else
		echo " "
		echo "A dsperate subfolder already exists.  Stopping here to not impact anything in the folder that may be needed.  If not needed, please remove the dsperate folder and rerun this script."
		echo " "
		exit 1
	  fi

	 cd DSperate
	 git checkout $commit && git submodule update --init --recursive
	 if [[ $? != "0" ]]; then
		echo " "
		echo "There was an error while checking out dsperate at $commit.  Stopping here."
		exit 1
	 fi

	 dsperate_patches=$(find *.patch)

	 if [[ ! -z "$dsperate_patches" ]]; then
	  for patching in dsperate-patch*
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

           cmake -DDSPERATE_TESTS=OFF \
                 -DDSPERATE_HEADLESS=OFF \
                 -DDSPERATE_WAYLAND=OFF \
                 -DDSPERATE_PGO=use --preset host
           cmake --build --preset host -j$(nproc)

           if [[ $? != "0" ]]; then
		     echo " "
		     echo "There was an error that occured while making the dsperate standalone.  Stopping here."
              exit 1
           fi

           strip build/host/src/frontend/sdl/dsperate

           if [ ! -d "../dsperate-$bitness/" ]; then
	         mkdir -v ../dsperate-$bitness
           fi

	   cp build/host/src/frontend/sdl/dsperate ../dsperate-$bitness/.

	   echo " "
	   echo "The dsperate executable has been created and has been placed in the rk3566_core_builds/dsperate-$bitness subfolder"

	fi
