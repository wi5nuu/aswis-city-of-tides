"""Extract one Windows runtime from the official Godot template zip using HTTP ranges."""
import io
import pathlib
import struct
import subprocess
import sys
import zipfile
import zlib

VERSION = "4.4.1"
ROOT = pathlib.Path(__file__).resolve().parents[1]
CACHE = ROOT / ".tools"
CACHE.mkdir(exist_ok=True)
URL = f"https://github.com/godotengine/godot/releases/download/{VERSION}-stable/Godot_v{VERSION}-stable_export_templates.tpz"
TARGET = "templates/windows_release_x86_64.exe"

def curl(*args):
    return subprocess.check_output(["curl.exe", "-fsSL", "--retry", "3", *args, URL])

def span(start, end):
    return curl("--range", f"{start}-{end}")

def main():
    headers = curl("-I").decode().splitlines()
    size = int(next(line.split(":")[1] for line in reversed(headers) if line.lower().startswith("content-length:") and int(line.split(":")[1]) > 0))
    tail = span(size - 65536, size - 1)
    # ZipFile handles a leading offset when the central directory fits in the tail.
    with zipfile.ZipFile(io.BytesIO(tail)) as archive:
        info = archive.getinfo(TARGET)
    directory_offset = struct.unpack_from("<I",tail,tail.rfind(b"PK\x05\x06")+16)[0]
    actual_offset = info.header_offset + directory_offset - tail.index(b"PK\x01\x02")
    header = span(actual_offset, actual_offset + 29)
    if header[:4] != b"PK\x03\x04":
        raise RuntimeError("Invalid local header")
    name_len, extra_len = struct.unpack_from("<HH", header, 26)
    start = actual_offset + 30 + name_len + extra_len
    raw = span(start, start + info.compress_size - 1)
    exe = zlib.decompress(raw, -15) if info.compress_type == zipfile.ZIP_DEFLATED else raw
    if len(exe) != info.file_size or zlib.crc32(exe) != info.CRC or exe[:2] != b"MZ":
        raise RuntimeError("Windows runtime validation failed")
    (CACHE / "windows_release_x86_64.exe").write_bytes(exe)
    print("Validated Godot Windows x64 export runtime",len(exe))
if __name__ == "__main__":
    main()
