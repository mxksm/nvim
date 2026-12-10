-- Keep ordinary label edits and their references together. VimTeX supplies the
-- project files; edits stay in buffers and are saved with :wall.
local M = {}
local api = vim.api
local ns = api.nvim_create_namespace "latex_label_anchors"
local states, pending, busy = {}, {}, false
local refs = {}
local reference_names = "ref autoref pageref eqref nameref cref Cref vref Vref vpageref "
  .. "Vpageref cpageref Cpageref labelcref labelcpageref namecref nameCref lcnamecref"
for name in reference_names:gmatch("%S+") do
  refs[name] = 1
end
for _, name in ipairs { "crefrange", "Crefrange", "cpagerefrange", "Cpagerefrange", "vrefrange" } do
  refs[name] = 2
end
local verbatim = { verbatim = true, ["verbatim*"] = true, Verbatim = true,
  lstlisting = true, minted = true, comment = true }

-- Byte offsets are kept intact so Unicode before a command is harmless.
local function scan(buf)
  local text = table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
  local result, i = {}, 1
  while i <= #text do
    local char = text:sub(i, i)
    if char == "%" then
      i = text:find("\n", i, true) or (#text + 1)
    elseif char ~= "\\" then
      i = i + 1
    else
      local _, _, command = text:find("^([%a@]+)", i + 1)
      if not command then
        i = i + 2 -- Escaped percent, backslash, or brace.
      else
        local start = i
        i = i + #command + 1
        if text:sub(i, i) == "*" then i = i + 1 end
        if command == "verb" or command == "lstinline" then
          local delimiter = text:sub(i, i)
          i = (delimiter ~= "" and text:find(delimiter, i + 1, true) or nil) or #text
          i = i + 1
        elseif command == "begin" then
          local _, last, env = text:find("^%s*{([^{}]+)}", i)
          if env and verbatim[env] then
            local _, finish = text:find("\\end{" .. env .. "}", last + 1, true)
            i = finish and finish + 1 or #text + 1
          end
        elseif command == "label" or refs[command] or command == "hyperref" then
          local count = refs[command] or 1
          local opening, closing = "{", "}"
          if command == "hyperref" then opening, closing = "[", "]" end
          i = text:find("%S", i) or #text + 1
          -- Optional arguments, e.g. \label[theorem]{thm:one}.
          if command ~= "hyperref" and text:sub(i, i) == "[" then
            i = (text:find("]", i + 1, true) or #text) + 1
          end
          for _ = 1, count do
            i = text:find("%S", i) or #text + 1
            if text:sub(i, i) ~= opening then break end
            local finish = text:find(closing, i + 1, true)
            if not finish then break end
            local value = text:sub(i + 1, finish - 1)
            -- Leave macro-generated keys and commented/malformed arguments alone.
            if not value:find("[{}\\%%]") then
              for offset, key in value:gmatch("()([^,%s]+)") do
                result[#result + 1] = {
                  name = key, definition = command == "label", anchor = start,
                  prefix_end = i + 1, first = i + offset, last = i + offset + #key,
                }
              end
              if command == "label" and value:match("^%s*$") then
                result[#result + 1] = { name = "", definition = true, anchor = start,
                  prefix_end = i + 1, first = i + 1, last = finish }
              end
            end
            i = finish + 1
          end
        end
      end
    end
  end
  local function position(offset)
    local before = text:sub(1, offset - 1)
    local _, row = before:gsub("\n", "")
    return row, #(before:match("[^\n]*$") or "")
  end
  return result, position
end

local function snapshot(buf)
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local items, pos = scan(buf)
  local state = {}
  for _, item in ipairs(items) do
    if item.definition then
      local row, col = pos(item.anchor)
      local end_row, end_col = pos(item.prefix_end)
      state[#state + 1] = { name = item.name, id = api.nvim_buf_set_extmark(buf, ns, row, col, {
        end_row = end_row, end_col = end_col, right_gravity = false,
        end_right_gravity = false, invalidate = true,
      }) }
    end
  end
  states[buf] = state
end

