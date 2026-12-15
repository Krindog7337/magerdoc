# Penda Unud Generator

This tool converts Markdown documents with Pandoc-style metadata into formatted Word (`.docx`) documents, based on the report template used by the Department of Information Technology, Udayana University.

## Features

- **Standard Compliance**: A4 layout (4 cm top/left, 3 cm right/bottom margins), Times New Roman 12pt, 1.5 line spacing, and 1.5 cm paragraph indentation.
- **Automatic Formatting**: Generates cover page, Table of Contents (`DAFTAR ISI`), numbered/unnumbered headings, 1×1 tables for images/code blocks, and Word `STYLEREF` + `SEQ` captions.
- **Format Modes**: Supports `default` (standard numbered `1. Judul`) and `bab` (`BAB I` + uppercase title with page breaks before Heading 1).
- **Zero-Template Setup**: Automatically bootstraps a `reference.docx` from Pandoc's built-in template if none is present.
- **Cross-Platform Scripts**: `script.sh` (Linux/macOS) and `script.bat` (Windows).

## Prerequisites

- **Pandoc** `>= 3.0` (includes Lua)
- **Python 3** (standard library only; no `pip` packages required)

## Usage

### Linux / macOS

```bash
chmod +x script.sh
./script.sh -i demo.md -o output/demo.docx
```

### Windows

```bat
script.bat -i demo.md -o output\demo.docx
```

### Options

| Option               | Description                                                        |
| -------------------- | ------------------------------------------------------------------ |
| `-i`, `--input`      | Input Markdown file (default: `demo.md`)                           |
| `-o`, `--output`     | Output `.docx` file (default: `output/<input_name>.docx`)          |
| `-r`, `--reference`  | Reference `.docx` template (default: `reference.docx`, auto-created if missing) |
| `-f`, `--filter`     | Pandoc Lua filter (default: `filter.lua`)                          |
| `--format`           | Format mode: `default` or `bab` (default: `default`)               |
| `--update-reference` | Also save the patched `reference.docx`                             |
| `-h`, `--help`       | Show help message                                                  |

### External YAML Header

Instead of writing all metadata in every Markdown file, you can reference a YAML file (see `header.example.yaml`) in your frontmatter:

```yaml
---
header: header.example.yaml
---
```

## What works now

- Cover page (`title`, `logo`, `supervisor`, `students`, `program`, `faculty`, `university`, `year`, `cover_footer`)
- Table of Contents (`daftar_isi: true`, `daftar_isi_title`)
- Headings (`Heading 1`–`Heading 3`), unnumbered Heading 1 (`{-}` / `{.unnumbered}`, optional `{- .center}` / `{- align=center}`)
- `bab` format (`--format bab`): page break before Heading 1, hidden `1.` prefix with `BAB <ROMAN>` and uppercase title on the next line
- Page breaks via `\newpage` or `\pagebreak`
- Tables with top-left caption, centered images in 1×1 table, code blocks in 1×1 table, and Word field captions (`Gambar`, `Tabel`, `Kode Program`)

## Things to do

- Cross-reference for table, image, and code block
- Equation with proper style
- Bibliography with proper style
