"""Post-process pandoc .docx output:
- Fix list indents (pandoc ignores the reference doc for these).
- Add page numbering footers (cover: none, front matter: lowerRoman, body: decimal from 1).
- Enable Word's updateFields on open.

Usage: python postprocess.py output.docx
"""
import os
import re
import shutil
import sys
import zipfile

HANG = 851  # 1.5 cm in twips

FOOTER_RPR = (
    '<w:rPr><w:rFonts w:ascii="Times New Roman" w:hAnsi="Times New Roman" w:cs="Times New Roman"/>'
    '<w:sz w:val="24"/><w:szCs w:val="24"/></w:rPr>'
)
FOOTER_XML = (
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<w:ftr xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
    '<w:p><w:pPr><w:jc w:val="center"/></w:pPr>'
    f'<w:r>{FOOTER_RPR}<w:fldChar w:fldCharType="begin"/></w:r>'
    f'<w:r>{FOOTER_RPR}<w:instrText xml:space="preserve"> PAGE </w:instrText></w:r>'
    f'<w:r>{FOOTER_RPR}<w:fldChar w:fldCharType="separate"/></w:r>'
    f'<w:r>{FOOTER_RPR}<w:t>1</w:t></w:r>'
    f'<w:r>{FOOTER_RPR}<w:fldChar w:fldCharType="end"/></w:r>'
    '</w:p></w:ftr>'
)
FOOTER_CT = (
    '<Override PartName="/word/footer1.xml" '
    'ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"/>'
)


def fix_abstract(m):
    block = m.group(0)
    if int(m.group(1)) < 990 or "<w:pStyle" in block:  # 0-5 = heading numbering from the reference
        return block

    def fix_lvl(lm):
        lvl = int(lm.group(1))
        left = HANG * (lvl + 1)
        return re.sub(r'<w:ind [^>]*/>', f'<w:ind w:left="{left}" w:hanging="{HANG}"/>', lm.group(0))

    return re.sub(r'<w:lvl w:ilvl="(\d+)".*?</w:lvl>', fix_lvl, block, flags=re.S)


def next_rid(rels_xml: str) -> str:
    ids = [int(x) for x in re.findall(r'Id="rId(\d+)"', rels_xml)]
    return f"rId{(max(ids) + 1) if ids else 1}"


def patch_document_sections(doc_xml: str, footer_rid: str) -> str:
    # Find the final (body-level) sectPr
    sect_matches = list(re.finditer(r"<w:sectPr\b.*?</w:sectPr>", doc_xml, flags=re.S))
    if not sect_matches:
        return doc_xml
    final_m = sect_matches[-1]
    final_sect = final_m.group(0)

    pg_sz = (re.search(r"<w:pgSz\b[^>]*/?>", final_sect) or [None])[0] or ""
    pg_mar = (re.search(r"<w:pgMar\b[^>]*/?>", final_sect) or [None])[0] or ""
    cols = (re.search(r"<w:cols\b[^>]*/?>", final_sect) or [None])[0] or ""
    layout_tail = f"{pg_sz}{pg_mar}{cols}"
    footer_ref = f'<w:footerReference w:type="default" r:id="{footer_rid}"/>'

    def rebuild_sect(sect_xml: str, is_final: bool) -> str:
        is_front = 'w:fmt="lowerRoman"' in sect_xml
        # Preserve inner elements (like footnotePr or type) while updating footerReference/layout/pgNumType
        if is_final:
            inner = re.sub(r"<w:footerReference\b[^>]*/>", "", sect_xml)
            inner = re.sub(r"<w:pgNumType\b[^>]*/>", "", inner)
            inner = re.sub(r"^(<w:sectPr\b[^>]*>)", rf"\1{footer_ref}", inner, count=1)
            inner = inner.replace("</w:sectPr>", '<w:pgNumType w:fmt="decimal" w:start="1"/></w:sectPr>')
            return inner
        # Inline section break (cover or front matter)
        fref = footer_ref if is_front else ""
        pgnum = '<w:pgNumType w:fmt="lowerRoman" w:start="1"/>' if is_front else ""
        return f'<w:sectPr>{fref}<w:type w:val="nextPage"/>{layout_tail}{pgnum}</w:sectPr>'

    parts = []
    last = 0
    for idx, m in enumerate(sect_matches):
        parts.append(doc_xml[last:m.start()])
        parts.append(rebuild_sect(m.group(0), is_final=(idx == len(sect_matches) - 1)))
        last = m.end()
    parts.append(doc_xml[last:])
    return "".join(parts)


MATH_RPR = '<w:rPr><w:rFonts w:ascii="Cambria Math" w:hAnsi="Cambria Math" w:cs="Cambria Math"/></w:rPr>'


def patch_math_fonts(doc_xml: str) -> str:
    def fix_mr(m):
        mr = m.group(0)
        if "<w:rPr" in mr:
            return mr
        return mr.replace("<m:t", MATH_RPR + "<m:t", 1)

    return re.sub(r"<m:r>.*?</m:r>", fix_mr, doc_xml, flags=re.S)


