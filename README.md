# magerdoc

**magerdoc** (from Indonesian _"mager"_ — too lazy — + _"doc"_) converts Markdown documents with Pandoc-style YAML metadata into properly formatted Word (`.docx`) academic reports, so you can focus on writing instead of fighting Word formatting. The default layout and formatting rules are based on the report format used by the **Department of Information Technology (TI), Faculty of Engineering (FT), Udayana University**.

## Features

- **Standard Academic Layout**: A4 page (4 cm top/left, 3 cm right/bottom margins), Times New Roman 12pt, 1.5 line spacing, justified text, and 1.5 cm paragraph indentation.
- **Cover & Front Matter**: Generates cover page (supports multi-line `title` with `\n`), `KATA PENGANTAR` / `ABSTRAK` placed in front matter before `DAFTAR ISI`, plus Word fields for `DAFTAR ISI`, `DAFTAR GAMBAR`, `DAFTAR TABEL`, and `DAFTAR KODE PROGRAM`.
- **Section-Aware Page Numbering**: Cover has no page number; front matter uses lowercase Roman numerals (`i, ii, ...`); main body restarts at Arabic `1, 2, ...`.
- **Format Modes**: Supports `default` (numbered `1. Judul`) and `bab` (`BAB I` + uppercase title on the next line, hidden `1.` prefix while preserving `1.1` / `STYLEREF 1` numbering, and automatic page breaks before Heading 1).
- **Zero-Template Setup**: Automatically bootstraps a `reference.docx` from Pandoc's built-in template if none is present.
- **Word-Ready Output**: Enables `updateFields` on open, cleans up unused/duplicate styles, merges `FirstParagraph`/`BodyText` into `Normal`, and focuses the Quick Styles Gallery on `Normal`, `Heading 1`–`4`, and `Code`.
- **Cross-Platform Scripts**: `magerdoc.sh` (Linux/macOS) and `magerdoc.bat` (Windows), with built-in `--setup` and `--demo` commands.

## Prerequisites

- **Pandoc** `>= 3.0` (includes Lua)
- **Python 3** (standard library only; no `pip` packages required)
- **curl** (Linux/macOS, used by `--setup` to download CSL styles)
- **Git** (optional, for cloning the repository)

### Install Prerequisites

You can install dependencies automatically via `./magerdoc.sh --setup` (Linux/macOS) or `magerdoc.bat --setup` (Windows), or install them manually:

