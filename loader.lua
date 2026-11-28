local games = {
    [{15230308693}] = {"https://raw.githubusercontent.com/TrickyAH/Scripts/refs/heads/main/Slime.lua"},
    [{12135645852}] = {"https://raw.githubusercontent.com/TrickyAH/Scripts/main/Anime%20Catching%20Simulator%20Exploit"},
    [{9031522337}] = {"https://raw.githubusercontent.com/TrickyAH/Scripts/main/Rpg%20Champions%20Exploit"},
    [{9474703390, 10202329527, 13117265227, 9799727321}] = {"https://raw.githubusercontent.com/TrickyAH/Scripts/main/project_mugetsu.lua", "https://raw.githubusercontent.com/TrickyAH/Scripts/main/9799727321.lua"},
    [{8651781069}] = {"https://raw.githubusercontent.com/TrickyAH/Scripts/main/Voxlblade.lua"},
    [{4505214429}] = {"https://raw.githubusercontent.com/TrickyAH/Scripts/main/Soul-Eater-Resonance.lua"},
    [{11542692507}] = {"https://raw.githubusercontent.com/TrickyAH/Scripts/main/anime_souls_simulator.lua"},
    [{8874112980}] = {"https://raw.githubusercontent.com/TrickyAH/Scripts/main/demon_slayer_midnight_sun.lua"},
    [{13190091082, 11599532987}] = {"https://raw.githubusercontent.com/TrickyAH/Scripts/main/wisteria_2.lua"},
    [{79389059854988}] = {"https://raw.githubusercontent.com/TrickyAH/Scripts/main/my_anime_mine.lua"},
    [{74183246285569, 82739382053686}] = {"https://raw.githubusercontent.com/TrickyAH/Scripts/main/steal_a_superpower.lua"},
    [{17399149936, 17399170300}] = {"https://raw.githubusercontent.com/TrickyAH/Scripts/main/anime_crossover_defense.lua"},
}

for ids, urls in next, games do
    if table.find(ids, game.PlaceId) then
        for _, url in ipairs(urls) do
            loadstring(game:HttpGet(url))();
        end
        break
    end
end
