# luci-app-sysdiskbackup

**English** | [Français](README.fr.md)

LuCI package for OpenWrt 25.12 and later releases using `apk`. It creates a
restorable raw image of the active system disk at the root of a mounted USB
storage device.

## Features

- detection of the physical disk that holds `/rom`, `/overlay` and `/`;
- automatic mapping of the OpenWrt virtual volumes `fit0` and `fitrw` to
  their physical medium using the Device Tree `rootdisk`;
- manual selection of the source disk in LuCI when automatic mapping is not
  possible, with free-text entry of the disk name if enumeration returns no
  candidates;
- recommended automatic mode, with the permanent option to force a physical
  source disk from LuCI;
- refusal when the active system spans several disks;
- detection of destinations by their real USB hardware path in `/sys`, not
  only by their `/dev/sdX` name;
- refusal of the source disk as a destination;
- check that the destination is mounted read-write and has enough free space,
  with a 16 MiB safety margin;
- automatic splitting into 2 GiB files on FAT32, together with Windows and
  Linux/macOS scripts that rebuild the raw image without reformatting or
  overwriting files already present;
- copy of the boot sectors and partitions up to the end of the last partition,
  without copying the remaining unpartitioned space;
- 1 MiB trailing margin and self-contained rebuild of the backup GPT header
  when the image is shortened, without depending on `sgdisk`;
- overall progress, percentage, elapsed time, estimated remaining time, write
  throughput, cancellation and status from LuCI;
- creation of a `.sha256` file next to the `.img` image.

The LuCI interface is available in English and French.

## Important limitations

A raw image taken while the system is writing to its disk is
"crash-consistent", but it is not an atomic snapshot. The script calls `sync`
before copying; it is nevertheless recommended to avoid any configuration
change during the operation. For maximum assurance, boot a rescue system and
clone the unmounted disk.

Raw NAND storage, MTD, UBI/UBIFS, RAID sets, complex device-mapper volumes and
systems spread over several disks are refused: an `.img` file written by Rufus
or Balena Etcher is not a reliable restore method for these layouts.

Disks with native 4 KiB logical sectors are also refused. A raw image does not
encode the logical sector size and therefore cannot be guaranteed to be
portable to a standard medium with 512-byte logical sectors.

"Last used sector" here means the end of the last useful partition. Shrinking
down to the last file block actually allocated would require shrinking the
filesystem and the partition offline; simply truncating at that block would
produce a corrupted or non-portable image.

## Building with the OpenWrt 25.12+ SDK

Place this folder in a feed or in `package/luci-app-sysdiskbackup`, then:

```sh
./scripts/feeds update -a
./scripts/feeds install -a
make menuconfig
make package/luci-app-sysdiskbackup/compile V=s
```

The generated package has the `.apk` extension. It is architecture-independent
(`noarch` in OpenWrt 25+ APKs) and is suitable in particular for the SD card
and eMMC (`mmcblk`) of the Banana Pi R3, including its OpenWrt 25 FIT layout.
On the router:

```sh
apk add --allow-untrusted ./luci-app-sysdiskbackup-*.apk
/etc/init.d/rpcd restart
```

Since 1.2.0-r7, the published package, built with `build-apk.sh`, already
includes French: no separate language package is needed. Only the `make` command
above still puts French in a separate `luci-i18n-sysdiskbackup-fr` package, to
be installed as well if LuCI is used in French.

Then open **System → System image**. The USB device must already be mounted
read-write, for example from **System → Mount Points**.

## Restoring

For a backup split on FAT32, on Windows, copy the `*-merge-windows.cmd` file
and every `*.partNNN` part into the same folder on an NTFS or exFAT drive, then
double-click the script. The `.img` image is created automatically in that
folder. The script stays open, checks that every part is present, refuses to
overwrite an existing file and displays the SHA-256 to compare. It also checks
the filesystem and free space before starting; on FAT32, it asks you to copy
the script and the parts to an NTFS or exFAT folder.

On macOS, copy the `*-merge-macos.command` file and every `*.partNNN` part into
the same APFS, HFS+ or exFAT folder, then double-click the `.command` file. The
script also blocks FAT32 before any copy, creates the image in its own folder
and verifies its SHA-256 automatically.

On Linux, run `*-merge-linux.sh` with the path of the final image as its
argument:

```sh
sh openwrt-*.img-merge-linux.sh /path/on/a/suitable/filesystem/openwrt.img
```

The reassembly scripts generated on the USB device display their messages in
English.

First check the integrity file:

```sh
sha256sum -c openwrt-*.img.sha256
```

Then write the `.img` file with Balena Etcher, Rufus in DD image mode, or
`dd`. The target medium must be at least as large as the image file. On first
boot, grow the last partition and its filesystem if you want to use all the
extra space of the new medium.
