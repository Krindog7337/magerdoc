---
header: header.example.yaml
format: bab
daftar_isi: true
daftar_gambar: true
daftar_tabel: true
daftar_kode: true
# bibliography: assets/example/example_bib.bib
# citation_style: apa
---

# KATA PENGANTAR {- .center}

Puji syukur penulis panjatkan ke hadirat Tuhan Yang Maha Esa karena atas rahmat dan karunia-Nya, laporan ini dapat diselesaikan dengan baik dan tepat waktu. Penulis juga mengucapkan terima kasih kepada dosen pembimbing serta seluruh pihak yang telah membantu selama penyusunan laporan ini.

Penulis menyadari bahwa laporan ini masih memiliki kekurangan. Oleh karena itu, kritik dan saran yang membangun sangat diharapkan demi penyempurnaan di masa mendatang.

# ABSTRAK {- .center}

Laporan ini membahas implementasi sistem konversi dokumen Markdown menjadi dokumen Word (`.docx`) secara otomatis sesuai standar penulisan laporan akademik Program Studi Sarjana Teknologi Informasi, Universitas Udayana. Sistem memanfaatkan Pandoc, Lua filter, serta skrip pascapemrosesan Python untuk mengatur tata letak halaman, penomoran bab, daftar isi, daftar gambar, daftar tabel, dan referensi silang.

**Kata Kunci:** Markdown, Pandoc, Otomatisasi Dokumen, Laporan Akademik.

# Pendahuluan

Dalam membuat penulisan paragraf minimal terdiri dari 3 baris dan 2 kalimat. Jika judul dan/atau 1 baris penjelasan judul tertinggal pada akhir halaman berikan spasi agar judul sampai ke halaman berikutnya.

## Latar Belakang

Menurut diah, fenomena campur kode di media sosial dipengaruhi oleh perkembangan teknologi dan budaya pop. Penggunaan istilah baku juga merujuk pada pedoman resmi.

## Rumusan Masalah

Berbeda dengan anak pertama, anak-anak lainnya harus memberi jarak satu baris untuk sang kakak agar tidak berdesakan. Mereka pun akan mendapatkan konsekuensi jika melanggar.

# Tinjauan Pustaka

Kembali pada penjelasan awal bahwa selain anak pertama, anak kedua dan seterusnya harus memberikan ruang satu baris. Selanjutnya, contoh penyisipan gambar dapat dilihat pada @fig:arsitektur.

![Arsitektur Sistem](assets/picture_placeholder.png){#fig:arsitektur}

@fig:arsitektur merupakan contoh penyisipan gambar. Gambar dibungkus dengan 1 _cell table_ dan diberi caption otomatis di bawahnya.

: Hasil pengujian sistem {#tbl:pengujian}

| No  | Komponen  | Status |
| :-- | :-------- | :----- |
| 1   | Filter    | Lulus  |
| 2   | Post-proc | Lulus  |

@tbl:pengujian merupakan contoh penyisipan tabel dengan caption di atas tabel dan jarak paragraf sesudahnya.

# Metodologi

Berikut adalah contoh penyisipan kode program yang dirujuk melalui @lst:main.

```c {caption="Program Hitung Luas" #lst:main}
#include <stdio.h>

int main() {
    int panjang = 10, lebar = 5;
    printf("Luas = %d\n", panjang * lebar);
    return 0;
}
```

@lst:main menunjukkan kode program dengan gaya `Code` (Courier New 10pt, spasi 1.0) dan penomoran `Kode_Program`.

Berikut adalah contoh equation pada dokumen yang dirujuk melalui @eq:persamaan.

$$a^2 + b^2 = c^2 \label{eq:persamaan}$$

Persamaan di atas merupakan persamaan teori pitagoras, dimana $a$ merupakan sisi depan, $b$ merupakan sisi samping, dan $c$ merupakan sisi miring.

Berikut adalah contoh equation pada dokumen yang tidak dirujuk.

$$f(x) = f(a) + f'(a)(x - a) + \frac{f''(a)}{2!}(x - a)^2 + \frac{f'''(a)}{3!}(x - a)^3 + \cdots$$

Persamaan di atas merupakan persamaan deret taylor matematika dengan gaya $Equation$.

# DAFTAR PUSTAKA {- .center}

::: {#refs}
:::