local function project_buffers(buf)
  local files = api.nvim_buf_call(buf, function()
    if vim.fn.exists("b:vimtex") == 0 then return {} end
    return vim.fn.eval("map(b:vimtex.get_sources({'refresh': v:true}), 'b:vimtex.root . \"/\" . v:val')")
  end)
  local buffers, seen = { buf }, { [buf] = true }
  for _, file in ipairs(files) do
    if file:match("%.tex$") then
      local other = vim.fn.bufadd(vim.fn.fnamemodify(file, ":p"))
      if not seen[other] then
        vim.fn.bufload(other)
        assert(api.nvim_buf_is_loaded(other), "Cannot load " .. file)
        -- bufload() can leave unopened includes without a filetype. Give these
        -- known LaTeX sources the same tracking and VimTeX setup as :edit.
        if vim.bo[other].filetype == "" then vim.bo[other].filetype = "tex" end
        seen[other] = true
        buffers[#buffers + 1] = other
      end
    end
  end
  return buffers
end

local function sync(buf)
  local items, pos = scan(buf)
  local definitions = {}
  for _, item in ipairs(items) do
    if item.definition then
      local row, col = pos(item.anchor)
      definitions[row .. ":" .. col] = item
    end
  end
  local changes = {}
  for _, old in ipairs(states[buf]) do
    local mark = api.nvim_buf_get_extmark_by_id(buf, ns, old.id, { details = true })
    local current = #mark > 0 and not mark[3].invalid and definitions[mark[1] .. ":" .. mark[2]]
    if current and old.name ~= "" and old.name ~= current.name then
      if current.name == "" then return end -- Preserve the old key while ci{ is unfinished.
      changes[#changes + 1] = { old = old.name, new = current.name }
    end
  end
  if #changes == 0 then snapshot(buf); return end
  assert(#changes == 1, "Edit one label at a time; references were left unchanged")
  local change = changes[1]
  local buffers = project_buffers(buf)
  local edits, count = {}, 0
  for _, other in ipairs(buffers) do
    local records, coordinates = scan(other)
    for _, record in ipairs(records) do
      if record.definition then
        assert(record.name ~= change.old, "Duplicate old label: " .. change.old)
        if record.name == change.new then count = count + 1 end
      elseif record.name == change.old then
        local row, col = coordinates(record.first)
        local end_row, end_col = coordinates(record.last)
        edits[other] = edits[other] or {}
        table.insert(edits[other], { row, col, end_row, end_col })
      end
    end
  end
  assert(count == 1, "Label already exists: " .. change.new)
  -- Validate every destination before changing any references.
  for other in pairs(edits) do
    assert(vim.bo[other].modifiable and not vim.bo[other].readonly,
      "Reference buffer is read-only: " .. api.nvim_buf_get_name(other))
  end
  local total = 0
  for other, ranges in pairs(edits) do
    api.nvim_buf_call(other, function()
      for index = #ranges, 1, -1 do
        if other == buf or index < #ranges then pcall(vim.cmd, "undojoin") end
        local r = ranges[index]
        api.nvim_buf_set_text(other, r[1], r[2], r[3], r[4], { change.new })
        total = total + 1
      end
    end)
  end
  -- Rebuild only this buffer's anchors: another file may have a pending label edit.
  snapshot(buf)
  if total > 0 then
    local message = string.format("Updated %d label reference%s", total, total == 1 and "" or "s")
    -- Keep the confirmation within one command line, even in a narrow split terminal.
    api.nvim_echo({ { message:sub(1, vim.v.echospace) } }, true, {})
  end
end

function M.sync(buf)
  buf = buf or api.nvim_get_current_buf()
  if busy or not states[buf] or not api.nvim_buf_is_valid(buf) then return end
  busy = true
  local ok, err = pcall(sync, buf)
  busy = false
  if not ok then vim.notify("Label rename: " .. tostring(err), vim.log.levels.WARN) end
end

local function changed_label(buf)
  local start = api.nvim_buf_get_mark(buf, "[")
  local finish = api.nvim_buf_get_mark(buf, "]")
  if start[1] == 0 or finish[1] == 0 then return false end
  if start[1] > finish[1] or (start[1] == finish[1] and start[2] > finish[2]) then
    start, finish = finish, start
  end

  -- Inspect only the lines touched by the edit. A change triggers project-wide
  -- work only when its changed range overlaps a label's contents.
  for row = start[1], finish[1] do
    local line = api.nvim_buf_get_lines(buf, row - 1, row, false)[1] or ""
    local comment = line:find("%%")
    while comment and comment > 1 and line:sub(comment - 1, comment - 1) == "\\" do
      comment = line:find("%%", comment + 1)
    end
    if comment then line = line:sub(1, comment - 1) end

    local search = 1
    while true do
      local first, last = line:find("\\label%s*%b{}", search)
      if not first then break end
      local opening = line:find("{", first, true)
      local content_start, content_end = opening, last - 1
      local range_start = row == start[1] and start[2] or 0
      local range_end = row == finish[1] and finish[2] or #line
      if range_start <= content_end and range_end >= content_start then return true end
      search = last + 1
    end
  end
  return false
end

function M.setup()
  local group = api.nvim_create_augroup("LatexLabelReferences", { clear = true })
  api.nvim_create_autocmd("FileType", {
    group = group, pattern = "tex",
    callback = function(args) if not states[args.buf] then snapshot(args.buf) end end,
  })
  api.nvim_create_autocmd("TextChangedI", {
    group = group, callback = function(args)
      if changed_label(args.buf) then pending[args.buf] = true end
    end,
  })
  api.nvim_create_autocmd({ "InsertLeave", "BufWritePre" }, {
    group = group, callback = function(args)
      if pending[args.buf] then
        pending[args.buf] = nil
        M.sync(args.buf)
      end
    end,
  })
  api.nvim_create_autocmd("TextChanged", {
    group = group, callback = function(args)
      if vim.fn.mode():sub(1, 1) == "n" and changed_label(args.buf) then M.sync(args.buf) end
    end,
  })
  api.nvim_create_autocmd("BufWipeout", {
    group = group, callback = function(args)
      states[args.buf], pending[args.buf] = nil, nil
    end,
  })
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "tex" and not states[buf] then snapshot(buf) end
  end
end

return M
