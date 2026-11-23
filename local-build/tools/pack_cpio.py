#!/usr/bin/env python3
import os, stat, sys

def pack_directory_to_cpio(src_dir, out_file):
    with open(out_file, "wb") as out:
        ino = 1
        # Traverse directory
        for root, dirs, files in os.walk(src_dir):
            dirs.sort()
            files.sort()
            # Sort all items
            all_entries = sorted(dirs + files)
            for name in all_entries:
                full_path = os.path.join(root, name)
                rel_path = os.path.relpath(full_path, src_dir).replace("\\", "/")
                if rel_path == "." or rel_path == "":
                    continue
                # Android kernel initramfs parser requires bare relative paths (e.g. "init", "system/bin/sh")
                cpio_name = rel_path
                st = os.lstat(full_path)
                mode = st.st_mode
                uid = 0
                gid = 0
                nlink = 1
                mtime = 0
                check = 0
                devmajor = 0
                devminor = 0
                rdevmajor = 0
                rdevminor = 0
                
                content = b""
                if stat.S_ISLNK(mode):
                    content = os.readlink(full_path).encode("utf-8")
                    filesize = len(content)
                elif stat.S_ISREG(mode):
                    filesize = st.st_size
                    with open(full_path, "rb") as f:
                        content = f.read()
                elif stat.S_ISDIR(mode):
                    filesize = 0
                    nlink = 2
                else:
                    continue
                
                name_bytes = cpio_name.encode("utf-8") + b"\x00"
                namesize = len(name_bytes)
                
                header = f"070701{ino:08X}{mode:08X}{uid:08X}{gid:08X}{nlink:08X}{mtime:08X}{filesize:08X}{devmajor:08X}{devminor:08X}{rdevmajor:08X}{rdevminor:08X}{namesize:08X}{check:08X}".encode("ascii")
                out.write(header)
                out.write(name_bytes)
                # pad header + name to 4 bytes
                pad1 = (4 - (len(header) + len(name_bytes)) % 4) % 4
                out.write(b"\x00" * pad1)
                
                if filesize > 0:
                    out.write(content)
                    pad2 = (4 - filesize % 4) % 4
                    out.write(b"\x00" * pad2)
                
                ino += 1
                
        # Trailer record
        trailer_name = b"TRAILER!!!\x00"
        namesize = len(trailer_name)
        header = f"070701{ino:08X}{0:08X}{0:08X}{0:08X}{1:08X}{0:08X}{0:08X}{0:08X}{0:08X}{0:08X}{0:08X}{namesize:08X}{0:08X}".encode("ascii")
        out.write(header)
        out.write(trailer_name)
        pad1 = (4 - (len(header) + len(trailer_name)) % 4) % 4
        out.write(b"\x00" * pad1)

if __name__ == "__main__":
    if len(sys.argv) < 3:
        print(f"Usage: {sys.argv[0]} <src_dir> <out_cpio>")
        sys.exit(1)
    pack_directory_to_cpio(sys.argv[1], sys.argv[2])
