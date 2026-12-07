#!/usr/bin/env bash
# analiz.sh - Kendi derlediğimiz Linux ELF dosyasını readelf ile otomatik inceler.

set -euo pipefail

mkdir -p build ciktilar

echo "[1/3] src/ornek.c derleniyor..."
gcc -O0 -Wall -Wextra src/ornek.c -o build/ornek

echo "[2/3] Program çalıştırılıyor..."
./build/ornek

echo "[3/3] readelf çıktıları üretiliyor..."
readelf -h build/ornek    > ciktilar/readelf_header.txt
readelf -S -W build/ornek > ciktilar/readelf_sections.txt
readelf -l -W build/ornek > ciktilar/readelf_segments.txt
readelf -s -W build/ornek > ciktilar/readelf_symbols.txt

echo "Tamamlandı! Çıktılar 'ciktilar/' dizininde güncellendi."
