-- filter.lua : captions with Word fields (STYLEREF + SEQ), 1x1 tables for
-- code/images, full-width tables. Works on pandoc >= 3.0

local IMAGE_WIDTH_CM      = 13.5  -- text width 14cm (A4 21cm - 4cm left - 3cm right) minus cell padding
local IMAGE_MAX_HEIGHT_CM = 17.0  -- cap portrait/tall images so image + caption fit on one page
local IMAGE_WIDTH         = IMAGE_WIDTH_CM .. "cm"
local IMAGE_MAX_HEIGHT    = IMAGE_MAX_HEIGHT_CM .. "cm"

-- label shown in the caption, and the SEQ identifier (no spaces allowed)
local LABEL = {
  image = { text = "Gambar",       seq = "Gambar"       },
  code  = { text = "Kode Program", seq = "Kode_Program" },
  table = { text = "Tabel",        seq = "Tabel"        },
}

----------------------------------------------------------------- helpers
local function empty_caption()
  if pandoc.Caption then return pandoc.Caption() end
  return { long = {} }
end

local function make_cell(blocks)
  if pandoc.Cell then return pandoc.Cell(blocks) end
  return pandoc.TableCell(blocks)
end

local function make_1x1_table(cell_blocks, align)
  local row = pandoc.Row({ make_cell(cell_blocks) })
  local body
  if pandoc.TableBody then
    body = pandoc.TableBody({ row })
  else
    body = { attr = pandoc.Attr(), body = { row }, head = {}, row_head_columns = 0 }
  end
  local head = pandoc.TableHead and pandoc.TableHead({}) or { pandoc.Attr(), {} }
  local foot = pandoc.TableFoot and pandoc.TableFoot({}) or { pandoc.Attr(), {} }
  return pandoc.Table(empty_caption(), { { align or pandoc.AlignLeft, 1 } }, head, { body }, foot)
end

local function extract_single_image(inlines)
  local img = nil
  for _, item in ipairs(inlines) do
    if item.t == "Image" then
      if img ~= nil then return nil end
      img = item
    elseif item.t ~= "Space" and item.t ~= "SoftBreak" and item.t ~= "LineBreak" then
      return nil
    end
  end
  return img
end

local function u16be(s, i) return s:byte(i) * 256 + s:byte(i + 1) end
local function u16le(s, i) return s:byte(i) + s:byte(i + 1) * 256 end
local function u32be(s, i)
  return ((s:byte(i) * 256 + s:byte(i + 1)) * 256 + s:byte(i + 2)) * 256 + s:byte(i + 3)
end

local function read_image_bytes(src)
  local sep = package.config:sub(1, 1)
  local candidates = { src }
  if PANDOC_STATE and PANDOC_STATE.resource_path then
    for _, dir in ipairs(PANDOC_STATE.resource_path) do
      table.insert(candidates, dir .. sep .. src)
    end
  end
  for _, path in ipairs(candidates) do
    local f = io.open(path, "rb")
    if f then
      local data = f:read(65536)
      f:close()
      return data
    end
  end
  if pandoc.mediabag then
    local ok, _, data = pcall(pandoc.mediabag.fetch, src)
    if ok and data then return data end
  end
  return nil
end

