#!/usr/bin/env python3
"""Convert a raw little-endian binary section into word-indexed 32-bit hex lines.

Each output line is one 32-bit hexadecimal word (bits [7:0] = lowest byte),
suitable for BSV mkRegFileLoad / Verilog $readmemh. Output is zero-padded to
the requested word count so every memory entry is deterministically initialized.
"""
import argparse
from pathlib import Path
import struct


def convert(input_path: Path, output_path: Path, words: int) -> None:
    if words <= 0:
        raise ValueError("word count must be positive")
    data = input_path.read_bytes() if input_path.exists() else b""
    max_bytes = words * 4
    if len(data) > max_bytes:
        raise ValueError(
            f"{input_path} is {len(data)} bytes, exceeding memory capacity ({max_bytes} bytes)"
        )
    # Pad tail bytes to a 4-byte boundary before unpacking words.
    rem = len(data) % 4
    if rem != 0:
        data += b"\x00" * (4 - rem)

    word_values = [w[0] for w in struct.iter_unpack("<I", data)]
    word_values.extend([0] * (words - len(word_values)))

    output_path.parent.mkdir(parents=True, exist_ok=True)
    with output_path.open("w", encoding="utf-8") as handle:
        for word in word_values:
            handle.write(f"{word:08x}\n")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", required=True, type=Path, help="raw binary section file")
    parser.add_argument("--output", required=True, type=Path, help="output word-indexed .hex file")
    parser.add_argument("--words", type=int, default=1024, help="memory depth in 32-bit words")
    args = parser.parse_args()
    convert(args.input, args.output, args.words)


if __name__ == "__main__":
    main()
