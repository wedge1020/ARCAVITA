-- The players of tools/balance.py: never part of the game, only of the copies of it that balance.py builds (which sets BOT_SITE, BOT_KIND
-- and BOT_STOP in front of this file and calls bot_loop from game_loop). bot_loop plays BOT_TICKS frames of DEFEND a frame,
-- without drawing, and writes a record a wave into a free part of the memory card.
--   BOT_KIND 0, careless: turrets, anywhere, never an upgrade
--   BOT_KIND 1, careful: guards the sides the next wave comes from, buys every kind of gun (BT_SHOP) and upgrades
BOT_TICKS = 30
BOT_EVERY = 40             -- frames between two things it does
BT_CARD = 20000            -- the first word of the records on the card
BT_END = 9999              -- starts the last record: the game was lost
BT_SHOP = { 12, 12, 15, 13, 12, 14, 12, 16, 10, 17, 15, 14 }      -- the careful one's shopping list, by tool
bt_n = 0                   -- things bought
bt_log = 0
bt_wave = 1
bt_t = 0
bt_low = DF_CORE           -- the lowest the core has been in this wave
bt_over = false
bt_show = false            -- BOT_STOP: the bot has handed over, the cartridge is an ordinary game

function bt_put(v)
    if card_ok() then memcard[BT_CARD + bt_log] = v end
    bt_log = bt_log + 1
end

-- Tool t on the free tile nearest to direction a, `inset` tiles inside the rim or farther in
function bt_place(t, a, inset)
    for r = dome_r - inset, 3, -1 do
        for s = 0, 10 do
            local b = a + (s % 2 * 2 - 1) * (s + 1) // 2 * 5
            local x = CENTER_X + cosb(b) * r // 1024
            local y = CENTER_Y + sinb(b) * r // 1024
            if inside(x, y) then
                local ty = m_type[idx(x, y)]
                if ty == T_EMPTY or ty == T_RUBBLE then
                    cur_x = x
                    cur_y = y
                    tool = t
                    apply_tool(true)
                    return
                end
            end
        end
    end
end

-- The first thing that can be upgraded and paid for
function bt_upgrade()
    for i = 1, MAP_N do
        local t = m_type[i]
        if DF_OWN[t + 1] == 1 and m_lvl[i] < UPG_MAX and upg_why(i) == 0 and credits >= upg_cost(t, m_lvl[i]) then
            upgrade_tile(i, (i - 1) % MAP_W, (i - 1) // MAP_W)
            return true
        end
    end
    return false
end

function bt_step()
    bt_low = min_i(bt_low, df_core)
    if wv_n ~= bt_wave then
        -- (balance.py, FIELDS, has the same order)
        bt_put(bt_wave)
        bt_put(df_core * 100 // DF_CORE)
        bt_put(bt_low * 100 // DF_CORE)
        bt_put(credits)
        bt_put(tur_n)
        bt_put(pop)
        bt_put(bt_t // 60)
        bt_put(df_kills)
        bt_put(shield_max)
        bt_put(dome_r)
        bt_wave = wv_n
        bt_t = 0
        bt_low = df_core
    end
    bt_t = bt_t + 1
    if bt_t % BOT_EVERY ~= 0 then return end
    if BOT_RICH then credits = max_i(credits, 20000) end
    local g = 12
    if BOT_KIND == 1 then
        g = BT_SHOP[bt_n % #BT_SHOP + 1]
        if tool_locked(g) then g = 12 end
        if tur_n >= DF_GUNS then
            bt_upgrade()
            return
        end
        if bt_n > 8 and bt_n % 3 == 0 then
            if bt_upgrade() then
                bt_n = bt_n + 1
                return
            end
            if unlocked & U_TIER2 ~= 0 and credits < 2400 then return end        -- (it saves up for one)
        end
    end
    if credits < tool_cost(g) then return end
    local a = math.random(0, 255)
    if BOT_KIND == 1 then a = wv_dir[math.random(1, wv_dn)] + math.random(-20, 20) end
    local inset = 1
    if g == 13 then inset = 2 end
    bt_place(g, a, inset)
    bt_n = bt_n + 1
end

function bot_loop()
    if bt_show then return end
    if gs == GS_PLAY and wv_n >= BOT_STOP and wv_on and (enemy_n >= 14 or wv_left <= 0) then          -- (many, or all there are)
        bt_show = true
        return
    end
    if gs == GS_TITLE and anim > 4 then
        game_new(BOT_SITE, MODE_DEFEND)
        start_play(true)
    end
    if gs == GS_WON then gs = GS_PLAY end                 -- (it goes on without end)
    if gs == GS_PLAY then
        for q = 1, BOT_TICKS do
            if gs ~= GS_PLAY then break end
            anim = anim + 1
            sim_step()
            events_update()
            bt_step()
            if msg_t > 0 then msg_t = msg_t - 1 end
        end
    elseif gs == GS_LOST and not bt_over then
        bt_over = true
        bt_put(BT_END)
        bt_put(wv_n)
        bt_put(df_kills)
    end
end