local function image_dimensions(src)
  local data = read_image_bytes(src)
  if not data or #data < 24 then return nil end
  -- PNG
  if data:sub(1, 8) == "\137PNG\r\n\26\n" then
    return u32be(data, 17), u32be(data, 21)
  end
  -- GIF
  if data:sub(1, 6) == "GIF87a" or data:sub(1, 6) == "GIF89a" then
    return u16le(data, 7), u16le(data, 9)
  end
  -- WebP (VP8X / VP8L / VP8 )
  if data:sub(1, 4) == "RIFF" and data:sub(9, 12) == "WEBP" and #data >= 30 then
    local chunk = data:sub(13, 16)
    if chunk == "VP8X" then
      local w = 1 + data:byte(25) + data:byte(26) * 256 + data:byte(27) * 65536
      local h = 1 + data:byte(28) + data:byte(29) * 256 + data:byte(30) * 65536
      return w, h
    elseif chunk == "VP8 " and data:sub(24, 26) == "\157\1\42" then
      return u16le(data, 27) % 16384, u16le(data, 29) % 16384
    end
  end
  -- JPEG
  if data:byte(1) == 0xFF and data:byte(2) == 0xD8 then
    local i = 3
    while i + 8 <= #data do
      if data:byte(i) ~= 0xFF then break end
      while i <= #data and data:byte(i) == 0xFF do i = i + 1 end
      if i > #data then break end
      local marker = data:byte(i)
      i = i + 1
      if marker == 0xD9 or marker == 0xDA then break end
      if marker >= 0xC0 and marker <= 0xCF and marker ~= 0xC4 and marker ~= 0xC8 and marker ~= 0xCC then
        return u16be(data, i + 5), u16be(data, i + 3)
      end
      if i + 1 > #data then break end
      local len = u16be(data, i)
      if len < 2 then break end
      i = i + len
    end
  end
  return nil
end

local function image_table(img)
  local attr = img.attr
  if not attr.attributes["width"] and not attr.attributes["height"] then
    local w, h = image_dimensions(img.src)
    if w and h and w > 0 and (IMAGE_WIDTH_CM * h / w) > IMAGE_MAX_HEIGHT_CM then
      attr.attributes["height"] = IMAGE_MAX_HEIGHT
    else
      attr.attributes["width"] = IMAGE_WIDTH
    end
  elseif attr.attributes["width"] and not attr.attributes["height"] then
    attr.attributes["height"] = nil
  end
  local clean = pandoc.Image({}, img.src, img.title, attr)
  return make_1x1_table({ pandoc.Plain({ clean }) }, pandoc.AlignCenter)
end

-- drop a hand-typed "Gambar 1." / "Tabel 2.1" prefix, the filter numbers captions itself
local function strip_prefix(inlines, label)
  local s = pandoc.utils.stringify(inlines)
  local prefix = s:match("^" .. label .. "%s+[%d%.]+%s*")
  if not prefix then return inlines end
  local out, removed = {}, 0
  for _, il in ipairs(inlines) do
    if removed < #prefix then
      removed = removed + #pandoc.utils.stringify(il)
    else
      table.insert(out, il)
    end
  end
  return out
end

------------------------------------------------- Word caption with fields
local BOLD = "<w:rPr><w:b/><w:bCs/></w:rPr>"

local function bold_text(t)
  return ('<w:r>%s<w:t xml:space="preserve">%s</w:t></w:r>'):format(BOLD, t)
end

local function field(instr, cached)
  return ('<w:r>%s<w:fldChar w:fldCharType="begin"/></w:r>'
    .. '<w:r>%s<w:instrText xml:space="preserve"> %s </w:instrText></w:r>'
    .. '<w:r>%s<w:fldChar w:fldCharType="separate"/></w:r>'
    .. '<w:r>%s<w:t>%s</w:t></w:r>'
    .. '<w:r>%s<w:fldChar w:fldCharType="end"/></w:r>'):format(BOLD, BOLD, instr, BOLD, BOLD, cached, BOLD)
end

local function ref_field(bm, cached)
  return ('<w:r><w:fldChar w:fldCharType="begin"/></w:r>'
    .. '<w:r><w:instrText xml:space="preserve"> REF %s \\h </w:instrText></w:r>'
    .. '<w:r><w:fldChar w:fldCharType="separate"/></w:r>'
    .. '<w:r><w:t>%s</w:t></w:r>'
    .. '<w:r><w:fldChar w:fldCharType="end"/></w:r>'):format(bm, cached)
end

local function make_bm_name(id)
  return ("_Ref_" .. id:gsub("[^%w_]", "_")):sub(1, 40)
end

local function normal_text(t)
  return ('<w:r><w:t xml:space="preserve">%s</w:t></w:r>'):format(t)
end

