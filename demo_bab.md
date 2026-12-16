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

Puji syukur penulis panjatkan ke hadirat Tuhan Yang Maha Esa karena atas rahmat dan karunia-Nya, laporan ini dapat diselesaikan dengan baik dan tepat waktu. Penulis juga mengucapkan terima kasih kepada dosen pembimbing serta seluruh pihak yang telah membantu penyusunan laporan ini, dan pada dokumen Markdown bagian ini ditulis dengan `# KATA PENGANTAR {- .center}` agar tidak bernomor serta rata tengah.

Dalam mengetik isi paragraf di file `.md`, penulis cukup memisahkan setiap paragraf dengan satu baris kosong (`Enter` dua kali) tanpa menambahkan `Tab` ataupun spasi manual di awal baris. Sistem akan otomatis menerapkan gaya `Normal` berupa font Times New Roman 12pt, spasi 1,5, rata kiri-kanan (_justify_), serta indentasi baris pertama sebesar 1,5 cm.

# ABSTRAK {- .center}

Laporan ini merupakan contoh penerapan sistem konversi Markdown ke Word (`.docx`) sesuai format penulisan tugas dan laporan akademik di Program Studi Sarjana Teknologi Informasi, Universitas Udayana. Seluruh bagian awal sebelum bab pertama, seperti Kata Pengantar, Abstrak, Daftar Isi, Daftar Gambar, Daftar Tabel, dan Daftar Kode Program, ditempatkan otomatis pada bagian penomoran halaman Romawi kecil (`i`, `ii`, `iii`, dan seterusnya).

Untuk membuat judul tidak bernomor pada level satu, cukup tambahkan `{-}` atau `{- .center}` di akhir baris heading pada file `.md`. Penomoran halaman Arab (`1`, `2`, `3`, dan seterusnya) akan dimulai ulang secara otomatis dari halaman pertama Bab I tanpa perlu mengatur _section break_ secara manual di Microsoft Word.

**Kata Kunci:** Markdown, Pandoc, Otomatisasi Dokumen, Laporan Akademik.

# Pendahuluan

Setiap paragraf isi laporan minimal terdiri atas tiga baris dan dua kalimat agar pembahasan tersusun utuh dan tidak terpotong terlalu pendek. Apabila judul bab atau satu baris penjelasan tertinggal di bagian bawah halaman, Anda dapat menambahkan `\newpage` pada baris tersendiri di file `.md` untuk memindahkan bagian tersebut ke halaman baru. Pada mode `bab`, setiap heading level satu (`#`) otomatis dimulai pada halaman baru dengan format `BAB <ROMAWI>` di baris pertama dan judul huruf kapital pada baris kedua.

## Aturan Penulisan di Markdown

Saat mengetik di file `.md`, penulis tidak perlu menuliskan angka bab maupun subbab secara manual seperti `1.1` atau `BAB I` karena seluruh penomoran sudah ditangani otomatis oleh template. Cukup gunakan tanda pagar `#` untuk bab utama, `##` untuk subjudul tingkat pertama, `###` untuk subjudul tingkat kedua, serta `####` untuk subjudul tingkat ketiga (`1.1.1.1`). Selain itu, biarkan seluruh paragraf rata kiri pada editor teks tanpa menekan `Tab` di awal kalimat agar indentasi 1,5 cm tetap konsisten di hasil `.docx`.

### Aturan Jarak Anak Pertama

Subjudul yang menjadi anak pertama (`##` tepat setelah `#`, atau `###` tepat setelah `##`) harus selalu berdekatan dengan induknya tanpa baris kosong tambahan agar tetap menjadi satu kesatuan. Di dalam file `.md`, penulis tetap cukup memberi satu baris kosong seperti biasa di antara heading dan paragraf, lalu filter otomatis mendeteksi kedalaman level heading tersebut. Jika anak pertama dipisahkan satu baris kosong dari paragraf induknya, tata letak menjadi terlalu renggang dan melanggar aturan jarak penulisan.

