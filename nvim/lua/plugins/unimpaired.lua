-- vim-unimpaired style mappings: [f ]f (files), [n ]n (conflicts), [x ]x (encode/decode), [m ]m (function, moved from [f ]f)
---@type LazySpec
return {
  "AstroNvim/astrocore",
  opts = function(_, opts)
    local u = require "unimpaired"

    -- Free up [f ]f / [F ]F: AstroNvim's function motions move to [m ]m / [M ]M
    local tsMove = opts.treesitter.textobjects.move
    local function relocate(group, from, to)
      tsMove[group][to] = tsMove[group][from]
      tsMove[group][from] = nil
    end
    relocate("goto_next_start", "]f", "]m")
    relocate("goto_next_end", "]F", "]M")
    relocate("goto_previous_start", "[f", "[m")
    relocate("goto_previous_end", "[F", "[M")

    local maps = { n = {}, x = {} }
    maps.n["]f"] = { u.file(1), desc = "Next file in directory" }
    maps.n["[f"] = { u.file(-1), desc = "Previous file in directory" }
    maps.o = {}
    for _, mode in ipairs { "n", "x", "o" } do
      maps[mode] = maps[mode] or {}
      maps[mode]["]n"] = { u.conflict(1), desc = "Next SCM conflict marker" }
      maps[mode]["[n"] = { u.conflict(-1), desc = "Previous SCM conflict marker" }
    end
    maps.n["[x"] = { desc = "Encode" }
    maps.n["]x"] = { desc = "Decode" }

    for key, codec in pairs(u.codecs) do
      for _, d in ipairs { { "[x", "encode", "Encode" }, { "]x", "decode", "Decode" } } do
        local lhs, fn, verb = d[1] .. key, codec[d[2]], d[3]
        local desc = verb .. " " .. codec.name
        maps.n[lhs] = { u.operator(fn, false), expr = true, desc = desc .. " (motion)" }
        maps.n[lhs .. key] = { u.operator(fn, true), expr = true, desc = desc .. " (line)" }
        maps.x[lhs] = { u.visual(fn), desc = desc }
      end
    end

    opts.mappings = require("astrocore").extend_tbl(opts.mappings or {}, maps)
  end,
}
