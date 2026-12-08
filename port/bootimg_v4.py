#!/usr/bin/env python3
#
# Copyright (C) 2024-2026 The AERA Recovery Project
# SPDX-License-Identifier: Apache-2.0
#
# Minimal Android boot image (header v4) unpack/pack for the Clyra port.
# Header layout follows system/tools/mkbootimg/include/bootimg/bootimg.h:
#   magic[8] kernel_size ramdisk_size os_version header_size reserved[4]
#   header_version cmdline[1536] signature_size  (padded to 4096)
#
# Usage:
#   bootimg_v4.py unpack <recovery.img> <outdir>
#   bootimg_v4.py pack   <indir> <out.img>

import argparse
import os
import struct
import sys

MAGIC = b'ANDROID!'
PAGE = 4096
HEADER_SIZE_V4 = 1584
CMDLINE_SIZE = 1536


def round_up(n, p=PAGE):
    return (n + p - 1) // p * p


def unpack(path, outdir):
    with open(path, 'rb') as f:
        data = f.read()

    if data[:8] != MAGIC:
        sys.exit(f'not an Android boot image: {path}')
    kernel_size, ramdisk_size, os_version, header_size = \
        struct.unpack_from('<4I', data, 8)
    header_version = struct.unpack_from('<I', data, 40)[0]
    if header_version != 4:
        sys.exit(f'only boot header v4 is supported (got v{header_version})')
    cmdline = data[44:44 + CMDLINE_SIZE].split(b'\0', 1)[0]
    sig_size = struct.unpack_from('<I', data, 1580)[0]

    os.makedirs(outdir, exist_ok=True)
    koff = PAGE
    roff = koff + round_up(kernel_size)

    with open(os.path.join(outdir, 'kernel'), 'wb') as f:
        f.write(data[koff:koff + kernel_size])
    with open(os.path.join(outdir, 'ramdisk'), 'wb') as f:
        f.write(data[roff:roff + ramdisk_size])
    if sig_size:
        soff = roff + round_up(ramdisk_size)
        with open(os.path.join(outdir, 'boot_signature'), 'wb') as f:
            f.write(data[soff:soff + sig_size])

    with open(os.path.join(outdir, 'meta.txt'), 'w') as f:
        f.write(f'header_version=4\n')
        f.write(f'header_size={header_size}\n')
        f.write(f'os_version={os_version}\n')
        f.write(f'cmdline={cmdline.decode(errors="replace")}\n')

    print(f'[bootimg] unpacked {path}: kernel={kernel_size} '
          f'ramdisk={ramdisk_size} signature={sig_size} '
          f'os_version={os_version} cmdline={cmdline.decode(errors="replace")!r}')


def pack(indir, out):
    kernel_path = os.path.join(indir, 'kernel')
    ramdisk_path = os.path.join(indir, 'ramdisk')
    with open(ramdisk_path, 'rb') as f:
        ramdisk = f.read()
    if os.path.exists(kernel_path):
        with open(kernel_path, 'rb') as f:
            kernel = f.read()
    else:
        kernel = b''

    meta = {}
    meta_path = os.path.join(indir, 'meta.txt')
    if os.path.exists(meta_path):
        with open(meta_path) as f:
            for line in f:
                line = line.rstrip('\n')
                if '=' in line:
                    k, v = line.split('=', 1)
                    meta[k] = v
    cmdline = meta.get('cmdline', '').encode()[:CMDLINE_SIZE - 1]
    os_version = int(meta.get('os_version', '0'))

    hdr = bytearray(PAGE)
    struct.pack_into('<8s', hdr, 0, MAGIC)
    struct.pack_into('<4I', hdr, 8, len(kernel), len(ramdisk),
                     os_version, HEADER_SIZE_V4)
    struct.pack_into('<I', hdr, 40, 4)
    hdr[44:44 + len(cmdline)] = cmdline
    # No GKI boot signature: mkbootimg only adds it for VTS-style signing.
    struct.pack_into('<I', hdr, 1580, 0)

    with open(out, 'wb') as f:
        f.write(hdr)
        f.write(kernel)
        f.write(b'\0' * (round_up(len(kernel)) - len(kernel)))
        f.write(ramdisk)
        f.write(b'\0' * (round_up(len(ramdisk)) - len(ramdisk)))

    print(f'[bootimg] packed {out}: kernel={len(kernel)} '
          f'ramdisk={len(ramdisk)} size={os.path.getsize(out)}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='cmd', required=True)
    p_unpack = sub.add_parser('unpack')
    p_unpack.add_argument('image')
    p_unpack.add_argument('outdir')
    p_pack = sub.add_parser('pack')
    p_pack.add_argument('indir')
    p_pack.add_argument('image')
    args = parser.parse_args()

    if args.cmd == 'unpack':
        unpack(args.image, args.outdir)
    else:
        pack(args.indir, args.image)


if __name__ == '__main__':
    main()
