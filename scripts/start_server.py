#!/usr/bin/env python3
"""Peluncur server The Forest Watch untuk Windows, macOS, dan Linux.

Dijalankan oleh Mulai_Server_Windows.bat atau Mulai_Server_Mac.command.
Menyiapkan virtualenv + dependensi bila belum ada, menampilkan alamat LAN
untuk HP, lalu menjalankan Uvicorn di port 8081 (dapat diganti lewat
--port atau environment variable FOREST_WATCH_PORT).
"""
from __future__ import annotations

import os
import shutil
import socket
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BACKEND = ROOT / "forest-backend"
VENV = BACKEND / ".venv"
DEFAULT_PORT = 8081
REQUIRED_IMPORTS = "import fastapi, uvicorn, pydantic, shapely, jwt, multipart"


def resolve_port(argv: list[str]) -> int:
    raw: str | None = None
    if "--port" in argv:
        index = argv.index("--port")
        if index + 1 >= len(argv):
            raise ValueError(
                "Argumen --port membutuhkan nomor port, mis. --port 8081."
            )
        raw = argv[index + 1]
    elif os.environ.get("FOREST_WATCH_PORT"):
        raw = os.environ["FOREST_WATCH_PORT"]
    if raw is None:
        return DEFAULT_PORT
    try:
        port = int(str(raw).strip())
    except ValueError:
        raise ValueError(f"Nomor port tidak valid: {raw!r}") from None
    if not (1 <= port <= 65535):
        raise ValueError("Nomor port harus antara 1 dan 65535.")
    return port


def venv_python() -> Path:
    if os.name == "nt":
        return VENV / "Scripts" / "python.exe"
    return VENV / "bin" / "python"


def _is_lan_ipv4(ip: str) -> bool:
    if ip.startswith("127.") or ip.startswith("169.254.") or ip == "0.0.0.0":
        return False
    return ip.count(".") == 3


def _ip_priority(ip: str) -> int:
    if ip.startswith("192.168."):
        return 0
    if ip.startswith("10."):
        return 1
    parts = ip.split(".")
    if len(parts) == 4 and parts[0] == "172":
        try:
            if 16 <= int(parts[1]) <= 31:
                return 2
        except ValueError:
            pass
    return 3


def find_lan_ips() -> list[str]:
    found: list[str] = []

    def add(ip: str) -> None:
        if _is_lan_ipv4(ip) and ip not in found:
            found.append(ip)

    # Alamat dari rute default (biasanya adapter WiFi yang dipakai).
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        sock.settimeout(0.5)
        sock.connect(("8.8.8.8", 80))
        add(sock.getsockname()[0])
    except OSError:
        pass
    finally:
        sock.close()

    try:
        for info in socket.getaddrinfo(socket.gethostname(), None, socket.AF_INET):
            add(str(info[4][0]))
    except OSError:
        pass

    original_order = {ip: index for index, ip in enumerate(found)}
    found.sort(key=lambda ip: (_ip_priority(ip), original_order[ip]))
    return found


def deps_ready(py: Path) -> bool:
    try:
        result = subprocess.run(
            [str(py), "-c", REQUIRED_IMPORTS],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=30,
        )
        return result.returncode == 0
    except (OSError, subprocess.SubprocessError):
        return False


def venv_matches_base(py: Path) -> bool:
    """True bila .venv bisa dijalankan dan memakai Python yang sama."""
    try:
        result = subprocess.run(
            [str(py), "-c", "import sys; print(sys.base_prefix)"],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            timeout=30,
        )
    except (OSError, subprocess.SubprocessError):
        return False
    if result.returncode != 0:
        return False
    reported = os.path.normcase(os.path.abspath(result.stdout.strip()))
    current = os.path.normcase(os.path.abspath(sys.base_prefix))
    return reported == current


def ensure_venv() -> Path:
    if not BACKEND.is_dir() or not (BACKEND / "app" / "main.py").is_file():
        raise RuntimeError(
            "Folder forest-backend tidak ditemukan. Pastikan file peluncur "
            "berada di folder utama proyek The_Forest_Watch."
        )

    py = venv_python()
    if VENV.exists() and (not py.exists() or not venv_matches_base(py)):
        # .venv dari komputer/sistem operasi lain (mis. disalin ke PC teman).
        print("Menyiapkan ulang lingkungan Python yang tidak cocok dengan komputer ini...")
        shutil.rmtree(VENV, ignore_errors=True)

    if not py.exists():
        print("Menyiapkan server untuk pertama kali (sekali saja)...")
        try:
            subprocess.check_call([sys.executable, "-m", "venv", str(VENV)])
        except (OSError, subprocess.CalledProcessError) as exc:
            raise RuntimeError(
                "Gagal membuat lingkungan Python. Pastikan Python 3.10+ "
                f"terpasang lengkap (termasuk modul venv). Detail: {exc}"
            ) from exc

    if not deps_ready(py):
        print("Memasang komponen server (butuh internet, sekali saja)...")
        if not (BACKEND / "requirements.txt").is_file():
            raise RuntimeError("forest-backend/requirements.txt tidak ditemukan.")
        try:
            subprocess.check_call(
                [
                    str(py),
                    "-m",
                    "pip",
                    "install",
                    "--disable-pip-version-check",
                    "-r",
                    str(BACKEND / "requirements.txt"),
                ]
            )
        except (OSError, subprocess.CalledProcessError) as exc:
            raise RuntimeError(
                "Gagal memasang komponen server. Periksa koneksi internet "
                f"lalu coba lagi. Detail: {exc}"
            ) from exc

    if not deps_ready(py):
        raise RuntimeError(
            "Komponen server masih belum lengkap setelah pemasangan. "
            "Hapus folder forest-backend/.venv lalu jalankan lagi."
        )
    return py


