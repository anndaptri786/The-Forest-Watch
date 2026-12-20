#!/bin/bash
cd "$(dirname "$0")" || exit 1
clear 2>/dev/null || true
echo "Menyiapkan server The Forest Watch..."
if ! command -v python3 >/dev/null 2>&1; then
  echo ""
  echo "Python 3 belum terpasang di Mac ini."
  echo "Membuka halaman unduh Python (pilih Python 3 untuk macOS)..."
  open "https://www.python.org/downloads/" 2>/dev/null || true
  echo "Install Python 3, lalu buka lagi file Mulai_Server_Mac.command."
  echo ""
  read -r -p "Tekan Enter untuk menutup..."
  exit 1
fi
python3 scripts/start_server.py "$@"
echo ""
read -r -p "Tekan Enter untuk menutup..."
