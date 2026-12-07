# Makefile - ELF Dosya Biçimi İnceleme Projesi

CC      = gcc
CFLAGS  = -O0 -Wall -Wextra
TARGET  = build/ornek
SRC     = src/ornek.c
OUTDIR  = ciktilar

.PHONY: all analyze run clean

all: $(TARGET)

$(TARGET): $(SRC)
	@mkdir -p build
	$(CC) $(CFLAGS) $(SRC) -o $(TARGET)

analyze: $(TARGET)
	@mkdir -p $(OUTDIR)
	readelf -h $(TARGET) > $(OUTDIR)/readelf_header.txt
	readelf -S -W $(TARGET) > $(OUTDIR)/readelf_sections.txt
	readelf -l -W $(TARGET) > $(OUTDIR)/readelf_segments.txt
	readelf -s -W $(TARGET) > $(OUTDIR)/readelf_symbols.txt
	@echo "readelf analiz ciktisi '$(OUTDIR)/' klasorune kaydedildi."

run: $(TARGET)
	./$(TARGET)

clean:
	rm -rf build