### Aturan Jarak Anak Kedua dan Seterusnya

Berbeda dengan anak pertama, anak kedua dan subjudul seterusnya pada level yang sama (`##` ke `##` atau `###` ke `###`) maupun saat kembali ke level yang lebih tinggi wajib diberi jarak satu baris kosong agar tidak berdesakan. Filter akan menyisipkan satu paragraf kosong bergaya `Normal` secara otomatis tepat sebelum heading tersebut sehingga penulis tidak perlu menambah baris kosong ekstra atau `<br>` di file `.md`. Dengan pola ini, struktur hierarki heading tetap rapi meskipun jumlah subbab bertambah atau berubah urutan.

#### Penulisan Subjudul Tingkat Keempat

Apabila pembahasan membutuhkan rincian lebih dalam hingga empat tingkat, penulis cukup menuliskan empat tanda pagar (`####`) pada file `.md` dan template akan memberi nomor otomatis seperti `1.1.1.1`. Sama seperti subjudul lainnya, penulisan teks paragraf di bawahnya tetap memakai baris kosong standar tanpa indentasi `Tab` manual. Hindari memecah kalimat dalam satu paragraf dengan satu kali `Enter` yang tidak perlu kecuali memang ingin melanjutkan baris dalam paragraf yang sama.

# Tinjauan Pustaka

Sebelum menyisipkan gambar, tabel, maupun kode program, berikan terlebih dahulu paragraf pengantar singkat agar pembaca memahami konteks elemen tersebut. Pada bagian ini, penyisipan gambar cukup ditulis dengan sintaks Markdown `![Judul Gambar](path){#id}` pada baris tersendiri, maka filter akan membungkus gambar ke dalam tabel satu sel rata tengah serta memberi jarak satu baris di atasnya. Contoh hasil penyisipan gambar yang dirujuk secara otomatis dapat dilihat pada @fig:arsitektur.

