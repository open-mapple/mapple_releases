# Open Mapple Crystal 1.0 for the realme 8i (spaced)

XNU with iPadOS 18.7.10 (22H374) user space on the realme 8i, beside Android: a boot menu starts either one.
What works, the known issues and the calls for testers are on the website: https://open-mapple.pages.dev/releases/crystal-1.0/

There are two ways to install: on the phone with Mapple Installer (the `mapple-installer` APK on this page, its SHA-256 in
the `.apk.sha256` file beside it; its signing certificate's SHA-256 is
`e0783c60422bdf569c3e673f77948f58c1a0a55213cbe9ecab460881610a217b`), or from a computer, as below. Both make the same install. **A fresh install erases Android's data, an update erases everything in iOS: back up first.**

## What you need

- A realme 8i with its bootloader unlocked, a **custom ROM** (realme's own software is refused), the battery at 60% or
  more, and a recovery that runs zips (only TWRP 3.7.1 has been checked).
- A computer with Windows, Linux or macOS, adb and fastboot, 2 GB of free memory and about 24 GB of free disk (16 GB
  with your own copy of the iPad's IPSW), on a disk that takes files over 4 GB (not FAT32).
- On a 64 GB phone 27 GiB goes to iOS, about 21 GiB stays with Android.

## Never tested

- A phone with 128 GB.
- A real phone call. Calls need a 2G or 3G network; VoLTE comes in 1.1.
- `mapple-assemble` on Linux x86-64, and the Windows one for this release (it was tested for Sydney 1.0).

Nothing of Apple's is in this release. `mapple-assemble` reads iPadOS 18.7.10 for the 10.2-inch iPad and parts of iOS
18.7.10 for the iPhone XS from Apple's servers (running it is your consent), or from your own copies with `-ipsw` and
`-ipsw-xs`.

## Fresh install

1. Back up your files from Android, and from the recovery the boot, nvram, nvdata, nvcfg, persist, protect1 and protect2
   partitions (`adb exec-out dd if=/dev/block/by-name/<name> bs=4M > <name>.img`).
   Save both copies of the partition table too. These commands only read the disk (the two files go through the recovery's memory):
   ```
   adb shell
   d=$(readlink -f /dev/block/by-name/userdata | sed 's/[0-9]*$//')
   dd if=$d of=/tmp/gpt-head.img bs=4096 count=8
   dd if=$d of=/tmp/gpt-tail.img bs=4096 skip=$(($(cat /sys/class/block/${d##*/}/size) / 8 - 8))
   exit
   adb pull /tmp/gpt-head.img
   adb pull /tmp/gpt-tail.img
   ```
   Each file is 32768 bytes. Keep them; the install guide says when they're needed.
2. Download this release's files into one folder (of the mapple-assemble programs only your system's), or
   `gh release download crystal-1.0-ipados18.7_spaced -D crystal`. In that folder run `mapple-assemble-windows-amd64.exe`,
   `./mapple-assemble-linux-amd64` (`-linux-arm64` on arm64) or `./mapple-assemble-macos`. It checks the release's signature
   and what it made, and leaves `root.img` and two zips in `out`.
3. In the recovery, ADB Sideload: `adb sideload out/mapple-crystal-1.0-ipados18.7_spaced-split-PERSONAL.zip`. It checks the phone,
   then makes iOS's partition; Android's data is erased here. It ends with "Next: ...".
4. `adb reboot bootloader`, `fastboot flash xnusys out/root.img` (about 10 minutes), `fastboot reboot recovery`.
5. Sideload the same zip again. It checks the root, copies the phone's own firmware, keeps Android's boot image and puts
   the boot menu in front of it. Reboot when it says Done.

## Update from Sydney 1.0 (dual boot)

Sydney's iOS partition is 22 GiB, so the root has to be made for it. Android and its data stay.

1. As step 2 above, with `-xnusys 22`: `./mapple-assemble-macos -xnusys 22`.
2. Sideload the split zip **before** flashing anything. "flash the root first" means the files fit this phone; nothing was
   written. If it names another size, make the files again as it says.
3. Steps 4 and 5 above.

From Sydney as the phone's only system there is no update: go back to Android first, then install fresh.

## If it stops

- The zip says why and writes nothing until its checks pass. Put right what it names and run it again.
- `fastboot flash` failed or the cable came out: flash again, then the zip. In a fresh install Android still starts meanwhile.
- After an Android update the menu is gone: sideload the split zip once more. iOS's data stays.

## Uninstall

`mapple-crystal-1.0-ipados18.7_spaced-uninstall.zip` gives the space back to Android and puts its boot image and partition
table back as they were. It is on this page, and `mapple-assemble` makes the same zip in `out`. **It erases Android's data again.**

1. Charge the phone, and don't interrupt the uninstall. Keep your ROM's boot image and your backup of the partition table at hand.
2. From a computer, in the recovery's ADB Sideload: `adb sideload mapple-crystal-1.0-ipados18.7_spaced-uninstall.zip`.
   Without one (if you installed with only the app), copy the zip to an SD card or USB drive and install it in TWRP.

What iOS stored is not securely erased; the install guide on the website has the steps to erase it by hand.
The uninstall has not been run on a real phone yet, only on copies of its storage.

Keep `root.img` and the PERSONAL zip to yourself: they hold Apple's files. Licences and credits: NOTICE.