local function normal_field(instr, cached)
  return ('<w:r><w:fldChar w:fldCharType="begin"/></w:r>'
    .. '<w:r><w:instrText xml:space="preserve"> %s </w:instrText></w:r>'
    .. '<w:r><w:fldChar w:fldCharType="separate"/></w:r>'
    .. '<w:r><w:t>%s</w:t></w:r>'
    .. '<w:r><w:fldChar w:fldCharType="end"/></w:r>'):format(instr, cached)
end

local function equation_block(math_text, chapter, n, bm_id, bm_name)
  if not n then
    return pandoc.Div({ pandoc.Para({ pandoc.Math(pandoc.DisplayMath, math_text) }) },
                      pandoc.Attr("", {}, { ["custom-style"] = "Equation" }))
  end
  local num = normal_text("(")
    .. normal_field([[STYLEREF 1 \s]], tostring(chapter))
    .. normal_text(".")
    .. normal_field([[SEQ Persamaan \* ARABIC \s 1]], tostring(n))
    .. normal_text(")")
  if bm_id and bm_name then
    num = ('<w:bookmarkStart w:id="%d" w:name="%s"/>'):format(bm_id, bm_name)
      .. num
      .. ('<w:bookmarkEnd w:id="%d"/>'):format(bm_id)
  end
  local content = {
    pandoc.RawInline("openxml", "<w:r><w:tab/></w:r>"),
    pandoc.Math(pandoc.InlineMath, math_text),
    pandoc.RawInline("openxml", "<w:r><w:tab/></w:r>" .. num),
  }
  return pandoc.Div({ pandoc.Para(content) }, pandoc.Attr("", {}, { ["custom-style"] = "Equation Numbered" }))
end

local function extract_display_math_list(inlines)
  local list, cur = {}, nil
  for _, item in ipairs(inlines) do
    if item.t == "Math" and item.mathtype == "DisplayMath" then
      cur = { text = item.text, ref_id = nil }
      table.insert(list, cur)
    elseif item.t == "Str" and cur ~= nil and not cur.ref_id and item.text:match("^%{#[^%s}]+%}$") then
      cur.ref_id = item.text:match("^%{#([^%s}]+)%}$")
    elseif item.t ~= "Space" and item.t ~= "SoftBreak" and item.t ~= "LineBreak" then
      return nil
    end
  end
  if #list == 0 then return nil end
  for _, eq in ipairs(list) do
    if not eq.ref_id then
      local lbl = eq.text:match("\\label%{([^%s}]+)%}")
      if lbl then
        eq.ref_id = lbl
        eq.text = eq.text:gsub("%s*\\label%{[^%s}]+%}%s*", " "):gsub("^%s+", ""):gsub("%s+$", "")
      end
    end
  end
  return list
end

-- "Gambar {STYLEREF 1 \s}.{SEQ Gambar \* ARABIC \s 1} Title"
local function caption_block(kind, inlines, chapter, n, style, bm_id, bm_name)
  local lab = LABEL[kind]
  local numbering = bold_text(lab.text .. " ")
    .. field([[STYLEREF 1 \s]], tostring(chapter))
    .. bold_text(".")
    .. field("SEQ " .. lab.seq .. [[ \* ARABIC \s 1]], tostring(n))
  if bm_id and bm_name then
    numbering = ('<w:bookmarkStart w:id="%d" w:name="%s"/>'):format(bm_id, bm_name)
      .. numbering
      .. ('<w:bookmarkEnd w:id="%d"/>'):format(bm_id)
  end
  local content = { pandoc.RawInline("openxml", numbering), pandoc.Space() }
  for _, il in ipairs(strip_prefix(inlines, lab.text)) do table.insert(content, il) end
  return pandoc.Div({ pandoc.Para(content) }, pandoc.Attr("", {}, { ["custom-style"] = style }))
end

------------------------------------------------------------ cover + TOC
local function raw(xml) return pandoc.RawBlock("openxml", xml) end
local function esc(t)
  return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end
local function mstr(v) if v == nil then return nil end return pandoc.utils.stringify(v) end

