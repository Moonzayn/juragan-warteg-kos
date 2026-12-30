#!/usr/bin/env python3
"""Uji asap HUD handphone tanpa Studio. Pakai: python3 tests/hp.py /path/ke/luau"""
import pathlib, subprocess, sys, tempfile
akar = pathlib.Path(__file__).resolve().parent.parent
isi = (akar / "tests/hp.luau").read_text()
isi += """
local MODUL = {}
local function require(o) return MODUL[o.Name] end
local function tunggu(induk, nama) return induk:FindFirstChild(nama) end
"""
def bungkus(nama, jalur):
    sumber = (akar / jalur).read_text().replace(":WaitForChild(", ":FindFirstChild(")
    return f"MODUL.{nama} = (function()\n{sumber}\nend)()\n"
def modul_palsu(nama):
    return f'do local m = Instance.new("ModuleScript") m.Name = "{nama}" m.Parent = RS end\n'
for nama in ["KatalogPasok", "KatalogPerabot", "FontWarteg", "TemaWarteg"]:
    isi += modul_palsu(nama) + bungkus(nama, f"src/shared/{nama}.lua")
isi += """
local script = Instance.new("LocalScript")
script.Parent = Instance.new("Folder")
do local m = Instance.new("ModuleScript") m.Name = "HudHandphone" m.Parent = script.Parent end
"""
isi += bungkus("HudHandphone", "src/client/HudHandphone.lua")
pengendali = (akar / "src/client/PasokHP.client.lua").read_text().replace(":WaitForChild(", ":FindFirstChild(")
isi += f"local JALANKAN = {{PasokHP = function()\n{pengendali}\nend}}\n"
isi += (akar / "tests/hp_uji.luau").read_text()
with tempfile.TemporaryDirectory() as d:
    f = pathlib.Path(d) / "gabungan.luau"; f.write_text(isi)
    sys.exit(subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(f)]).returncode)
