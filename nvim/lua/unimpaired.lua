-- vim-unimpaired style helpers: file navigation and encode/decode operators.
local M = {}

---------------------------------------------------------------------------
-- Encoders / decoders
---------------------------------------------------------------------------
local xml_enc = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }
local xml_dec = { amp = "&", lt = "<", gt = ">", quot = '"', apos = "'" }

M.codecs = {
  b = {
    name = "base64",
    encode = function(s) return vim.base64.encode(s) end,
    decode = function(s) return vim.base64.decode((s:gsub("%s+", ""))) end,
  },
  x = {
    name = "xml",
    encode = function(s) return (s:gsub("[&<>\"']", xml_enc)) end,
    decode = function(s)
      return (
        s:gsub("&(#?[%w]+);", function(e)
          if xml_dec[e] then return xml_dec[e] end
          local hex = e:match "^#[xX](%x+)$"
          if hex then return vim.fn.nr2char(tonumber(hex, 16)) end
          local dec = e:match "^#(%d+)$"
          if dec then return vim.fn.nr2char(tonumber(dec)) end
        end)
      )
    end,
  },
  s = {
    name = "string (JSON escape)",
    encode = function(str)
      local esc = { ["\\"] = "\\\\", ['"'] = '\\"', ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t", ["\b"] = "\\b", ["\f"] = "\\f" }
      return (str:gsub('[%c\\"]', function(c) return esc[c] or ("\\u%04x"):format(c:byte()) end))
    end,
    decode = function(str)
      local simple = { n = "\n", r = "\r", t = "\t", b = "\b", f = "\f", ['"'] = '"', ["\\"] = "\\", ["/"] = "/" }
      -- surrogate pairs first, then single \uXXXX, then simple escapes
      str = str:gsub("\\u([dD][89abAB]%x%x)\\u([dD][c-fC-F]%x%x)", function(hi, lo)
        local cp = 0x10000 + (tonumber(hi, 16) - 0xD800) * 0x400 + (tonumber(lo, 16) - 0xDC00)
        return vim.fn.nr2char(cp)
      end)
      str = str:gsub("\\u(%x%x%x%x)", function(h) return vim.fn.nr2char(tonumber(h, 16)) end)
      return (str:gsub("\\(.)", function(c) return simple[c] end))
    end,
  },
  u = {
    name = "url",
    encode = function(s) return (s:gsub("[^%w%-%._~]", function(c) return ("%%%02X"):format(c:byte()) end)) end,
    decode = function(s) return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)) end,
  },
}

---------------------------------------------------------------------------
-- Region handling
---------------------------------------------------------------------------
-- Replace the text between 0-based (row, col) start and exclusive end with fn(text).
local function replace(srow, scol, erow, ecol, fn)
  local text = table.concat(vim.api.nvim_buf_get_text(0, srow, scol, erow, ecol, {}), "\n")
  local ok, res = pcall(fn, text)
  if not ok or res == nil then
    vim.notify("Unimpaired: failed to transform text (" .. tostring(res) .. ")", vim.log.levels.WARN)
    return
  end
  vim.api.nvim_buf_set_text(0, srow, scol, erow, ecol, vim.split(res, "\n", { plain = true }))
end

-- getpos()-style positions -> 0-based exclusive-end byte range
local function char_end(lnum, col)
  local line = vim.api.nvim_buf_get_lines(0, lnum - 1, lnum, false)[1] or ""
  if line == "" or col > #line then return #line end
  return col + vim.str_utf_end(line, col) -- col is 1-based start byte of last char
end

local function transform(p1, p2, kind, fn)
  if kind == "block" then
    -- one replacement per line, bottom up so earlier columns stay valid
    local segs = vim.fn.getregionpos(p1, p2, { type = "\22" })
    for i = #segs, 1, -1 do
      local a, b = segs[i][1], segs[i][2]
      replace(a[2] - 1, a[3] - 1, b[2] - 1, char_end(b[2], b[3]), fn)
    end
  elseif kind == "line" then
    local last = vim.api.nvim_buf_get_lines(0, p2[2] - 1, p2[2], false)[1] or ""
    replace(p1[2] - 1, 0, p2[2] - 1, #last, fn)
  else
    replace(p1[2] - 1, p1[3] - 1, p2[2] - 1, char_end(p2[2], p2[3]), fn)
  end
end

---------------------------------------------------------------------------
-- Mapping builders
---------------------------------------------------------------------------
M._fn = nil

-- operatorfunc target (must be reachable via v:lua for dot-repeat)
function M.opfunc(kind)
  local k = ({ char = "char", line = "line", block = "block" })[kind]
  transform(vim.fn.getpos "'[", vim.fn.getpos "']", k, M._fn)
end

---@param fn fun(s: string): string
---@param linewise boolean
function M.operator(fn, linewise)
  return function()
    M._fn = fn
    vim.o.operatorfunc = "v:lua.require'unimpaired'.opfunc"
    return linewise and "g@_" or "g@"
  end
end

function M.visual(fn)
  return function()
    local mode = vim.fn.mode()
    vim.cmd.normal { "\27", bang = true }
    local kind = ({ v = "char", V = "line", ["\22"] = "block" })[mode] or "char"
    transform(vim.fn.getpos "'<", vim.fn.getpos "'>", kind, fn)
  end
end

---------------------------------------------------------------------------
-- File navigation: next/previous file in the current file's directory
---------------------------------------------------------------------------
function M.file(step)
  return function()
    local cur = vim.api.nvim_buf_get_name(0)
    if cur == "" then return end
    local dir, base = vim.fs.dirname(cur), vim.fs.basename(cur)
    local files = {}
    for name, t in vim.fs.dir(dir) do
      if t == "file" or t == "link" then table.insert(files, name) end
    end
    table.sort(files)
    local idx
    for i, name in ipairs(files) do
      if name == base then idx = i end
    end
    if not idx then return end
    local target = files[idx + step * vim.v.count1]
    if not target then
      vim.notify("No " .. (step > 0 and "next" or "previous") .. " file in directory", vim.log.levels.INFO)
      return
    end
    vim.cmd.edit(vim.fn.fnameescape(vim.fs.joinpath(dir, target)))
  end
end

---------------------------------------------------------------------------
-- SCM conflict markers
---------------------------------------------------------------------------
local conflict_pat = [[^\(<<<<<<<\||||||||\|=======\|>>>>>>>\)]]

function M.conflict(step)
  return function()
    vim.cmd "normal! m'"
    local flags = step > 0 and "W" or "bW"
    for _ = 1, vim.v.count1 do
      if vim.fn.search(conflict_pat, flags) == 0 then break end
    end
  end
end

return M