def firewall_rule_missing(port: int) -> bool:
    """True bila aturan firewall Windows untuk port server belum ada."""
    if os.name != "nt":
        return False
    try:
        result = subprocess.run(
            [
                "netsh",
                "advfirewall",
                "firewall",
                "show",
                "rule",
                f"name=The Forest Watch Server {port}",
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=5,
        )
        return result.returncode != 0
    except (OSError, subprocess.SubprocessError):
        return False


def port_is_open(host: str, port: int) -> bool:
    sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    sock.settimeout(0.3)
    try:
        return sock.connect_ex((host, port)) == 0
    except OSError:
        return False
    finally:
        sock.close()


def print_banner(ips: list[str], port: int) -> None:
    print("")
    print("=" * 60)
    print("  THE FOREST WATCH - SERVER POSKO AKTIF")
    print("=" * 60)
    if ips:
        print("Alamat server untuk HP (ketik di aplikasi):")
        for index, ip in enumerate(ips):
            label = "" if index == 0 else "  (alternatif)"
            print(f"    http://{ip}:{port}{label}")
        print("")
        print("Cara memakai di HP:")
        print("  1. Sambungkan HP ke WiFi yang SAMA dengan komputer ini.")
        print("  2. Buka aplikasi > halaman login > Server posko > Atur.")
        print("  3. Ketik alamat di atas, Simpan, lalu login.")
        print("     Contoh akun: Admin / PIN 123456  •  Andi Putra / PIN 456654")
        print("")
        print("Cek cepat dari browser HP (harus muncul status ok):")
        print(f"    http://{ips[0]}:{port}/api/v1/health")
        print("Halaman dokumentasi (butuh internet untuk memuat tampilan):")
        print(f"    http://{ips[0]}:{port}/docs")
    else:
        print("Alamat WiFi komputer tidak terdeteksi (mungkin belum tersambung")
        print("ke WiFi). Sambungkan komputer ke WiFi, lalu jalankan ulang.")
        print(f"Di komputer ini server tetap bisa diuji di http://127.0.0.1:{port}")
    print("")
    if firewall_rule_missing(port):
        print("Jika HP tidak bisa terhubung, dobel-klik file:")
        print("    Izinkan_Firewall_Windows.bat  (klik Yes saat muncul UAC)")
        print("")
    print("Jangan tutup jendela ini selama HP memakai server.")
    print("Tekan Ctrl+C atau tutup jendela untuk menghentikan server.")
    print("=" * 60)
    print("")
    sys.stdout.flush()


def main() -> int:
    args = sys.argv[1:]
    check_only = "--check" in args
    try:
        port = resolve_port(args)
    except ValueError as exc:
        print(f"\n[GAGAL] {exc}\n")
        return 1
    try:
        py = ensure_venv()
    except RuntimeError as exc:
        print(f"\n[GAGAL] {exc}\n")
        return 1

    ips = find_lan_ips()
    if check_only:
        print(f"VENV_OK {py}")
        print(f"LAN_IPS {', '.join(ips) if ips else '-'}")
        print(f"PORT {port} OPEN {port_is_open('127.0.0.1', port)}")
        return 0

    if port_is_open("127.0.0.1", port):
        print(
            f"\n[GAGAL] Port {port} sedang dipakai aplikasi lain.\n"
            "Jalankan dengan port lain, mis.:\n"
            f"    python scripts/start_server.py --port {port + 1}\n"
        )
        return 1

    print_banner(ips, port)
    cmd = [
        str(py),
        "-m",
        "uvicorn",
        "app.main:app",
        "--host",
        "0.0.0.0",
        "--port",
        str(port),
    ]
    try:
        return subprocess.call(cmd, cwd=str(BACKEND))
    except KeyboardInterrupt:
        print("\nServer dihentikan.")
        return 0
    except OSError as exc:
        print(f"\n[GAGAL] Tidak bisa menjalankan server: {exc}\n")
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
