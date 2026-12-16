-- ARCAVITA: the frame rate under load.
--
-- A frame of the console is 250,000 cycles. The game does everything once in it: the buttons, the simulation, the picture. When that
-- does not fit, the console runs on into the next frame, and what the player sees is a stutter: one step takes a sixtieth of a second,
-- the next a thirtieth, and the attackers slow down and speed up. A steady 30 pictures a second looks better than that, and costs half.
--
-- So when frames keep running over (a late wave, sixty guns, the whole map in view) the work is laid out over two frames: one thinks, two
-- steps of the simulation at once, and the next draws. The game goes on at exactly the same speed, the buttons are still read in every
-- frame (a press lasts one), and only the picture comes half as often. The screen keeps what was drawn, so the frame that does not draw
-- shows the last picture. When there is room again for a while, it goes back to 60.
--
-- A single long frame (a garbage collection, the dome that grows) changes nothing: it takes three late ones in quick succession, or one in
-- every twenty or so that goes on for a while.
-- Every global here starts with pf_ / PF_.

PF_AUTO = true           -- false: never (the old way, 60 and stutters)
PF_LATE = 24             -- a late frame adds this much to pf_late, which loses 1 a frame
PF_ENTER = 50            -- ... and above this it is 30
PF_FIT = 212500          -- cycles: what a whole frame's work may take to go back to 60 (85% of the frame)
PF_CALM = 90             -- for this many pictures in a row
pf_half = false          -- 30 pictures a second
pf_draws = false         -- at 30: this frame draws (the one before it thought)
pf_late = 0
pf_frame = 0             -- the console's frame counter at the last turn
pf_think = 0             -- cycles the last thinking frame took, with two steps of the simulation
pf_calm = 0

-- At the top of every turn of the colony: has the last one run over?
function pf_begin()
    local f = system.frames()
    local d = f - pf_frame
    pf_frame = f
    if pf_half then return end
    if d > 1 and d < 8 then pf_late = pf_late + PF_LATE elseif pf_late > 0 then pf_late = pf_late - 1 end
    if pf_late > PF_ENTER and PF_AUTO then
        pf_half = true
        pf_draws = false
        pf_calm = 0
    end
end

-- At the end of it: `drew` when it drew. Is there room for 60 again?
function pf_end(drew)
    if not pf_half then return end
    pf_draws = not drew
    local c = system.cycles()
    if system.frames() ~= pf_frame then c = 250000 end             -- (it ran over)
    if not drew then
        pf_think = c
    elseif c + pf_think // 2 < PF_FIT then
        pf_calm = pf_calm + 1
        if pf_calm >= PF_CALM then pf_stop() end
    else
        pf_calm = 0
    end
end

-- Back to 60 (also when the colony is left, or a menu opens)
function pf_stop()
    pf_half = false
    pf_draws = false
    pf_late = 0
end
