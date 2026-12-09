-- Presentation only, used for PDF of the two integrative tutorials.
-- Preserve identifier characters; allow LaTeX to wrap long identifiers.
function Table(tbl)
  if #tbl.colspecs == 5 and #tbl.head.rows > 0 then
    local first = pandoc.utils.stringify(tbl.head.rows[1].cells[1].contents)
    if first == 'Chapter' or first == 'Capítulo' then
      local widths = {0.09, 0.23, 0.31, 0.24, 0.13}
      local specs = {}
      for i = 1,5 do specs[i] = {tbl.colspecs[i][1], widths[i]} end
      tbl.colspecs = specs
    end
  end
  return pandoc.walk_block(tbl, {Code = function(el)
    if el.text:match('^[%w_%.]+$') and el.text:match('[_%.]') then
      return pandoc.RawInline('latex', '\\nolinkurl{' .. el.text .. '}')
    end
  end})
end
