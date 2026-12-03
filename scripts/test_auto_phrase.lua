-- Run from repository root with Lua 5.3+:
-- lua scripts/test_auto_phrase.lua
local AP = dofile("lua/wanxiang/auto_phrase.lua")
local tests = 0

local function candidate(text, code, input, kind, start, finish)
    local c = {
        text = text, comment = code, type = kind or "phrase",
        start = start or 0, _end = finish or #input,
    }
    function c:get_genuine() return self end
    return c
end

local function check(input, candidates, expected)
    local source = {}
    function source:iter()
        local i = 0
        return function()
            i = i + 1
            return candidates[i]
        end
    end
    local output = {}
    _G.yield = function(c) output[#output + 1] = c.text end
    AP.func(source, { engine = { context = { input = input } } })
    assert(table.concat(output, "|") == table.concat(expected, "|"),
        input .. ": " .. table.concat(output, "|"))
    tests = tests + 1
end

local input = "ji;vv"
check(input, {
    candidate("脊椎", "ji;day vv;mr", input),
    candidate("继", "ji;vvdp", input),
    candidate("级", "ji;vvpv", input),
    candidate("丝", "si;vv", input), -- wrong sound must not be promoted
    candidate("纪", "ji;vv", input), -- exact before prefixes
    candidate("记", "ji;dv", input), -- unrelated shape
}, { "纪", "继", "级", "脊椎", "丝", "记" })

for _, alias in ipairs({ {"e", "o"}, {"s", "p"}, {"es", "op"} }) do
    input = "ji;" .. alias[1]
    check(input, {
        candidate("词组", "", input),
        candidate("甲", "ji;" .. alias[2] .. "v", input),
        candidate("乙", "ji;" .. alias[2], input),
    }, { "乙", "甲", "词组" })
end

input = "jj;vv"
check(input, {
    candidate("词组", "", input),
    candidate("丝", "si;vv", input),
    candidate("级", "ji;vvpv", input),
}, { "丝", "级", "词组" })

for _, plain in ipairs({ "ji", "ji;", "jivv", "ji vv", "ji;vv vv;mr", "abc;vv" }) do
    check(plain, {
        candidate("词组", "", plain),
        candidate("级", "ji;vvpv", plain),
    }, { "词组", "级" })
end

input = "ji;vv"
check(input, {
    candidate("词组", "", input),
    candidate("级", "ji;vvpv", input, "phrase", 0, 3), -- partial coverage
    candidate("继", "ji;vvdp", input, "phrase", 1),
    candidate("纪", "ji;vv", input, "table"), -- not a spelling candidate
}, { "词组", "级", "继", "纪" })

-- Scan limit: preserve the unscanned tail, without losing or duplicating candidates.
local many, expected = {}, { "级" }
for i = 1, 55 do
    many[i] = candidate("词" .. i, "", input)
    if i ~= 50 then expected[#expected + 1] = "词" .. i end
end
many[50] = candidate("级", "ji;vvpv", input)
check(input, many, expected)

-- Existing sentence/user-phrase promotion remains active without shape input.
input = "jivv"
check(input, {
    candidate("整句", "", input, "sentence"),
    candidate("造词", "", input, "user_phrase"),
}, { "造词", "整句" })

print(string.format("auto_phrase: %d tests passed", tests))