![Arsitektur Sistem](assets/picture_placeholder.png){#fig:arsitektur}

@fig:arsitektur merupakan contoh penyisipan gambar yang dirujuk menggunakan `@fig:arsitektur` di dalam teks tanpa mengetik nomor `Gambar 2.1` secara manual. Untuk gambar berorientasi vertikal atau sangat tinggi, filter otomatis membatasi tinggi maksimalnya agar gambar beserta _caption_ di bawahnya tetap muat dalam satu halaman. Pastikan baris `![...](...)` dipisahkan satu baris kosong dari paragraf sebelum dan sesudahnya agar dikenali sebagai gambar blok, bukan gambar _inline_.

Selanjutnya, untuk menyisipkan tabel di Markdown cukup tuliskan baris _caption_ `: Judul Tabel {#id}` di atas tabel pipa standar. Filter otomatis menempatkan _caption_ tabel di sebelah kiri atas, mengatur baris agar tidak terpotong di tengah pergantian halaman (`cantSplit`), serta menambahkan jarak `12pt` pada paragraf pertama tepat setelah tabel. Contoh penyisipan tabel dan perujukannya ditunjukkan pada @tbl:pengujian.

: Hasil pengujian sistem {#tbl:pengujian}

| No  | Komponen  | Status |
| :-- | :-------- | :----- |
| 1   | Filter    | Lulus  |
| 2   | Post-proc | Lulus  |

@tbl:pengujian di atas menunjukkan bahwa paragraf pertama setelah tabel otomatis mendapat gaya `After Table` sehingga memiliki jarak atas `12pt` tanpa perlu menekan `Enter` kosong di Word. Anda tidak perlu menambahkan spasi baris manual di file `.md` setelah tabel, cukup tuliskan satu baris kosong standar pemisah paragraf. Seluruh isi sel tabel juga otomatis memakai ukuran huruf 10pt dengan spasi 1,0 agar tampak ringkas dan rapi.

# Metodologi

Untuk menyisipkan potongan kode program di file `.md`, gunakan blok kode pagar tiga (_fenced code block_) yang dilengkapi atribut `{caption="Judul Kode" #id}` pada baris pembukanya. Blok kode tersebut otomatis dibungkus ke dalam tabel satu sel dengan gaya `Code` (Courier New 10pt, spasi 1,0, serta _line wrapping_ aktif agar baris panjang tidak terpotong) dan _caption_ berpenomoran `Kode_Program` di bawahnya. Contoh implementasi beserta rujukan otomatisnya dapat dilihat pada @lst:main.

```c {caption="Program Hitung Luas" #lst:main}
#include <stdio.h>

int main() {
    int panjang = 10, lebar = 5;
    printf("Luas = %d\n", panjang * lebar);
    return 0;
}
```

@lst:main dapat dirujuk dari paragraf mana saja menggunakan `@lst:main`, sehingga penomoran bab dan urutan kode akan selalu sinkron apabila ada penambahan kode program baru. Penulis tidak perlu menuliskan awalan `Kode Program 3.1` di dalam atribut `caption="..."` karena label dan nomor urut dibuat otomatis oleh field Word `STYLEREF` dan `SEQ`. Pastikan tetap memberi satu baris kosong sebelum blok kode pembuka dan sesudah blok kode penutup pada file `.md`.

Selain gambar, tabel, dan kode program, penulisan rumus matematika juga didukung penuh baik dalam bentuk _inline_ di tengah kalimat maupun _display_ pada baris terpisah. Untuk rumus bernomor yang ingin dirujuk di dalam teks, penulis dapat menggunakan format LaTeX `\label{id}` di dalam `$$...$$` ataupun atribut Pandoc `{#id}` di luar tanda `$$` penutup seperti contoh yang dirujuk pada @eq:persamaan dan @eq:persamaan2.

<!-- latex numbering syntax -->

$$a^2 + b^2 = c^2 \label{eq:persamaan}$$

<!-- md numbering syntax -->

$$a^2 + b^2 = c^2$$ {#eq:persamaan2}

Persamaan @eq:persamaan dan @eq:persamaan2 menampilkan rumus di tengah halaman dengan nomor persamaan rata kanan di margin kanan, sedangkan simbol seperti $a$, $b$, dan $c$ pada kalimat ini ditulis memakai `$a$`, `$b$`, dan `$c$` agar menyatu dengan paragraf. Baik rumus _inline_ maupun _display_ otomatis menggunakan font `Cambria Math` sehingga simbol matematika, pangkat, dan pecahan tampil proporsional tanpa bertumpuk.

Apabila suatu persamaan hanya berfungsi sebagai penjelas dan tidak perlu diberi nomor ataupun dirujuk ulang, cukup tuliskan `$$...$$` tanpa `\label{...}` maupun `{#...}` di file `.md`. Rumus tersebut akan otomatis memakai gaya `Equation` rata tengah dengan jarak atas dan bawah `6pt` tanpa indentasi baris pertama `1,5 cm`. Contoh persamaan tidak bernomor ditunjukkan pada deret Taylor berikut ini.

$$f(x) = f(a) + f'(a)(x - a) + \frac{f''(a)}{2!}(x - a)^2 + \frac{f'''(a)}{3!}(x - a)^3 + \cdots$$

Persamaan di atas merupakan contoh persamaan deret Taylor dengan gaya `Equation` yang dipisahkan satu baris kosong dari paragraf sebelum dan sesudahnya di file `.md`. Apabila suatu bagian perlu memakai sitasi pustaka otomatis, cukup aktifkan `bibliography:` dan `citation_style:` pada header YAML lalu kutip kunci pustaka dengan `@kunci` atau `[@kunci]`. Dengan demikian, seluruh isi sitasi dan daftar pustaka di bawah ini akan selalu sinkron saat skrip dijalankan ulang.

# DAFTAR PUSTAKA {- .center}

::: {#refs}
:::
