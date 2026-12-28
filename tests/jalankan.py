#!/usr/bin/env python3
"""Simulasi alur pelanggan tanpa Studio. Pakai: python3 tests/jalankan.py /path/ke/luau
Menjalankan skrip server ASLI di atas Roblox API tiruan (tests/simulasi.luau).
Tidak menguji rendering, pathfinding, collision map, atau GUI: itu tetap di Studio."""
import pathlib, subprocess, sys, tempfile
akar = pathlib.Path(__file__).resolve().parent.parent
modul = {p.name.split(".")[0]: p for p in [*akar.glob("src/shared/*.lua"), *akar.glob("src/server/*.lua")]}
def kutip(t): return "[=====[\n" + t + "]=====]"
isi = "local SUMBER = {\n" + "".join(f"[{n!r}] = {kutip(p.read_text())},\n" for n, p in modul.items()) + "}\n"
isi += (akar / "tests/simulasi.luau").read_text()
with tempfile.TemporaryDirectory() as d:
    f = pathlib.Path(d) / "gabungan.luau"; f.write_text(isi)
    sys.exit(subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(f)]).returncode)