local PAGE_BREAK       = [[<w:p><w:r><w:br w:type="page"/></w:r></w:p>]]
local COVER_SECT_BREAK = [[<w:p><w:pPr><w:sectPr><w:type w:val="nextPage"/></w:sectPr></w:pPr></w:p>]]
local FRONT_SECT_BREAK = [[<w:p><w:pPr><w:sectPr><w:type w:val="nextPage"/><w:pgNumType w:fmt="lowerRoman" w:start="1"/></w:sectPr></w:pPr></w:p>]]
local EMPTY            = [[<w:p><w:pPr><w:pStyle w:val="CoverText"/></w:pPr></w:p>]]

local function styled(text, style)
  return pandoc.Div({ pandoc.Para({ pandoc.Str(text) }) },
                    pandoc.Attr("", {}, { ["custom-style"] = style }))
end

local function students_table(list)
  local none = "<w:%s w:val=\"none\" w:sz=\"0\" w:space=\"0\" w:color=\"auto\"/>"
  local borders = ""
  for _, side in ipairs({ "top", "left", "bottom", "right", "insideH", "insideV" }) do
    borders = borders .. none:format(side)
  end
  local rows = {}
  for _, st in ipairs(list) do
    local name = esc(mstr(st.name) or "")
    local nim  = esc(mstr(st.nim) or "")
    rows[#rows + 1] =
      '<w:tr><w:trPr><w:jc w:val="center"/></w:trPr>'
      .. '<w:tc><w:tcPr><w:tcW w:w="3823" w:type="dxa"/></w:tcPr><w:p><w:pPr><w:pStyle w:val="CoverName"/></w:pPr>'
      .. '<w:r><w:t xml:space="preserve">' .. name .. '</w:t></w:r></w:p></w:tc>'
      .. '<w:tc><w:tcPr><w:tcW w:w="1417" w:type="dxa"/></w:tcPr><w:p><w:pPr><w:pStyle w:val="CoverNim"/></w:pPr>'
      .. '<w:r><w:t xml:space="preserve">' .. nim .. '</w:t></w:r></w:p></w:tc></w:tr>'
  end
  return raw('<w:tbl><w:tblPr><w:tblW w:w="5240" w:type="dxa"/><w:jc w:val="center"/>'
    .. '<w:tblBorders>' .. borders .. '</w:tblBorders><w:tblLayout w:type="fixed"/></w:tblPr>'
    .. '<w:tblGrid><w:gridCol w:w="3823"/><w:gridCol w:w="1417"/></w:tblGrid>'
    .. table.concat(rows) .. '</w:tbl>')
end

-- The title paragraph itself is written by pandoc (style "Title") from `title:`.
local function cover_blocks(meta)
  local b = {}
  local function add(x) table.insert(b, x) end
  local function empty(n) for _ = 1, n do add(raw(EMPTY)) end end

  empty(2)
  local logo = mstr(meta.logo) or "assets/logo.png"
  local img = pandoc.Image({}, logo, "", pandoc.Attr("", {}, { width = "6cm" }))
  add(pandoc.Div({ pandoc.Plain({ img }) }, pandoc.Attr("", {}, { ["custom-style"] = "Cover Text" })))
  empty(2)

  local sup = mstr(meta.supervisor)
  if sup then
    add(styled("Dosen pembimbing:", "Cover Text"))
    add(styled(sup, "Cover Small"))
    empty(2)
  end

  local list = meta.students
  if list then
    if list.name then list = { list } end        -- a single map instead of a list
    add(styled("Oleh:", "Cover Text"))
    add(students_table(list))
    empty(6)
  end

  -- footer: `cover_footer:` list, up to 4 lines. Without it, the classic four lines.
  local footer = {}
  if meta.cover_footer then
    local cf = meta.cover_footer
    if cf.t == "MetaInlines" or cf.t == "MetaString" then cf = { cf } end
    for _, item in ipairs(cf) do
      if #footer < 4 then table.insert(footer, mstr(item)) end
    end
  else
    footer = {
      mstr(meta.program)    or "PROGRAM STUDI",
      mstr(meta.faculty)    or "FAKULTAS",
      mstr(meta.university) or "UNIVERSITAS",
    }
    local year = mstr(meta.year)
    if year then table.insert(footer, year) end
  end
  for _, line in ipairs(footer) do add(styled(line, "Cover Bold")) end
  add(raw(COVER_SECT_BREAK))
  return b
end

local function front_list_block(title, instr)
  return raw('<w:p><w:pPr><w:pStyle w:val="Heading1UnnumberedCenter"/></w:pPr><w:r><w:t>' .. esc(title) .. '</w:t></w:r></w:p>'
    .. '<w:p><w:r><w:fldChar w:fldCharType="begin" w:dirty="true"/></w:r>'
    .. '<w:r><w:instrText xml:space="preserve"> ' .. instr .. ' </w:instrText></w:r>'
    .. '<w:r><w:fldChar w:fldCharType="separate"/></w:r>'
    .. '<w:r><w:t>Klik kanan di sini, lalu pilih Update Field.</w:t></w:r>'
    .. '<w:r><w:fldChar w:fldCharType="end"/></w:r></w:p>')
end

local function front_matter_blocks(meta)
  local items = {}
  if meta.daftar_isi and meta.daftar_isi ~= false then
    table.insert(items, front_list_block(mstr(meta.daftar_isi_title) or "DAFTAR ISI", [[TOC \o "1-3" \h \z \u]]))
  end
  if meta.daftar_gambar and meta.daftar_gambar ~= false then
    table.insert(items, front_list_block(mstr(meta.daftar_gambar_title) or "DAFTAR GAMBAR", [[TOC \h \z \c "Gambar"]]))
  end
  if meta.daftar_tabel and meta.daftar_tabel ~= false then
    table.insert(items, front_list_block(mstr(meta.daftar_tabel_title) or "DAFTAR TABEL", [[TOC \h \z \c "Tabel"]]))
  end
  if meta.daftar_kode and meta.daftar_kode ~= false then
    table.insert(items, front_list_block(mstr(meta.daftar_kode_title) or "DAFTAR KODE PROGRAM", [[TOC \h \z \c "Kode_Program"]]))
  end
  local b = {}
  for idx, blk in ipairs(items) do
    table.insert(b, blk)
    table.insert(b, raw(idx < #items and PAGE_BREAK or FRONT_SECT_BREAK))
  end
  return b
end

local function page_break()
  return raw(PAGE_BREAK)
end

local function is_tex_newpage(format, text)
  return (format == "tex" or format == "latex")
    and (text:match("^%s*\\newpage%s*$") or text:match("^%s*\\pagebreak%s*$")) ~= nil
end

local function extract_single_newpage(inlines)
  local found = false
  for _, item in ipairs(inlines) do
    if item.t == "RawInline" and is_tex_newpage(item.format, item.text) then
      if found then return false end
      found = true
    elseif item.t ~= "Space" and item.t ~= "SoftBreak" and item.t ~= "LineBreak" then
      return false
    end
  end
  return found
end

local function replace_inline_newpage(blk)
  return blk:walk({
    RawInline = function(el)
      if is_tex_newpage(el.format, el.text) then
        return pandoc.RawInline("openxml", '<w:r><w:br w:type="page"/></w:r>')
      end
    end
  })
end

local function to_roman(n)
  local numerals = {
    { 1000, "M" }, { 900, "CM" }, { 500, "D" }, { 400, "CD" },
    { 100, "C" },  { 90, "XC" },  { 50, "L" },  { 40, "XL" },
    { 10, "X" },   { 9, "IX" },   { 5, "V" },   { 4, "IV" },
    { 1, "I" },
  }
  local res = {}
  for _, pair in ipairs(numerals) do
    while n >= pair[1] do
      table.insert(res, pair[2])
      n = n - pair[1]
    end
  end
  return table.concat(res)
end

local CSL_MAP = {
  apa                       = "apa.csl",
  mla                       = "mla.csl",
  chicago                   = "chicago-note.csl",
  ["chicago-note"]          = "chicago-note.csl",
  ["chicago-notes-bibliography"] = "chicago-note.csl",
  ["chicago-author-date"]   = "chicago-author-date.csl",
  harvard                   = "harvard.csl",
  ieee                      = "ieee.csl",
}

local function resolve_csl(style_name)
  local key = style_name:lower():gsub("%s+", "-")
  local fname = CSL_MAP[key]
  if not fname then return style_name end
  local script_dir = (PANDOC_SCRIPT_FILE and PANDOC_SCRIPT_FILE:match("^(.*[/\\])")) or ""
  local path = script_dir .. "csl/" .. fname
  local f = io.open(path, "r")
  if f then
    f:close()
    return path
  end
  io.stderr:write("Warning: CSL file not found (" .. path .. "). Run --setup to download CSL styles; using Pandoc default.\n")
  return nil
end

------------------------------------------------------------------- main
-- one empty paragraph in Normal style
local SPACER = [[<w:p><w:pPr><w:pStyle w:val="Normal"/></w:pPr></w:p>]]

function Pandoc(doc)
  local out, chapter, counter = {}, 0, {}
  local refs, bm_counter = {}, 9000
  local last_is_spacer = false
  local last_level = nil
  local after_table = false
  local front_inserted = false
  local bab_mode = (mstr(doc.meta.format) == "bab")
  local header_file = mstr(doc.meta.header)
  if header_file and header_file ~= "" then
    local f = io.open(header_file, "r")
    if not f and PANDOC_STATE and PANDOC_STATE.input_files and PANDOC_STATE.input_files[1] then
      local dir = PANDOC_STATE.input_files[1]:match("^(.*[/\\])") or ""
      f = io.open(dir .. header_file, "r")
    end
    if f then
      local raw_yaml = f:read("*a")
      f:close()
      if not raw_yaml:match("^%s*%-%-%-") then
        raw_yaml = "---\n" .. raw_yaml .. "\n---"
      end
      local ext_meta = pandoc.read(raw_yaml, "markdown").meta
      for k, v in pairs(ext_meta) do
        if doc.meta[k] == nil then
          doc.meta[k] = v
        end
      end
      bab_mode = (mstr(doc.meta.format) == "bab")
    else
      io.stderr:write("Warning: header file not found: " .. header_file .. "\n")
    end
  end
  local cit_style = mstr(doc.meta.citation_style)
  if cit_style and cit_style ~= "" and doc.meta.csl == nil then
    local resolved = resolve_csl(cit_style)
    if resolved then
      doc.meta.csl = pandoc.MetaString(resolved)
    end
  end
  local bib_path = mstr(doc.meta.bibliography)
  if bib_path and bib_path ~= "" then
    local bf = io.open(bib_path, "r")
    if bf then
      bf:close()
    elseif PANDOC_STATE and PANDOC_STATE.input_files and PANDOC_STATE.input_files[1] then
      local dir = PANDOC_STATE.input_files[1]:match("^(.*[/\\])") or ""
      local bf2 = io.open(dir .. bib_path, "r")
      if bf2 then
        bf2:close()
        doc.meta.bibliography = pandoc.MetaString(dir .. bib_path)
      end
    end
  end
  if doc.meta.bibliography ~= nil and doc.meta["link-citations"] == nil then
    doc.meta["link-citations"] = true
  end

  local function push(b)
    table.insert(out, b)
    last_is_spacer = false
  end
  -- never stack two page breaks
  local function push_page_break()
    local prev = out[#out]
    if prev and prev.t == "RawBlock" and prev.format == "openxml"
        and (prev.text == PAGE_BREAK or prev.text == FRONT_SECT_BREAK) then
      return
    end
    push(page_break())
  end
  -- never stack two spacers
  local function spacer()
    if not last_is_spacer then
      table.insert(out, pandoc.RawBlock("openxml", SPACER))
      last_is_spacer = true
    end
  end
  local function nxt(kind)
    counter[kind] = (counter[kind] or 0) + 1
    return counter[kind]
  end
  local function add_caption(kind, inlines, style, ref_id)
    local n = nxt(kind)
    local bm_id, bm_name
    if ref_id and ref_id ~= "" then
      bm_counter = bm_counter + 1
      bm_id = bm_counter
      bm_name = make_bm_name(ref_id)
      refs[ref_id] = { bm = bm_name, label = LABEL[kind].text .. " " .. tostring(chapter) .. "." .. tostring(n) }
    end
    push(caption_block(kind, inlines, chapter, n, style, bm_id, bm_name))
  end

  for i, blk in ipairs(doc.blocks) do
    local prev_was_table = after_table
    after_table = false
    if blk.t == "Header" then
      local inserted_fm_here = false
      if blk.level == 1 and not blk.classes:includes("unnumbered") then
        chapter = chapter + 1
        counter = {}
        if not front_inserted then
          front_inserted = true
          local fm = front_matter_blocks(doc.meta)
          if #fm > 0 then
            if #out > 0 then push_page_break() end
            for _, x in ipairs(fm) do push(x) end
            last_level = nil
            inserted_fm_here = true
          end
        end
      end
      if bab_mode and blk.level == 1 and #out > 0 and not inserted_fm_here then
        push_page_break()
        last_level = nil
      end
      -- blank line BEFORE a header unless it is a child (deeper) of the previous header:
      --   # -> ## -> ###      no gap
      --   ## ... ##, ## ... #  one empty Normal line (also when paragraphs sit in between)
      if last_level and blk.level <= last_level then
        spacer()
      end
      last_level = blk.level
      if blk.level == 1 and blk.classes:includes("unnumbered") then
        -- {- .center} / {- align=center}; no option = plain "Heading 1 Unnumbered"
        local style = "Heading 1 Unnumbered"
        local align = blk.attributes["align"]
        if blk.classes:includes("center") or align == "center" then
          style = "Heading 1 Unnumbered Center"
        end
        push(pandoc.Div({ pandoc.Para(blk.content) },
                        pandoc.Attr(blk.identifier, {}, { ["custom-style"] = style })))
      elseif bab_mode and blk.level == 1 then
        local upper_content = pandoc.Para(blk.content):walk({
          Str = function(s) return pandoc.Str(pandoc.text.upper(s.text)) end
        }).content
        local content = { pandoc.Str("BAB " .. to_roman(chapter)), pandoc.LineBreak() }
        for _, il in ipairs(upper_content) do table.insert(content, il) end
        push(pandoc.Header(1, content, blk.attr))
      else
        push(blk)
      end

    elseif blk.t == "CodeBlock" then
      local cap = blk.attributes["caption"]
      local ref_id = blk.identifier
      blk.attributes["caption"] = nil
      spacer()
      push(make_1x1_table({ blk }))
      if cap and cap ~= "" then
        add_caption("code", { pandoc.Str(cap) }, "Caption", ref_id)
      end

    elseif blk.t == "Para" and extract_display_math_list(blk.content) then
      for _, eq in ipairs(extract_display_math_list(blk.content)) do
        if eq.ref_id then
          local n = nxt("equation")
          bm_counter = bm_counter + 1
          local bm_id = bm_counter
          local bm_name = make_bm_name(eq.ref_id)
          refs[eq.ref_id] = { bm = bm_name, label = "(" .. tostring(chapter) .. "." .. tostring(n) .. ")" }
          push(equation_block(eq.text, chapter, n, bm_id, bm_name))
        else
          push(equation_block(eq.text))
        end
      end

    elseif blk.t == "Para" and extract_single_image(blk.content) then
      local img = extract_single_image(blk.content)
      spacer()
      push(image_table(img))
      if #img.caption > 0 then
        add_caption("image", img.caption, "Caption", img.identifier)
      end

    elseif blk.t == "Figure" then
      local img
      for _, b in ipairs(blk.content) do
        if b.t == "Plain" or b.t == "Para" then img = img or extract_single_image(b.content) end
      end
      if img then
        local ref_id = (blk.identifier ~= "" and blk.identifier) or img.identifier
        spacer()
        push(image_table(img))
        for _, cb in ipairs(blk.caption.long) do
          if cb.t == "Plain" or cb.t == "Para" then
            add_caption("image", cb.content, "Caption", ref_id)
            break
          end
        end
      else
        push(blk)
      end

    elseif blk.t == "Table" then
      local ref_id = blk.identifier
      spacer()
      -- caption ABOVE the table, left aligned
      for _, cb in ipairs(blk.caption.long or {}) do
        if cb.t == "Plain" or cb.t == "Para" then
          add_caption("table", cb.content, "Table Caption", ref_id)
          break
        end
      end
      blk.caption = empty_caption()
      local n = #blk.colspecs
      if n > 1 then
        local specs = {}
        for j, cs in ipairs(blk.colspecs) do specs[j] = { cs[1], 1 / n } end
        blk.colspecs = specs
      end
      push(blk)
      after_table = true

    elseif blk.t == "RawBlock" and is_tex_newpage(blk.format, blk.text) then
      push_page_break()
      last_level = nil

    elseif blk.t == "Para" and extract_single_newpage(blk.content) then
      push_page_break()
      last_level = nil

    elseif blk.t == "BulletList" or blk.t == "OrderedList" then
      -- Plain items would get the table-cell style "Compact"; Para gets the normal body style
      push(blk:walk({ Plain = function(p) return pandoc.Para(p.content) end }))

    else
      blk = replace_inline_newpage(blk)
      if prev_was_table and blk.t == "Para" then
        -- first paragraph after a table: 1.5 lines space before ("After Table" style)
        push(pandoc.Div({ blk }, pandoc.Attr("", {}, { ["custom-style"] = "After Table" })))
      else
        push(blk)
      end
    end
  end
  if next(refs) ~= nil then
    local resolve_cite = {
      Cite = function(el)
        if #el.citations == 1 then
          local info = refs[el.citations[1].id]
          if info then
            return pandoc.RawInline("openxml", ref_field(info.bm, info.label))
          end
        end
      end
    }
    for idx, blk in ipairs(out) do
      out[idx] = blk:walk(resolve_cite)
    end
  end
local function normalize_title_newlines(title_meta)
  if not title_meta then return nil end
  local mtype = pandoc.utils.type(title_meta)
  local inlines = {}
  if mtype == "string" or title_meta.t == "MetaString" then
    inlines = { pandoc.Str(pandoc.utils.stringify(title_meta)) }
  elseif mtype == "Blocks" or title_meta.t == "MetaBlocks" then
    for i, blk in ipairs(title_meta) do
      if i > 1 then table.insert(inlines, pandoc.LineBreak()) end
      if blk.content then
        for _, il in ipairs(blk.content) do table.insert(inlines, il) end
      end
    end
  elseif mtype == "Inlines" or title_meta.t == "MetaInlines" then
    for _, il in ipairs(title_meta) do table.insert(inlines, il) end
  else
    return title_meta
  end

  local out = {}
  for _, il in ipairs(inlines) do
    if il.t == "SoftBreak" then
      table.insert(out, pandoc.LineBreak())
    elseif il.t == "Str" and (il.text:find("\\n", 1, true) or il.text:find("\n", 1, true)) then
      local s = il.text:gsub("\\n", "\n")
      local first = true
      for part in (s .. "\n"):gmatch("([^\n]*)\n") do
        if not first then table.insert(out, pandoc.LineBreak()) end
        first = false
        if part ~= "" then table.insert(out, pandoc.Str(part)) end
      end
    else
      table.insert(out, il)
    end
  end
  return pandoc.MetaInlines(out)
end

  local final = {}
  local meta = doc.meta
  meta.title = normalize_title_newlines(meta.title)
  local use_cover = (meta.cover ~= false)
  if use_cover and (meta.students or meta.supervisor) then
    meta.author = nil                      -- cover prints the names itself
    for _, x in ipairs(cover_blocks(meta)) do table.insert(final, x) end
  end
  if not front_inserted then
    for _, x in ipairs(front_matter_blocks(meta)) do table.insert(final, x) end
  end
  for _, x in ipairs(out) do table.insert(final, x) end
  doc.blocks = final
  doc.meta = meta
  return doc
end
