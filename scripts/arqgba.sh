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
# rg52mini: pinned (2026-10-28), the build tried on the console
# v1.5 (b1c4a69, 2026-11-08), 60 commits after 20061e2: LCD effects (ghosting, subpixels, grid,
# interlaced rows) on the CPU or in its shaders, cartridge clocks on real or game time, a CPU
# clock option, e-Reader cards and the Game Boy Printer, SRAM for reproduction cartridges'
# images, a JIT fix for ARM code at a halfword address.
# v1.8 (a06ea8c, 2026-11-17), 106 commits after v1.5: core and recompiler changes from
# ratherDashing's 3DS port (built with -fwrapv), states the same on 32 and 64 bits and with
# compiled code or stepping, a Video Threads option, frames fast-forward will not show left
# undrawn, Device Motion for tilt and gyro cartridges, Mega Duck games, Action Replay and
# GameShark cartridges, the recompiler's code memory an eighth of RAM (up to 128 MiB).
# v1.8.1 (df6b263, 2026-11-19), 2 commits after v1.8: the overflows of a timer whose interrupt
# IE leaves out, with its IF bit already set, are quiet. Apotris: 60 fps as on v1.8 (2026-11-21).
# v2.0 (fad6c4b, 2026-11-23), 50 commits after v1.8.1: the recompiler reuses translated blocks of code a
# game copies back into RAM and frees its cache a piece at a time, a CPU Emulation option (recompiler or
# interpreter while a game runs) with the two giving the same states, interrupt and fetch timing fixes, HD
# Affine Backgrounds, layer and sound channel selection, Threaded Video off by default again, Left Stick as
# D-Pad on by default. Apotris: 60 fps, the CPU at 8% of the four cores as with v1.8.1 (2026-11-25).
# v2.4 (57068b1, 2026-12-11), for 1.14: the project is arqGBA now (org Arqulation, the old URL
# redirects; its Arqulators submodule has a URL relative to the clone's, so it is cloned from the new
# one), the core arq_gba_libretro.so and its options arq_gba_* (the same 113 as armgba_*; the update to
# 1.14 renames a user's, ota/hooks/1.14-arq-cores.sh).
# v2.5 (17e84e8, 2026-12-18), 8 commits after v2.4 (the upstream check of 2026-12-20, owner: take the light
# ones): Link Mode's netplay session comes from the shared Arqulators code, the instruction tables are filled
# when the machine is made and not on first use, LCD Ghosting and Interlaced Rows are drawn by the core.
# main 6773f76 (2026-12-22), 3 commits after v2.5: recompiler fixes for rewritten code (a rewritten word has
# every flag to read; Arqulators b7652e0), a JOY_RECV write leaves the register as it is.
# main a4156f5 (2026-12-23), 5 commits after 6773f76 (the upstream check of 2026-12-23, owner: take the
# light ones): Arqulators 2579eab (the Game Boy: register writes in the middle of a line, the OAM bug, a
# line's first tile takes a write made before it is fetched), the clock the same in every time zone and a
# Fixed Start clock source, a games-list name compare that read past its end.
# v2.6.1 (06ce1ec, 2026-12-25), 5 commits after a4156f5 (the upstream check of 2026-12-26, owner: take the
# light ones): Arqulators ff0bf48 (Game Boy mid-line writes land where the hardware puts them), the row
# tables of an affine sprite aligned for 32-bit ARM (a crash with clang there).
# main of 2026-12-30 (bc4a0da: v2.7 and four after), 33 commits after 06ce1ec (the upstream check of
# 2026-12-30, owner: by the usual rule): a load of a state drops only the code compiled from the RAM words
# it changes, the sound already handed to the frontend is left out of a state, an MBC2's packed save is
# read, a game's saves stay in the folder it loaded with, mosaic in a window, long cheat lists, link and
# netplay fixes, Arqulators' Game Boy timing after Gambatte's tests. On an RG52 Mini (2026-12-31), Apotris,
# one pair: 59.8 fps against 59.7 for 06ce1ec, the same CPU.
# v2.8.1 (2760f0e, 2026-12-31), 21 commits after bc4a0da (the upstream check of 2027-01-01, the owner: take
# them in 1.17): a block interpreter as a third choice of CPU Emulation (the recompiler's blocks run by C
# code), the recompiler reads the line and key registers without the bus, run-ahead and rollback in Link
# Mode, Low Memory no longer makes RetroArch delete a file beside a zipped game.
commit="2760f0ed2abc09a153964d91e062e52ca5234ef1"

	# Libretro arqgba build
	if [[ "$var" == "arqgba" || "$var" == "all" ]] && [[ "$bitness" == "64" ]]; then
	 gba_rumblepatch="no"
	 cd $cur_wd
	  if [ ! -d "arqGBA/" ]; then
		git clone --recursive https://github.com/Arqulation/arqGBA.git &&
		git -C arqGBA checkout -q $commit && git -C arqGBA submodule update -q --init --recursive
		if [[ $? != "0" ]]; then
		  echo " "
		  echo "There was an error while cloning the libretro git.  Is Internet active or did the git location change?  Stopping here."
		  exit 1
		 fi
		cp patches/arqgba-patch* arqGBA/. 2>/dev/null
	  fi

	 cd arqGBA/
	 
	 arqgba_patches=$(find *.patch)
	 
	 if [[ ! -z "$arqgba_patches" ]]; then
	  for patching in arqgba-patch*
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
	  cmake -S . -B build-aarch64 -G Ninja \
                 -DCMAKE_C_FLAGS="-march=armv8-a+crc -mtune=cortex-a53" \
                 -DCMAKE_CXX_FLAGS="-march=armv8-a+crc -mtune=cortex-a53"
	  ninja -C build-aarch64 arq_gba_libretro

	  if [[ $? != "0" ]]; then
		echo " "
		echo "There was an error while building the newest lr-arqgba core.  Stopping here."
		exit 1
	  fi

	  strip build-aarch64/arq_gba_libretro.so

	  if [ ! -d "../cores64/" ]; then
		mkdir -v ../cores64
	  fi

	  cp build-aarch64/arq_gba_libretro.so ../cores64/.
	  cp libretro/arq_gba_libretro.info ../cores64/.

	  gitcommit=$(git log | grep -m 1 commit | cut -c -14 | cut -c 8-)
	  echo $gitcommit > ../cores64/arq_gba_libretro.so.commit

	  echo " "
	  echo "arq_gba_libretro.so has been created and has been placed in the rk3566_core_builds/cores64 subfolder"
	fi
