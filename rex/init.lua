rex.bind("`>`", "pane.send_key", { key = "`" })
rex.bind("`>r", "client.config.reload")
rex.bind("`>shift+\\", "pane.split", { direction = "right" })
rex.bind("`>-", "pane.split", { direction = "down" })
rex.bind("`>v", "pane.split", { direction = "right" })
rex.bind("alt+h", "pane.focus", { direction = "left" })
rex.bind("alt+l", "pane.focus", { direction = "right" })
rex.bind("alt+k", "pane.focus", { direction = "up" })
rex.bind("alt+j", "pane.focus", { direction = "down" })

rex.mode("repeat", { exclusive = true })
rex.bind("`>ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("`>alt+h", "pane.resize", { amount = 10, direction = "left" })
rex.bind("repeat/alt+h", "pane.resize", { amount = 10, direction = "left" })
rex.bind("`>alt+l", "pane.resize", { amount = 10, direction = "right" })
rex.bind("repeat/alt+l", "pane.resize", { amount = 10, direction = "right" })
rex.bind("`>alt+k", "pane.resize", { amount = 10, direction = "up" })
rex.bind("repeat/alt+k", "pane.resize", { amount = 10, direction = "up" })
rex.bind("`>alt+j", "pane.resize", { amount = 10, direction = "down" })
rex.bind("repeat/alt+j", "pane.resize", { amount = 10, direction = "down" })
rex.bind("`>t", "client.tab.new")
rex.bind("`>tab", "client.tab.next")
rex.bind("repeat/tab", "client.tab.next")
rex.bind("`>shift+x", "client.tab.close")
rex.bind("repeat/shift+x", "client.tab.close")
rex.bind("`>x", "pane.close")

rex.action{
  name = "restore_agent_sessions",
  title = "Restore Agent Sessions",
  run = function()
    local home = os.getenv("HOME")
    if not home then return end
    local file = io.open(home .. "/.local/state/rex/agent-sessions/sessions.json", "r")
    if not file then return end
    local entries = rex.json.decode(file:read("*a"))
    file:close()
    if type(entries) ~= "table" then return end

    local listing = rex.call("session.list", {})
    if not listing or not listing.sessions then return end
    local requested = 0
    for _, session in ipairs(listing.sessions) do
      local view = rex.call("session.view", { session_id = session.session_id })
      if view then
        for _, window in ipairs(view.windows or {}) do
          for _, layer in ipairs(window.layers or {}) do
            for _, block in ipairs(layer.blocks or {}) do
              local pane = block.block_id
              if entries[pane] and block.flavor == "com.superlogical.terminal.shell" then
                local process = rex.call("com.superlogical.terminal.process", {
                  session_id = session.session_id, block_id = pane, args = {},
                })
                local foreground = process and process.foreground
                if foreground and foreground.name == "zsh" and not process.last_exit then
                  local ready = io.open(
                    home .. "/.local/state/rex/agent-sessions/ready/" .. foreground.pid, "r"
                  )
                  if ready then
                    local ready_pane = ready:read("*l")
                    ready:close()
                    if ready_pane == pane then
                      local result = rex.call("com.superlogical.terminal.write", {
                        session_id = session.session_id, block_id = pane,
                        args = { data = "\27[24;8~" },
                      })
                      if result then requested = requested + 1 end
                    end
                  end
                end
              end
            end
          end
        end
      end
    end
    return { requested = requested }
  end,
}