def patch_table_cantsplit(doc_xml: str) -> str:
    def fix_tbl(m):
        tbl = m.group(0)
        if 'w:val="SourceCode"' in tbl:
            return tbl

        def fix_tr(rm):
            tr = rm.group(0)
            if "<w:cantSplit" in tr:
                return tr
            if "<w:trPr>" in tr:
                return tr.replace("<w:trPr>", "<w:trPr><w:cantSplit/>", 1)
            return tr.replace("<w:tr>", "<w:tr><w:trPr><w:cantSplit/></w:trPr>", 1)

        return re.sub(r"<w:tr>.*?</w:tr>", fix_tr, tbl, flags=re.S)

    return re.sub(r"<w:tbl>.*?</w:tbl>", fix_tbl, doc_xml, flags=re.S)


UNUSED_PANDOC_STYLES = {
    "FirstParagraph", "BodyText",
    "CoverText", "CoverSmall", "CoverBold", "CoverName", "CoverNim",
    "Subtitle", "SubtitleChar", "Date", "AbstractTitle", "Abstract", "Bibliography",
    "Heading5", "Heading6", "Heading7", "Heading8", "Heading9",
    "Heading5Char", "Heading6Char", "Heading7Char", "Heading8Char", "Heading9Char",
    "BlockText", "DefinitionTerm", "Definition", "ImageCaption", "Figure",
    "CaptionedFigure", "SectionNumber", "TOCHeading", "TitleChar", "BodyTextChar",
    "FootnoteBlockText",
}


def cleanup_styles(styles_xml: str, doc_xml: str) -> str:
    seen: dict[str, str] = {}
    order: list[str] = []

    def collect(m):
        block = m.group(0)
        sid_m = re.search(r'w:styleId="([^"]+)"', block)
        if not sid_m:
            return block
        sid = sid_m.group(1)
        if sid not in seen:
            order.append(sid)
        seen[sid] = block
        return ""

    stripped = re.sub(r"<w:style\b.*?</w:style>", collect, styles_xml, flags=re.S)
    kept = []
    for sid in order:
        if sid in UNUSED_PANDOC_STYLES and f'w:val="{sid}"' not in doc_xml:
            continue
        kept.append(seen[sid])
    return stripped.replace("</w:styles>", "".join(kept) + "</w:styles>")


def main() -> None:
    path = sys.argv[1]
    tmp = path + ".tmp"

    with zipfile.ZipFile(path) as zin:
        rels_xml = zin.read("word/_rels/document.xml.rels").decode("utf8")
        footer_rid = next_rid(rels_xml)
        footer_rel = (
            '<Relationship '
            'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer" '
            f'Id="{footer_rid}" Target="footer1.xml"/>'
        )
        if 'Target="footer1.xml"' not in rels_xml:
            rels_xml = rels_xml.replace("</Relationships>", footer_rel + "</Relationships>")
        else:
            m = re.search(r'Id="([^"]+)"[^>]*Target="footer1\.xml"', rels_xml)
            if m:
                footer_rid = m.group(1)

        doc_xml_raw = zin.read("word/document.xml").decode("utf8")
        doc_xml_patched = patch_table_cantsplit(patch_document_sections(doc_xml_raw, footer_rid))
        doc_xml_patched = patch_math_fonts(doc_xml_patched)
        doc_xml_patched = re.sub(
            r'<w:pStyle w:val="(?:FirstParagraph|BodyText)"\s*/>',
            '<w:pStyle w:val="Normal"/>',
            doc_xml_patched,
        )

        with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
            wrote_footer = False
            for item in zin.infolist():
                data = zin.read(item.filename)
                if item.filename == "word/numbering.xml":
                    xml = data.decode("utf8")
                    xml = re.sub(
                        r'<w:abstractNum [^>]*w:abstractNumId="(\d+)".*?</w:abstractNum>',
                        fix_abstract,
                        xml,
                        flags=re.S,
                    )
                    data = xml.encode("utf8")
                elif item.filename == "word/settings.xml":
                    xml = data.decode("utf8")
                    if "<w:updateFields" not in xml:
                        xml = xml.replace("</w:settings>", '<w:updateFields w:val="true"/></w:settings>')
                    data = xml.encode("utf8")
                elif item.filename == "word/styles.xml":
                    data = cleanup_styles(data.decode("utf8"), doc_xml_patched).encode("utf8")
                elif item.filename == "[Content_Types].xml":
                    xml = data.decode("utf8")
                    if "/word/footer1.xml" not in xml:
                        xml = xml.replace("</Types>", FOOTER_CT + "</Types>")
                    data = xml.encode("utf8")
                elif item.filename == "word/_rels/document.xml.rels":
                    data = rels_xml.encode("utf8")
                elif item.filename == "word/document.xml":
                    data = doc_xml_patched.encode("utf8")
                elif item.filename == "word/footer1.xml":
                    data = FOOTER_XML.encode("utf8")
                    wrote_footer = True
                zout.writestr(item, data)
            if not wrote_footer:
                zout.writestr("word/footer1.xml", FOOTER_XML.encode("utf8"))

    shutil.move(tmp, path)
    print("lists fixed in", path)


if __name__ == "__main__":
    main()
