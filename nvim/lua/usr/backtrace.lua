-- Pure formatter shared by terminal Neovim and VS Code; no clipboard access.
local M = {}

function M.format(content)
  if content == "" then return nil, "Clipboard is empty!" end
  -- 1. 合并所有行，再按 #数字 重新分割，处理 gdb backtrace 的折行
  local joined = content:gsub("\n", " ")
  local frames = {}
  for frame in joined:gmatch("#%d+%s*([^#]*)") do
    -- 2. 去掉 "0xffffffff812e6b58 in " 这类地址前缀
    frame = frame:gsub("^%s*0x%x+%s*in%s*", "")
    -- 3. 去掉前导空格
    frame = frame:gsub("^%s*", "")
    -- 4. 提取函数名，遇到 ( 为止
    frame = frame:match("^[^%(]+")
    if frame then
      frame = frame:gsub("%s*$", "")
      if frame ~= "" then table.insert(frames, frame) end
    end
  end
  if #frames == 0 then return nil, "No gdb backtrace frames found in clipboard." end
  -- 5. 反转调用栈，并生成缩进列表
  local indent, result = "- ", {}
  for i = #frames, 1, -1 do
    table.insert(result, indent .. frames[i])
    indent = "  " .. indent
  end
  return table.concat(result, "\n")
end

return M