**Ubuntu / Debian** (if the apt `pandoc` package is `< 3.0`, download the latest `.deb` from [Pandoc releases](https://github.com/jgm/pandoc/releases)):

```bash
sudo apt update && sudo apt install -y pandoc python3 curl git
```

**Arch Linux**:

```bash
sudo pacman -S pandoc-cli python curl git
```

**macOS** (Homebrew):

```bash
brew install pandoc python curl git
```

**Windows** (`winget`):

```bat
winget install JohnMacFarlane.Pandoc
winget install Python.Python.3.12
winget install Git.Git
```

Verify installations:

```bash
pandoc --version   # should be >= 3.0
python3 --version  # or `python --version` on Windows
```

## Installation

Clone the repository (or download and extract the latest `.zip` from GitHub Releases):

```bash
git clone https://github.com/Krindog7337/magerdoc.git
cd magerdoc
```

Run `--setup` once to verify dependencies and download the citation styles (`src/csl/`):

```bash
chmod +x magerdoc.sh
./magerdoc.sh --setup
```

On Windows:

```bat
.\magerdoc.bat --setup
```

## Usage

### Linux / macOS

```bash
# Build both demos (examples/demo.md and examples/demo_bab.md)
./magerdoc.sh --demo

# Build a custom Markdown file
./magerdoc.sh -i examples/demo.md -o output/demo.docx
./magerdoc.sh --format bab -i examples/demo_bab.md -o output/demo_bab.docx
```

### Windows

```bat
:: Build both demos (examples\demo.md and examples\demo_bab.md)
.\magerdoc.bat --demo

:: Build a custom Markdown file
.\magerdoc.bat -i examples\demo.md -o output\demo.docx
.\magerdoc.bat --format bab -i examples\demo_bab.md -o output\demo_bab.docx
```

### Options

| Option                | Description                                                                     |
| --------------------- | ------------------------------------------------------------------------------- |
| `-i`, `--input`       | Input Markdown file (default: `examples/demo.md`)                               |
| `-o`, `--output`      | Output `.docx` file (default: `output/<input_name>.docx`)                       |
| `-r`, `--reference`   | Reference `.docx` template (default: `reference.docx`, auto-created if missing) |
| `-f`, `--filter`      | Pandoc Lua filter (default: `src/filter.lua`)                                   |
| `--format`            | Format mode: `default` or `bab` (auto-detected from YAML `format:` if omitted)  |
| `--update-reference`  | Also save the patched `reference.docx`                                          |
| `--demo`              | Build `examples/demo.md` and `examples/demo_bab.md` into `output/`              |
| `--setup`, `--config` | Check/install dependencies and download CSL styles into `src/csl/`              |
| `-h`, `--help`        | Show help message                                                               |

### Project Structure

```text
magerdoc/
├── magerdoc.sh                  # Linux/macOS entrypoint
├── magerdoc.bat                 # Windows entrypoint
├── assets/
│   └── logo.png               # Default cover logo (replace with your own)
├── examples/
│   ├── demo.md                # Full feature demo (default mode)
│   ├── demo_bab.md            # Full feature demo (bab mode)
│   ├── header.example.yaml    # Example external YAML metadata
│   ├── example_bib.bib        # Example BibTeX bibliography
│   ├── image_example_h.png    # Horizontal image sample
│   ├── image_example_v.png    # Vertical image sample
│   └── picture_placeholder.png
└── src/
    ├── filter.lua             # Pandoc Lua filter
    ├── reference_format.py    # Reference .docx generator/patcher
    ├── postprocess.py         # Post-processing (lists, page numbers, math, styles)
    └── csl/                   # Downloaded by --setup (gitignored)
```

### External YAML Header

Instead of writing all metadata in every Markdown file, reference a YAML file (see `examples/header.example.yaml`) in your frontmatter:

```yaml
---
header: examples/header.example.yaml
---
```

You can also set `format: bab`, `cover: false`, `daftar_isi: true`, `daftar_gambar: true`, `daftar_tabel: true`, and `daftar_kode: true` in the frontmatter.

### Cross-References

Tag any captioned image, table, code block, or numbered equation with an ID (`{#...}` — any ID name works; `#fig:`/`#tbl:`/`#lst:`/`#eq:` are recommended conventions), then reference it in text with `@`:

````markdown
Lihat @fig:diagram-h, @tbl:pengujian, @lst:main, dan @eq:persamaan.

![Diagram Alur Horizontal](image_example_h.png){#fig:diagram-h}

: Hasil pengujian sistem {#tbl:pengujian}

| No  | Kolom 1 |
| --- | ------- |
| 1   | Isi     |

```c {caption="Program Hitung Luas" #lst:main}
int main() { return 0; }
```
````

The filter wraps the caption label + number in a Word bookmark and turns `@id` into a clickable `REF` field (`Gambar 1.1`, `Tabel 1.1`, `Kode Program 1.1`, `(1.1)`).

### Bibliography & Citations

Add `bibliography:` and `citation_style:` in your YAML frontmatter (or `examples/header.example.yaml`):

```yaml
---
bibliography: example_bib.bib
citation_style: apa # apa | mla | chicago-note | chicago-author-date | harvard | ieee
---
```

Cite entries in Markdown using `@key` or `[@key]`, and place `::: {#refs} :::` under `# DAFTAR PUSTAKA {- .center}`:

```markdown
Menurut @pratiwi_campur_2026, alih kode sering terjadi [@gloria_wiryajaya_pergeseran_2024].

# DAFTAR PUSTAKA {- .center}

::: {#refs}
:::
```

- **Syncing**: Pandoc `--citeproc` generates both in-text citations and the bibliography from the same `.bib` + `.csl` source—only cited entries appear (unless `nocite: "@*"` is set), and re-running the script updates numbering/sorting automatically.
- **Supported styles** (downloaded via `--setup` into `src/csl/`): `apa`, `mla`, `chicago-note` (Notes-Bibliography), `chicago-author-date`, `harvard`, `ieee` (or set `csl: path/to/custom.csl`).
- Citation and bibliography links keep `Hyperlink` black without underline.

### Equations

Both inline (`$...$`) and display (`$$...$$`) equations are supported and formatted with `Cambria Math`:

```markdown
Inline math $a^2 + b^2 = c^2$ inside a paragraph.

Unnumbered centered display equation:

$$f(x) = f(a) + f'(a)(x - a) + \cdots$$

Numbered display equations (using Pandoc `{#...}` outside `$$` or LaTeX `\label{...}` inside `$$`), referenced via `@eq:persamaan` / `@eq:persamaan2`:

$$a^2 + b^2 = c^2 \label{eq:persamaan}$$
$$a^2 + b^2 = c^2$$ {#eq:persamaan2}
```

## What works now

- Cover page (`title` with `\n` support, `cover`, `logo`, `supervisor`, `students`, `program`, `faculty`, `university`, `year`, `cover_footer`)
- Front-matter lists (`daftar_isi`, `daftar_gambar`, `daftar_tabel`, `daftar_kode` with `*_title` overrides) styled with `Heading 1 Unnumbered`
- Section-aware page numbering (none on cover, `i, ii, ...` on front matter, `1, 2, ...` on main body)
- Headings 1–4 (`1.`, `1.1`, `1.1.1`, `1.1.1.1`), unnumbered Heading 1 (`{-}` / `{- .center}`), and `bab` format (`--format bab` / `format: bab`)
- Page breaks via `\newpage` or `\pagebreak` (deduplicated so consecutive breaks never create blank pages)
- Tables with top-left caption, `12pt` post-table paragraph spacing, and `cantSplit` rows
- Centered images in 1×1 table with automatic vertical image max-height (`17cm`)
- Code blocks in 1×1 table (`Code` style, line wrapping enabled, `Kode_Program` `SEQ` identifier)
- Cross-references for images, tables, code blocks, and numbered equations (`{#id}` / `\label{id}` + `@id`)
- Equations: inline (`$...$`), unnumbered display (`$$...$$` in `Equation` style), and numbered display (`Equation Numbered` style with right-aligned `(chapter.n)`) formatted in `Cambria Math`
- Bibliography & citations via `--citeproc` (`apa`, `mla`, `chicago-note`, `chicago-author-date`, `harvard`, `ieee`) with black, non-underlined `Hyperlink` styling
- Word `updateFields` on open and style cleanup (`Normal`, `Heading 1`–`4`, and `Code` in Quick Styles Gallery)

## Things to do

- Custom table column widths
- Multiple images in one table

## License

Licensed under the [GNU General Public License v3.0](LICENSE). The GPLv3 license applies to the **magerdoc** scripts and filter—not to your Markdown content or generated `.docx` documents.

_(Note: CSL citation styles downloaded via `--setup` into `src/csl/` are licensed by Citation Style Language under CC BY-SA 3.0.)_
