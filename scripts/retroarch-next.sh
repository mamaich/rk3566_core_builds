#!/bin/bash

# dArkOS: RetroArch built from libretro's master, 64-bit only, a second choice beside the
# release that retroarch.sh builds (/opt/retroarch-next on the image, retroarch-next in ES).
# Pinned: a newer master is a deliberate update, made after the same checks on the console
# (docs/KNOWN-ISSUES.md, "RetroArch from master"). Its patches, patches/retroarch-next/, are
# the release's ported to master; they are applied in their numbered order.
# master of 2026-11-21 (4c5d1de): GBA, SNES, Mega Drive, FBNeo, PS1 and GBC at 60 fps against
# 62eeee4, the same CPU and pictures; the patches apply with offsets (2026-11-21).
# master of 2026-12-22 (bca42dd): 08, 09 and 12 carried to its menu, widgets and command code by hand,
# the rest apply with offsets.

cur_wd="$PWD"
bitness="$(getconf LONG_BIT)"
# master of 2026-12-23 (09cedfc), 182 commits after bca42dd (the upstream check of 2026-12-23): mostly the
# menu (procedural icons, dual image view, thumbnails), the overlay canvas, widgets and tasks; every patch
# applies as it is.
# master of 2026-12-26 (38436c2), 700 commits after 09cedfc (the upstream check of 2026-12-26): the menu,
# the overlay canvas (colour pickers), widgets, Vulkan, FSR and more. 09 (menu sizes) carried by hand:
# Material UI takes its scale from materialui_display_scale() now, so the factor goes on its render and
# init calls; the rest apply with offsets.
# master of 2026-12-27 (623e255), 288 commits after 38436c2 (the upstream check of 2026-12-27): the overlay
# canvas and its procedural controls, widgets, media playback, cloud sync, recording, C89 builds. Every
# patch applies with offsets; GBA, SNES, Mega Drive, FBNeo, PS1 and GBC at 60 fps on the console, the same
# CPU and pictures as 38436c2.
# master of 2026-12-30 (bb2f258), 356 commits after 623e255 (the upstream check of 2026-12-30): Ozone's
# home shortcuts, the overlay editor, the runtime log kept when its file is damaged, MIDI, translations.
# Every patch applies. On an RG52 Mini (2026-12-31), one pair each against 623e255: GBA (mgba_rumble)
# 60.0 fps against 59.9, PS1 (duckstation) 59.8 against 60.0, the same CPU and pictures.
# master of 2027-01-01 (4ae7354), 301 commits after bb2f258 (the upstream check of 2027-01-01, the owner:
# take them in 1.17): menus (Ozone's netplay grids, widgets placed on a grid, the running shader preset),
# the software VP9 decoder, glyphs rasterized on demand, tests. Every patch applies.
commit="4ae7354a91fc46c233047c708d210d9d44897e38"

	# Libretro RetroArch from master
	if [[ "$var" == "retroarch-next" ]] && [[ "$bitness" == "64" ]]; then
	 cd $cur_wd
	 rm -rf retroarch-next
	 git init -q retroarch-next &&
	 git -C retroarch-next fetch -q --depth=1 https://github.com/libretro/RetroArch.git $commit &&
	 git -C retroarch-next checkout -q FETCH_HEAD
	 if [[ $? != "0" ]]; then
	  echo " "
	  echo "There was an error while fetching RetroArch $commit.  Is Internet active or did the git location change?  Stopping here."
	  exit 1
	 fi

	 cd retroarch-next/
	 for patching in ../patches/retroarch-next/*.patch
	 do
	  patch -Np1 < "$patching"
	  if [[ $? != "0" ]]; then
	   echo " "
	   echo "There was an error while applying $patching.  Stopping here."
	   exit 1
	  fi
	 done

	 CFLAGS="-Ofast -march=armv8-a -mtune=cortex-a53 -fomit-frame-pointer -DNDEBUG -DUDEV_TOUCH_SUPPORT" \
	 ./configure \
	  --disable-caca \
	  --disable-mali_fbdev \
	  --disable-opengl \
	  --disable-opengl_core \
	  --disable-opengl1 \
	  --disable-qt \
	  --disable-sdl \
	  --disable-vg \
	  --disable-wayland \
	  --disable-x11 \
	  --disable-jack \
	  --disable-pulse \
	  --disable-pipewire \
	  --disable-xrandr \
	  --disable-winrawinput \
	  --disable-gdi \
	  --disable-d3d10 \
	  --disable-d3d11 \
	  --disable-d3d12 \
	  --disable-microphone \
	  --enable-alsa \
	  --enable-egl \
	  --enable-freetype \
	  --enable-kms \
	  --enable-networking \
	  --enable-odroidgo2 \
	  --enable-opengles \
	  --enable-opengles3 \
	  --enable-opengles3_1 \
	  --enable-opengles3_2 \
	  --enable-ozone \
	  --enable-udev \
	  --enable-vulkan \
	  --enable-vulkan_display \
	  --enable-wifi

	 make -j$(nproc)
	 if [[ $? != "0" ]]; then
	  echo " "
	  echo "There was an error while building RetroArch from master.  Stopping here."
	  exit 1
	 fi

	 strip retroarch
	 mkdir -p ../retroarch64
	 cp retroarch ../retroarch64/retroarch-next
	 echo " "
	 echo "retroarch-next has been created and has been placed in the rk3566_core_builds/retroarch64 subfolder"
	fi
