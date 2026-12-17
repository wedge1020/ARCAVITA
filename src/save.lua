-- Arcavita: saving to and loading from the memory card.
-- SAVE_SLOTS slots of SAVE_SLOT_WORDS words each, after a small card header.
-- Slot: SAVE_HDR header words, then one word per tile:
--   type | level << 5 | damage << 7 | floor variant << 11
-- (the level of a zone is its density 0..3, of any other building its upgrade Tier 1 to III as 0..2; the type takes
-- 5 bits: 0..18 are used). Header word 35: the unlocked build-tree items (U_* bits), 37 to 43: the mode and DEFEND's state,
-- and after the tiles (SAVE_XT) its mines and beacons: kind | tile x << 4 | tile y << 12 | hit points << 20.

slot_ok = {}
slot_biome = {}
slot_month = {}
slot_pop = {}
slot_mode = {}
slot_wave = {}
slot_s = {}              -- the row of each slot in the menus, made by slots_scan (which runs when one of them opens)

-- The memory card: words 0 to 31 are the settings record, SAVE_SLOTS slots of SAVE_SLOT_WORDS words follow from word 32.
-- Settings record (settings_load / settings_save; one record for everything the player sets, so a new setting takes
-- a few bits of word 1 and never a word of its own):
--   word 0: SET_MAGIC ("ARS1"); a card without it has no settings and the defaults stand
--   word 1: bits 0-3 music volume (0..10), bits 4-7 sound effects volume (0..10), bit 8 mouse click (0 builds,
--           1 selects), bit 9 tutorial finished, bits 12-15 language (0 English, 1 Spanish, 2 French), the other bits 0
--   words 2 and 3: the most waves beaten in DEFEND, 8 bits a site, four sites a word
--   words 4 and 5: the same for SURVIVE
--   words 6 and 7: reserved (0)
SET_MAGIC = 0x41525331

-- Every access to the card goes through this test, made right before the access (the card can be pulled out while
-- the game runs, and some emulators have none): no memcard[...] read or write and no memcard.title() without it.
function card_ok()
    return ioports.mem.connected
end

