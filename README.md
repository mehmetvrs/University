# ELF Dosya Biçimi: Başlık, Bölüm ve Segment Yapısının `readelf` ile İncelenmesi

Bu proje, Linux işletim sisteminde derlenen çalıştırılabilir dosyaların standart ikili biçimi olan **ELF (Executable and Linkable Format)** yapısını kendi derlediğimiz bir C programı üzerinden `readelf` aracıyla incelemek, **etiketli ELF yapı şemasını** çıkarmak ve elde edilen bulguları teorik beklentilerle karşılaştırmak amacıyla hazırlanmıştır.

---

## İçindekiler

1. [ELF Dosya Biçimi Nedir?](#1-elf-dosya-biçimi-nedir)
2. [Yöntem ve Uygulama Adımları](#2-yöntem-ve-uygulama-adımları)
3. [`readelf` Analiz Bulguları](#3-readelf-analiz-bulguları)
4. [Etiketli ELF Yapı Şeması (Somut Çıktı)](#4-etiketli-elf-yapı-şeması-somut-çıktı)
5. [Sonuç ve Değerlendirme](#5-sonuç-ve-değerlendirme)
   - [Bulguların Beklenen Davranışla Karşılaştırılması](#51-bulguların-beklenen-davranışla-karşılaştırılması)
   - [Yöntemin ve Aracın Sınırları](#52-yöntemin-ve-aracın-sınırları)
   - [Mühendislik Çıkarımları](#53-mühendislik-çıkarımları)
6. [Proje Dizin Yapısı ve Çalıştırma](#6-proje-dizin-yapısı-ve-çalıştırma)

---

## 1. ELF Dosya Biçimi Nedir?

**ELF (Executable and Linkable Format)**; Linux ve pek çok UNIX benzeri işletim sisteminde çalıştırılabilir programlar (`executables`), nesne dosyaları (`.o`), paylaşımlı kütüphaneler (`.so`) ve çekirdek dökümleri (`core dumps`) için kullanılan standart ikili dosya biçimidir.

ELF tasarımı aynı dosyaya **iki farklı bakış açısı** sunar:

- **Bağlama Görünümü (Linking View — Bölümler / Sections):** Derleyici (`gcc`) ve bağlayıcı (`ld`) dosyayı `.text`, `.rodata`, `.data`, `.bss`, `.symtab` gibi mantıksal **bölümler (sections)** halinde düzenler. Bu görünüm dosyanın sonundaki **Section Header Table (SHT)** ile tarif edilir.
- **Çalıştırma Görünümü (Execution View — Segmentler / Segments):** İşletim sistemi yükleyicisi (loader) programı RAM'e yüklerken tek tek bölümlere değil, aynı bellek izinlerine sahip bölümlerin gruplandığı **segmentlere (`PT_LOAD`)** bakar. Bu görünüm **Program Header Table (PHT)** ile tarif edilir.

---

## 2. Yöntem ve Uygulama Adımları

Analizde farklı ELF bölümlerinin davranışını somut biçimde gözlemleyebilmek için her bellek bölgesine karşılık gelen veri türlerini içeren özel bir C kaynak kodu ([`src/ornek.c`](src/ornek.c)) yazılmıştır:

| Kaynak Koddaki Tanım | Türü | Hedeflenmesi Beklenen ELF Bölümü |
| :--- | :--- | :--- |
| `const char PROJE_BASLIGI[]`, `const int SURUM_NO = 1` | Salt okunur sabitler | `.rodata` |
| `int baslangic_sayaci = 42`, `int aktif_durum = 1` | İlk değer atanmış global değişkenler | `.data` |
| `int veri_tamponu[64]` | İlk değer atanmamış global dizi (256 bayt) | `.bss` |
| `kare_hesapla()` ve `main()` fonksiyonları | Makine buyrukları (çalıştırılabilir kod) | `.text` |

### Uygulanan Komutlar

1. **Derleme (Optimizasyon kapalı, semboller korunarak):**
   ```bash
   gcc -O0 -Wall -Wextra src/ornek.c -o build/ornek
   ```
   > `-O0` bayrağı, derleyicinin kullanılmayan ya da sabit değişkenleri sadeleştirerek (inlining / constant folding) bölümlerden silmesini önlemek için seçilmiştir.

2. **`readelf` ile Başlık, Bölüm, Segment ve Sembol İncelemesi:**
   ```bash
   readelf -h build/ornek    > ciktilar/readelf_header.txt    # Ana ELF başlığı
   readelf -S -W build/ornek > ciktilar/readelf_sections.txt  # Bölüm başlıkları (Sections)
   readelf -l -W build/ornek > ciktilar/readelf_segments.txt  # Program başlıkları (Segments)
   readelf -s -W build/ornek > ciktilar/readelf_symbols.txt   # Sembol tablosu (.dynsym & .symtab)
   ```

---

## 3. `readelf` Analiz Bulguları

Ham çıktıların tamamı [`ciktilar/`](ciktilar/) dizininde yer almaktadır. Öne çıkan bulgular aşağıda özetlenmiştir:

### 3.1. ELF Başlığı (`readelf -h`)
Tam çıktı: [`ciktilar/readelf_header.txt`](ciktilar/readelf_header.txt)

```text
Magic:   7f 45 4c 46 02 01 01 00 00 00 00 00 00 00 00 00
Class:                             ELF64
Data:                              2's complement, little endian
Type:                              DYN (Position-Independent Executable file)
Machine:                           Advanced Micro Devices X86-64
Entry point address:               0x1060
Start of program headers:          64 (bytes into file)
Start of section headers:          14280 (bytes into file)
Size of this header:               64 (bytes)
Number of program headers:         13 (her biri 56 bayt)
Number of section headers:         31 (her biri 64 bayt)
```

- **Sihirli Baytlar (`7f 45 4c 46`):** İlk bayt `0x7f`, izleyen üç bayt ise ASCII karşılığı `'E' (0x45)`, `'L' (0x4c)`, `'F' (0x46)` karakterleridir. Linux çekirdeği dosyayı çalıştırmadan önce bu imzayı doğrular.
- **Giriş Noktası (`0x1060`):** İşlemcinin ilk çalıştıracağı buyruk adresidir. Doğrudan `main()` (`0x115b`) fonksiyonunu değil, C çalışma zamanı başlangıç rutini olan `_start` (`0x1060`) sembolünü gösterir.

### 3.2. Temel Bölümler (`readelf -S`) ve Sembol Eşleşmesi (`readelf -s`)
Tam çıktılar: [`ciktilar/readelf_sections.txt`](ciktilar/readelf_sections.txt) ve [`ciktilar/readelf_symbols.txt`](ciktilar/readelf_symbols.txt)

| `[Nr]` | Bölüm Adı | Tür (`Type`) | Sanal Adres | Dosya Ofseti | Boyut (`Size`) | Bayrak (`Flg`) | Koddaki Karşılığı (`readelf -s` ile doğrulanan) |
| :---: | :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| `[ 1]` | `.interp` | `PROGBITS` | `0x0318` | `0x0318` | `0x001c` (28 B) | `A` | `/lib64/ld-linux-x86-64.so.2` dinamik yükleyici yolu |
| `[16]` | `.text` | `PROGBITS` | `0x1060` | `0x1060` | `0x0195` (405 B) | `AX` | `_start` (`0x1060`), `kare_hesapla` (`0x1149`), `main` (`0x115b`) |
| `[18]` | `.rodata` | `PROGBITS` | `0x2000` | `0x2000` | `0x0064` (100 B) | `A` | `PROJE_BASLIGI` (`0x2010`, 25 B), `SURUM_NO` (`0x202c`, 4 B) |
| `[25]` | `.data` | `PROGBITS` | `0x4000` | `0x3000` | `0x0018` (24 B) | `WA` | `baslangic_sayaci` (`0x4010`, 4 B), `aktif_durum` (`0x4014`, 4 B) |
| `[26]` | `.bss` | `NOBITS` | `0x4020` | `0x3018` | `0x0120` (288 B) | `WA` | `veri_tamponu[64]` (`0x4040`, 256 B) — Diskte yer kaplamaz! |
| `[28]` | `.symtab` | `SYMTAB` | `0x0000` | `0x3048` | `0x0480` (1152 B) | *(yok)* | 48 adet sembol kaydı (`A` bayrağı yok, RAM'e yüklenmez) |
| `[30]` | `.shstrtab` | `STRTAB` | `0x0000` | `0x36ad` | `0x011a` (282 B) | *(yok)* | Bölüm adlarını (`.text`, `.data` vb.) tutan metin tablosu |

### 3.3. Program Başlıkları ve Segment Eşlemesi (`readelf -l`)
Tam çıktı: [`ciktilar/readelf_segments.txt`](ciktilar/readelf_segments.txt)

Dosyadaki 31 bölüm, çalışma zamanında belleğe yüklenirken **4 adet `LOAD` segmenti** altında toplanmıştır:

1. **`LOAD #1` (`R` — Salt Okunur):** `0x0000..0x0628` -> ELF Header, PHT, `.interp`, `.dynsym`, `.rela.*`
2. **`LOAD #2` (`R E` — Okunur ve Çalıştırılır):** `0x1000..0x1205` -> `.init`, `.plt`, `.text`, `.fini`
3. **`LOAD #3` (`R` — Salt Okunur):** `0x2000..0x2168` -> `.rodata`, `.eh_frame_hdr`, `.eh_frame`
4. **`LOAD #4` (`R W` — Okunur ve Yazılır):** `0x3db8..0x4140` -> `.init_array`, `.dynamic`, `.got`, `.data`, `.bss`
   - Dikkat çekici bulgu: Bu segmentin **diskteki boyutu (`FileSiz = 0x0260` / 608 B)** iken **bellekteki boyutu (`MemSiz = 0x0388` / 904 B)** değerindedir. Aradaki **296 baytlık fark**, hizalama dolgusu ve `.bss` bölümünün (`0x120` = 288 B) çalışma anında RAM'de sıfırlanarak açılmasından kaynaklanır.

---

## 4. Etiketli ELF Yapı Şeması (Somut Çıktı)

Aşağıdaki etiketli yapı şeması, incelediğimiz `build/ornek` dosyasının gerçek ofset, boyut, bölüm ve segment eşlemelerine dayanarak hazırlanmıştır (Kaynak dosya: [`sema/elf_yapi_semasi.svg`](sema/elf_yapi_semasi.svg)):

![Etiketli ELF Yapı Şeması](sema/elf_yapi_semasi.svg)

### Şema Akış Özeti (Mermaid Diyagramı)

```mermaid
flowchart LR
    subgraph HEADER["ELF Header (0x0000 - 64B)"]
        M["Magic: 7f 45 4c 46\nType: DYN (PIE)\nEntry: 0x1060"]
    end

    subgraph DISK["Diskteki Dosya Yapısı (Sections)"]
        PHT["Program Header Table\n0x0040 (728 B)"]
        TEXT[".init / .plt / .text / .fini\n0x1000 (AX)"]
        RODATA[".rodata / .eh_frame\n0x2000 (A)"]
        DATA[".dynamic / .got / .data\n0x2db8..0x3018 (WA)"]
        BSS[".bss (NOBITS)\nOfset: 0x3018 (Diskte 0 B)"]
        META[".comment / .symtab / .strtab\n0x3018..0x37c7"]
        SHT["Section Header Table\n0x37c8 (1984 B)"]
    end

    subgraph RAM["Çalışma Zamanı Belleği (PT_LOAD Segments)"]
        L1["LOAD #1 (R)\n0x0000..0x0628"]
        L2["LOAD #2 (R+E)\n0x1000..0x1205"]
        L3["LOAD #3 (R)\n0x2000..0x2168"]
        L4["LOAD #4 (R+W)\n0x3db8..0x4140\nFileSiz: 608B < MemSiz: 904B"]
    end

    M -->|"e_phoff = 64"| PHT
    M -->|"e_shoff = 14280"| SHT
    PHT --> L1
    TEXT --> L2
    RODATA --> L3
    DATA --> L4
    BSS -.->|"RAM'de sıfırlanarak ayrılır"| L4
```

---

## 5. Sonuç ve Değerlendirme

### 5.1. Bulguların Beklenen Davranışla Karşılaştırılması

| İncelenen Özellik | Teorik / İlk Beklenti | `readelf` ile Gözlemlenen Bulgu | Değerlendirme ve Nedeni |
| :--- | :--- | :--- | :--- |
| **ELF Dosya Türü (`Type`)** | Çalıştırılabilir bir dosya derlediğimiz için `EXEC` olması beklenir. | **`DYN` (Position-Independent Executable)** olarak görünmektedir. | Modern GCC derleyicileri güvenlik için **ASLR** (Adres Alanı Düzeni Rastgeleleştirme) destekli **PIE** üretir. Böylece program her çalıştığında RAM'de rastgele bir taban adrese yerleşebilir. (`-no-pie` ile derlenirse `EXEC` olur.) |
| **Giriş Noktası (`Entry point`)** | Programın `main()` fonksiyonundan (`0x115b`) başlaması beklenir. | Giriş noktası **`0x1060` (`_start`)** adresidir. | `main()` çalışmadan önce C çalışma zamanı (`Scrt1.o` içindeki `_start`) yığını hazırlar ve `__libc_start_main` üzerinden `main()` fonksiyonunu çağırır. |
| **`.bss` Bölümünün Disk Boyutu** | `int veri_tamponu[64]` dizisi 256 bayt olduğundan dosyayı 256 bayt büyütmesi beklenebilir. | `.bss` boyutu `0x120` (288 B) görünmesine rağmen sonraki bölüm `.comment` **aynı dosya ofsetinden (`0x3018`)** başlar. | `.bss` bölümü `NOBITS` türündedir. İlk değeri olmayan veriler için diskte sıfır dizisi saklamak yerine yalnızca boyut bilgisi tutulur; yükleyici bu alanı RAM'de açar (`MemSiz > FileSiz`). |
| **Değişken ve Fonksiyon Yerleşimi** | Kodların `.text`, sabitlerin `.rodata`, ilk değerli değişkenlerin `.data` içine düşmesi beklenir. | Sembol tablosunda `kare_hesapla` `[16] .text`, `PROJE_BASLIGI` `[18] .rodata`, `baslangic_sayaci` `[25] .data` içinde doğrulanmıştır. | Bulgular C bellek modeli ve ELF teorisiyle **birebir örtüşmektedir**. |
| **Bölüm Sayısı** | Yalnızca yazdığımız koda ait 4-5 bölüm oluşması beklenebilir. | Toplam **31 bölüm** ve **13 segment** oluşmuştur. | Dinamik bağlama (`.plt`, `.got`, `.dynsym`), hata yakalama (`.eh_frame`) ve derleyici meta verileri standart bir Linux ikilisinin ayrılmaz parçasıdır. |

### 5.2. Yöntemin ve Aracın Sınırları

1. **Yalnızca Statik Yapı Analizi Yapabilmesi:** `readelf`, dosyayı çalıştırmadan disk üzerindeki başlık ve tabloları okur. Çalışma zamanında ASLR tarafından atanan gerçek bellek adreslerini, yığın (`stack`) ve öbek (`heap`) büyümelerini veya dinamik kütüphanelerin (`libc.so.6`) RAM'de nereye eşlendiğini gösteremez (bunun için `gdb`, `/proc/<pid>/maps` veya `strace` gerekir).
2. **Makine Kodunu (Disassembly) Çözümlememesi:** `readelf`, `.text` bölümünün adresini ve 405 bayt olduğunu gösterir; ancak içindeki x86-64 makine buyruklarını (`push`, `mov`, `imul`, `call`) assembly diline çevirmez (bunun için `objdump -d` gereklidir).
3. **Soyulmuş (`stripped`) veya Gizlenmiş İkililerde Bilgi Kaybı:** Bir ELF dosyasına `strip` komutu uygulandığında `.symtab` ve `.strtab` bölümleri silinir. Program sorunsuz çalışmaya devam eder çünkü yükleyici yalnızca Program Header Table'a (PHT) ihtiyaç duyar; ancak `readelf -s` ile `main` veya `kare_hesapla` gibi kullanıcı sembollerinin isimleri artık görülemez. Ayrıca bozuk/kasıtlı değiştirilmiş SHT tabloları `readelf -S` çıktısını yanıltabilir.
4. **Derleyici Optimizasyonuna Bağımlılık:** Aynı kaynak kod `-O2` veya `-O3` ile derlendiğinde derleyici `kare_hesapla(42)` hesabını derleme zamanında `1764` olarak sabitleyebilir ve bazı değişken/fonksiyon sembollerini tamamen ortadan kaldırabilir.

### 5.3. Mühendislik Çıkarımları

İnceleme sonucunda elde edilen başlıca çıkarımlar şunlardır:

1. **Çıkarım 1 — Güvenlik ve Donanım Koruması ELF Tasarımının Merkezindedir (`W^X`, `PIE`, `RELRO`):**
   `readelf -l` çıktısında hiçbir `LOAD` segmentinin aynı anda hem **Yazılabilir (`W`)** hem de **Çalıştırılabilir (`E`)** olmadığı görülmüştür (`.text` -> `R E`, `.data` -> `R W`, `GNU_STACK` -> `R W`). **W^X (Write XOR Execute)** adı verilen bu ilke, belleğe dışarıdan yazılan bir verinin işlemci buyruğu gibi çalıştırılmasını (bellek taşması / shellcode saldırılarını) donanım düzeyinde engeller. Ayrıca `DYN` (PIE) türü ve `GNU_RELRO` segmenti modern derleyicilerin güvenliği varsayılan olarak ikili yapıya gömdüğünü kanıtlar.
2. **Çıkarım 2 — `NOBITS` (`.bss`) Mekanizması Depolama ve Yükleme Verimliliği Sağlar:**
   İlk değer atanmamış büyük global dizilerin diskteki ELF dosyasında **sıfır bayt** yer kaplaması (`FileSiz < MemSiz`), özellikle gömülü sistemlerde ve ağ üzerinden dağıtılan yazılımlarda dosya boyutunu dramatik biçimde küçültür.
3. **Çıkarım 3 — Bölüm Tablosu (SHT) Bağlayıcı İçindir, İşletim Sistemi İçin Zorunlu Değildir:**
   ELF'in ikili görünüm mimarisi sayesinde `.symtab`, `.strtab`, `.comment` ve hatta Section Header Table (SHT) çalışma anında RAM'e yüklenmez. İşletim sistemi çekirdeği yalnızca PHT içindeki `PT_LOAD` ve `PT_INTERP` kayıtlarına bakarak süreci başlatır.

---

## 6. Proje Dizin Yapısı ve Çalıştırma

```text
elf-dosya-bicimi/
├── README.md                      # Proje raporu, şema ve değerlendirme
├── Makefile                       # Otomatik derleme ve readelf analiz hedefleri
├── analiz.sh                      # Tek komutla derleme ve çıktı üretme betiği
├── src/
│   └── ornek.c                    # İncelenen örnek C kaynak kodu
├── sema/
│   └── elf_yapi_semasi.svg        # Etiketli ELF64 dosya ve bellek yapı şeması
└── ciktilar/
    ├── readelf_header.txt         # readelf -h çıktısı
    ├── readelf_sections.txt       # readelf -S -W çıktısı
    ├── readelf_segments.txt       # readelf -l -W çıktısı
    └── readelf_symbols.txt        # readelf -s -W çıktısı
```

### Linux veya WSL (Ubuntu) Üzerinde Yeniden Üretme

```bash
# 1. Derleme ve tüm readelf çıktılarını otomatik üretme
make analyze

# 2. Derlenen programı çalıştırma
make run
```
