# bc250-btop

Temporary **btop** build for the [ASRock BC-250](https://github.com/IM0001GT/omarchy-btop-monitor) (Cyan Skillfish, PCI `1002:13fe`).

Stock btop 1.4.7 only talks to AMD through ROCm SMI, so it never sees this GPU. Newer btop main can find the card via sysfs, but `gpu_busy_percent` exists and `read()` returns `ENOTSUPP`, so load stays at 0%.

This package installs a patched btop that samples DRM fdinfo for load (same method as the Omarchy bar widget). Temp, clocks, power, and the 512 MiB visible VRAM window still come from sysfs/hwmon.

Upstream request: [aristocratos/btop#1795](https://github.com/aristocratos/btop/pull/1795). When that (or an equivalent) is in a distro release, run `./revert.sh` and go back to the official package.

## Install (Omarchy / Arch)

```bash
git clone https://github.com/IM0001GT/bc250-btop.git
cd bc250-btop
./install.sh
```

That downloads the x86_64 release binary and copies it to **`/usr/local/bin/btop`**. It does **not** replace `/usr/bin/btop`. `/usr/local/bin` is earlier on `PATH`, so the bar icon, terminals, and `btop` all use the patched build.

Build it yourself instead:

```bash
./install.sh --from-source
```

On a machine that is not a BC-250:

```bash
./install.sh --force
```

Needs: `curl` or `wget`, and `sudo`. `--from-source` also needs `git`, `make`, and `g++`.

The release binary is an Arch x86_64 build (glibc, `GPU_SUPPORT=true`). On Fedora or Ubuntu, use `--from-source`.

## Revert

```bash
./revert.sh
```

That only deletes `/usr/local/bin/btop`. Pacman’s `btop` is unchanged.

## What the patch does

- One file in btop: `src/linux/btop_collect.cpp`
- NVIDIA, Intel, and AMD+ROCm paths are untouched
- fdinfo is used only when ROCm found no devices **and** `gpu_busy_percent` is not a readable integer

Source branch: [IM0001GT/btop `amd-fdinfo-busy-fallback`](https://github.com/IM0001GT/btop/tree/amd-fdinfo-busy-fallback)

## License

btop is Apache 2.0. See [LICENSE.btop](LICENSE.btop). The packaging scripts in this repo are MIT.