function settings_load()
    if not card_ok() then return end
    if memcard[0] ~= SET_MAGIC then return end
    local w = memcard[1]
    set_music = clamp(w & 15, 0, 10)
    set_sfx = clamp((w >> 4) & 15, 0, 10)
    set_click = (w >> 8) & 1
    set_tut = (w >> 9) & 1
    set_lang = (w >> 12) & 15
    for b = 0, BIOME_COUNT - 1 do
        df_best[b + 1] = (memcard[2 + b // 4] >> (b % 4 * 8)) & 255
        sv_best[b + 1] = (memcard[4 + b // 4] >> (b % 4 * 8)) & 255
    end
    if set_lang >= LANG_N then set_lang = 0 end         -- (a language this version does not know: English)
end

function settings_save()
    set_dirty = false
    if not card_ok() then return end
    memcard.title("ARCAVITA COLONIES")
    memcard[1] = set_music | (set_sfx << 4) | (set_click << 8) | (set_tut << 9) | (set_lang << 12)
    for q = 0, (BIOME_COUNT - 1) // 4 do
        local best = 0
        local sv = 0
        for b = q * 4, min_i(q * 4 + 3, BIOME_COUNT - 1) do
            best = best | (min_i(df_best[b + 1], 255) << (b % 4 * 8))
            sv = sv | (min_i(sv_best[b + 1], 255) << (b % 4 * 8))
        end
        memcard[2 + q] = best
        memcard[4 + q] = sv
    end
    memcard[0] = SET_MAGIC
end

function slot_base(s)
    return 32 + s * SAVE_SLOT_WORDS
end

function slots_scan()
    for k = 1, SAVE_SLOTS do
        slot_ok[k] = false
        slot_biome[k] = 0
        slot_month[k] = 0
        slot_pop[k] = 0
        slot_mode[k] = MODE_BUILD
        slot_wave[k] = 0
        if card_ok() then
            local b = slot_base(k - 1)
            if memcard[b] == SAVE_MAGIC then
                slot_ok[k] = true
                slot_biome[k] = clamp(memcard[b + 1], 1, BIOME_COUNT)
                slot_month[k] = memcard[b + 2]
                slot_pop[k] = memcard[b + 4]
                slot_mode[k] = memcard[b + 37]
                slot_wave[k] = memcard[b + 38]
            end
        end
        slot_s[k] = slot_label(k)
    end
end

function slot_label(k)
    local gap = "   "
    if k > 9 then gap = "  " end
    if not slot_ok[k] then return TXT_SLOT .. k .. gap .. TXT_SLOT_EMPTY end
    local m = slot_month[k]
    if slot_mode[k] > MODE_BUILD and slot_mode[k] < MODE_N then
        return TXT_SLOT .. k .. gap .. BIOME_SHORT[slot_biome[k]] .. "  " .. MODE_NAME[slot_mode[k] + 1] .. "  " ..
               TXT_D_WAVE .. slot_wave[k]
    end
    return TXT_SLOT .. k .. gap .. BIOME_SHORT[slot_biome[k]] .. "  " .. TXT_YEAR .. (m // 12 + 1) ..
           " " .. TXT_MONTH .. (m % 12 + 1) .. "  " .. TXT_POP .. fmt_num(slot_pop[k])
end

function any_save()
    if not card_ok() then return false end
    slots_scan()
    for k = 1, SAVE_SLOTS do
        if slot_ok[k] then return true end
    end
    return false
end

-- Header fields, in order (index 0 is the magic word)
function save_game(s)
    if not card_ok() then
        say(TXT_NO_CARD_SAVE, 3)
        snd(snd_error)
        return
    end
    local b = slot_base(s)
    quick_slot = s
    memcard.title("ARCAVITA COLONIES")
    -- invalidate first, so an interrupted save is never taken for a good one
    memcard[b] = 0
    memcard[b + 1] = biome
    memcard[b + 2] = month_total
    memcard[b + 3] = credits
    memcard[b + 4] = pop
    memcard[b + 5] = dome_r
    memcard[b + 6] = tax
    memcard[b + 7] = shield
    memcard[b + 8] = approval
    memcard[b + 9] = cur_x
    memcard[b + 10] = cur_y
    memcard[b + 11] = speed
    memcard[b + 12] = bankrupt_months
    memcard[b + 14] = ev_cooldown
    memcard[b + 15] = milestones
    memcard[b + 16] = flare_months
    memcard[b + 17] = workers
    memcard[b + 18] = jobs_work
    memcard[b + 19] = jobs_mkt
    memcard[b + 20] = power_sup
    memcard[b + 21] = power_dem
    memcard[b + 22] = air_sup
    memcard[b + 23] = air_dem
    memcard[b + 24] = dem_hab
    memcard[b + 25] = dem_work
    memcard[b + 26] = dem_mkt
    memcard[b + 27] = income_last
    memcard[b + 28] = upkeep_last
    memcard[b + 29] = shield_max
    memcard[b + 30] = n_pylon
    memcard[b + 31] = disaster_penalty
    memcard[b + 32] = pop_peak
    memcard[b + 33] = 1 + view_mode       -- 1 top-down, 2 isometric (0, in older saves: isometric)
    memcard[b + 34] = iso_rot             -- the isometric view's rotation 0..3 (0 in older saves)
    memcard[b + 36] = zm_lv               -- the zoom level 1..4 (1/2x .. 5/4x; 0 in older saves: 1x)
    -- the mode, and what DEFEND adds (0 in older saves: BUILD). A wave that is being fought is saved as still to come.
    memcard[b + 37] = mode
    memcard[b + 38] = wv_n
    memcard[b + 39] = wv_on and 600 or wv_t
    memcard[b + 40] = wv_seed
    memcard[b + 41] = df_core
    memcard[b + 42] = df_kills
    memcard[b + 43] = df_secured and 1 or 0
    for k = 1, XT_MAX do
        memcard[b + SAVE_XT + k] = xt_k[k] | (xt_tx[k] << 4) | (xt_ty[k] << 12) | (xt_hp[k] << 20)
    end
    local sum = 0
    local p = b + SAVE_HDR
    for i = 1, MAP_N do
        local w = m_type[i] | (m_lvl[i] << 5) | (m_dmg[i] << 7) | (m_var[i] << 11)
        memcard[p] = w
        sum = (sum * 31 + w) & 0xFFFFFF
        p = p + 1
    end
    memcard[b + 13] = sum
    memcard[b + 35] = unlocked            -- the build tree (0 in older saves: worked out again on loading)
    memcard[b] = SAVE_MAGIC
    say(TXT_SAVED .. (s + 1) .. ".", 4)
    snd(snd_select)
end

function load_game(s)
    if not card_ok() then
        say(TXT_NO_CARD_LOAD, 3)
        snd(snd_error)
        return false
    end
    local b = slot_base(s)
    if memcard[b] ~= SAVE_MAGIC then
        snd(snd_error)
        return false
    end
    -- check the tiles before touching the running game
    local sum = 0
    local p = b + SAVE_HDR
    for i = 1, MAP_N do
        sum = (sum * 31 + memcard[p]) & 0xFFFFFF
        p = p + 1
    end
    if sum ~= memcard[b + 13] then
        say(TXT_DAMAGED, 3)
        snd(snd_error)
        return false
    end
    local md = memcard[b + 37]
    if md < 0 or md >= MODE_N then md = MODE_BUILD end
    mode_set(md)
    sim_new(clamp(memcard[b + 1], 1, BIOME_COUNT))
    map_clear()
    zm_lv = memcard[b + 36]
    if zm_lv < 1 or zm_lv > ZM_N then zm_lv = ZM_ONE end
    zm_apply()
    iso_set_rot(clamp(memcard[b + 34], 0, 3), true)      -- before the tiles: the corridors' sprites depend on it
    dome_set(clamp(memcard[b + 5], DOME_START, DOME_MAX))
    p = b + SAVE_HDR
    for y = 0, MAP_H - 1 do
        for x = 0, MAP_W - 1 do
            local w = memcard[p]
            local i = y * MAP_W + x + 1
            local t = w & 31
            if t >= T_COUNT then t = T_EMPTY end
            m_var[i] = (w >> 11) & 1
            if t ~= T_EMPTY then
                local lv = (w >> 5) & 3
                if t > T_MKT then lv = min_i(lv, UPG_MAX * UPG_OK[t + 1]) end      -- a building's level: Tier 1 to III
                tile_set(x, y, t, lv)
                m_dmg[i] = (w >> 7) & 15
            end
            p = p + 1
        end
    end
    floors_rebuild()                      -- the saved floor variants are in
    month_total = memcard[b + 2]
    credits = memcard[b + 3]
    pop = memcard[b + 4]
    tax = clamp(memcard[b + 6], 0, 20)
    shield = memcard[b + 7]
    approval = clamp(memcard[b + 8], 0, 100)
    cur_x = clamp(memcard[b + 9], 0, MAP_W - 1)
    cur_y = clamp(memcard[b + 10], 0, MAP_H - 1)
    speed = clamp(memcard[b + 11], 0, 3)
    bankrupt_months = memcard[b + 12]
    ev_cooldown = memcard[b + 14]
    milestones = memcard[b + 15]
    flare_months = memcard[b + 16]
    workers = memcard[b + 17]
    jobs_work = memcard[b + 18]
    jobs_mkt = memcard[b + 19]
    power_sup = memcard[b + 20]
    power_dem = memcard[b + 21]
    air_sup = memcard[b + 22]
    air_dem = memcard[b + 23]
    dem_hab = memcard[b + 24]
    dem_work = memcard[b + 25]
    dem_mkt = memcard[b + 26]
    income_last = memcard[b + 27]
    upkeep_last = memcard[b + 28]
    shield_max = memcard[b + 29]
    n_pylon = memcard[b + 30]
    disaster_penalty = memcard[b + 31]
    pop_peak = memcard[b + 32]
    if md_waves then
        wv_n = max_i(memcard[b + 38], 1)
        wv_t = clamp(memcard[b + 39], 60, wv_pause(wv_n))
        wv_seed = memcard[b + 40]
        df_core = clamp(memcard[b + 41], 1, DF_CORE)
        df_kills = memcard[b + 42]
        df_secured = memcard[b + 43] == 1
        wv_plan(wv_n)
        for k = 1, XT_MAX do
            local w = memcard[b + SAVE_XT + k]
            local kind = w & 15
            if kind == XT_MINE or kind == XT_BEACON then xt_add(kind, (w >> 4) & 63, (w >> 12) & 63, (w >> 20) & 255) end
        end
        if md_ai then
            gv_left = 0
            gv_start()
        end
    end
    unlocked = memcard[b + 35] & U_ALL     -- 0 in saves from before the build tree
    unlock_check(false)                    -- ... which gets what the colony already qualifies for
    if memcard[b + 33] == 1 then view_mode = VM_TOP else view_mode = VM_ISO end
    power_ratio = ratio(power_sup, power_dem)
    air_ratio = ratio(air_sup, air_dem)
    events_reset()
    net_update()
    turrets_rebuild()
    quick_slot = s
    say(TXT_LOADED .. (s + 1) .. ".", 4)
    snd(snd_select)
    start_play(false)
    return true
end
