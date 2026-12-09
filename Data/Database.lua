-- ============================================================
-- Decor Vendor: Database.lua
-- Consolidated file. Each section below is one original file,
-- preserved verbatim and wrapped in its own function scope:
-- (function(...) ... end)(...). That gives the section exactly
-- the behavior it had as a separate file - its local variables
-- stay private, and a top-level return or guard clause exits
-- only that section. Sections run in the original .toc order.
--  , soldBy = {}
--, sources = {125,}
-- ============================================================

-- ------------------------------------------------------------
-- SECTION: Data/ActiveDatabase.lua
-- ------------------------------------------------------------
(function(...)
--[[
AUTO-GENERATED DATA FILE

This database was generated programmatically using
custom tooling and in-game data sources.

Not copied from any addon or third-party database.

Structure and formatting are unique to Decor Vendor.

Any similarities to other addons are coincidental and
based on shared game data provided by Blizzard.

This file may be regenerated at any time.
]]
-- ============================================================
-- Decor Vendor Data
-- ActiveDatabase.lua
-- Shared active item database setup
-- ============================================================

local addonName, DVD = ...

DVD.ActiveItems = DVD.ActiveItems or {}

-- Compatibility tables.
-- These can stay for now in case old debug tools still touch them.
DVD.ActiveItemsByExpansion = DVD.ActiveItemsByExpansion or {}
DVD.ActiveItemSources = DVD.ActiveItemSources or {}

-- Temporary compatibility helper.
-- Keep this while any leftover files still use DVD.RegisterActiveItems().
function DVD.RegisterActiveItems(groupName, items)
    if not groupName or type(items) ~= "table" then
        return
    end

    DVD.ActiveItems = DVD.ActiveItems or {}

    for itemID, data in pairs(items) do
        if type(itemID) == "number" and type(data) == "table" then
            data.expansion = data.expansion or groupName

            if DVD.ActiveItems[itemID] then
                print("|cffffcc00DecorVendorData duplicate itemID:|r", itemID, "old:", tostring(DVD.ActiveItemSources[itemID]), "new:", tostring(groupName))
            end

            DVD.ActiveItems[itemID] = data
            DVD.ActiveItemSources[itemID] = groupName

            DVD.ActiveItemsByExpansion[groupName] = DVD.ActiveItemsByExpansion[groupName] or {}
            DVD.ActiveItemsByExpansion[groupName][itemID] = data
        end
    end
end

function DVD.GetActiveItem(itemID)
    return DVD.ActiveItems and DVD.ActiveItems[itemID]
end

function DVD.GetModel3D(itemID)
    local item = DVD.GetActiveItem(itemID)
    return item and item.model3D
end

function DVD.GetDecorID(itemID)
    local item = DVD.GetActiveItem(itemID)
    return item and item.decorID
end

function DVD.CountActiveItems()
    local count = 0

    for _ in pairs(DVD.ActiveItems or {}) do
        count = count + 1
    end

    return count
end

function DVD.CountActiveGroup(groupName)
    local count = 0
    local group = DVD.ActiveItemsByExpansion and DVD.ActiveItemsByExpansion[groupName]

    for _ in pairs(group or {}) do
        count = count + 1
    end

    return count
end
end)(...);

-- ------------------------------------------------------------
-- SECTION: Catalog/CatalogRecords.lua
-- ------------------------------------------------------------
(function(...)
-- ============================================================
-- Decor Vendor Gallery
-- Data/CatalogRecords.lua
-- Builds live housing catalog records from Blizzard APIs
-- ============================================================

local addonName, DVD = ...

-- Compatibility alias:
-- This lets the old Gallery.catalogRecords / Gallery.LoadCatalogRecords
-- function names keep working while the real owner is DecorVendorData.
local Gallery = DVD

Gallery.catalogRecords = Gallery.catalogRecords or {}
Gallery.catalogByDecorID = Gallery.catalogByDecorID or {}
Gallery.catalogByItemID = Gallery.catalogByItemID or {}

Gallery.catalogLoaded = Gallery.catalogLoaded or false
Gallery.catalogLoading = Gallery.catalogLoading or false
Gallery.catalogSearcher = Gallery.catalogSearcher or nil

local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local ALL_CATEGORY_ATLAS = "category-icons_all_inactive"

local function IsValidFileID(id)
    return type(id) == "number" and id > 0
end

local function IsValidString(value)
    return type(value) == "string" and value ~= ""
end

local function CalculateTotalOwned(info)
    if type(info) ~= "table" then return 0 end

    return
        (tonumber(info.totalNumPlaced) or 0) +
        (tonumber(info.totalNumStored) or 0) +
        (tonumber(info.remainingRedeemable) or 0)
end

local function IsInfoCollected(info)
    return CalculateTotalOwned(info) > 0
end

local function GetCatalogIcon(info)
    if type(info) ~= "table" then
        return FALLBACK_ICON, "texture", true
    end

    if IsValidFileID(info.iconTexture) or IsValidString(info.iconTexture) then
        return info.iconTexture, "texture", false
    end

    if IsValidString(info.iconAtlas) then
        return info.iconAtlas, "atlas", false
    end

    if C_HousingCatalog then
        if C_HousingCatalog.GetCatalogCategoryInfo and info.categoryIDs then
            for _, categoryID in ipairs(info.categoryIDs) do
                local categoryInfo = C_HousingCatalog.GetCatalogCategoryInfo(categoryID)

                if categoryInfo and IsValidString(categoryInfo.icon) then
                    return categoryInfo.icon, "atlas", true
                end
            end
        end

        if C_HousingCatalog.GetCatalogSubcategoryInfo and info.subcategoryIDs then
            for _, subcategoryID in ipairs(info.subcategoryIDs) do
                local subcategoryInfo = C_HousingCatalog.GetCatalogSubcategoryInfo(subcategoryID)

                if subcategoryInfo and IsValidString(subcategoryInfo.icon) then
                    return subcategoryInfo.icon, "atlas", true
                end
            end
        end
    end

    return ALL_CATEGORY_ATLAS, "atlas", true
end

local function GetCatalogInfoByRecord(entryType, recordID)
    if not C_HousingCatalog or not C_HousingCatalog.GetCatalogEntryInfoByRecordID then
        return nil
    end

    local ok, info = pcall(
        C_HousingCatalog.GetCatalogEntryInfoByRecordID,
        entryType,
        recordID,
        true
    )

    if ok and info then
        return info
    end

    ok, info = pcall(
        C_HousingCatalog.GetCatalogEntryInfoByRecordID,
        entryType,
        recordID
    )

    if ok and info then
        return info
    end

    return nil
end

local function BuildCatalogRecord(entryVariantID, info)
    if not entryVariantID or type(info) ~= "table" then return nil end
    if info.isPrefab then return nil end

    local decorEntryType = Enum.HousingCatalogEntryType and Enum.HousingCatalogEntryType.Decor or 1

    -- Keep this gallery as decor only, not rooms.
    if entryVariantID.entryType and entryVariantID.entryType ~= decorEntryType then
        return nil
    end

    local icon, iconType, isModelOnly = GetCatalogIcon(info)
    local recordID = entryVariantID.recordID

    return {
        catalogRecord = true,

        entryID = entryVariantID,
        entryType = entryVariantID.entryType,
        recordID = recordID,
        decorID = recordID,

        itemID = info.itemID,
        name = info.name or ("Decor " .. tostring(recordID)),

        icon = icon,
        iconType = iconType,
        isModelOnly = isModelOnly,

        model3D = info.asset,
        asset = info.asset,
        uiModelSceneID = info.uiModelSceneID,

        sourceText = info.sourceText or "",

        categoryIDs = info.categoryIDs or {},
        subcategoryIDs = info.subcategoryIDs or {},

        size = info.size or 0,
        isIndoors = info.isAllowedIndoors or false,
        isOutdoors = info.isAllowedOutdoors or false,
        canCustomize = info.canCustomize or false,

        totalOwned = CalculateTotalOwned(info),
        isCollected = IsInfoCollected(info),
        quantity = info.totalNumStored or 0,
        numPlaced = info.totalNumPlaced or 0,
        remainingRedeemable = info.remainingRedeemable or 0,
    }
end

function Gallery.ClearCatalogRecords()
    wipe(Gallery.catalogRecords)
    wipe(Gallery.catalogByDecorID)
    wipe(Gallery.catalogByItemID)

    Gallery.catalogLoaded = false
    Gallery.catalogLoading = false
    Gallery.catalogSearcher = nil
end

local function ShowCatalogTip(text)
    if Gallery.frame and Gallery.frame.bottom and Gallery.frame.bottom.tipText then
        Gallery.frame.bottom.tipText:SetText("|cffffd100Tip:|r " .. tostring(text))
        Gallery.frame.bottom.tipText:Show()
        return
    end

    -- Chat fallback, only once.
    if not Gallery._catalogTipPrinted then
        Gallery._catalogTipPrinted = true
        print("|cffffd100Decor Vendor Gallery:|r " .. tostring(text))
    end
end

function Gallery.ProcessCatalogSearchResults()
    local searcher = Gallery.catalogSearcher
    if not searcher then
        return
    end

    local results = searcher:GetCatalogSearchResults()

if not results or #results == 0 then
    ShowCatalogTip("Housing Catalog data is still loading. The Gallery should fill in shortly.")
    Gallery.catalogLoading = false
    return
end

    wipe(Gallery.catalogRecords)
    wipe(Gallery.catalogByDecorID)
    wipe(Gallery.catalogByItemID)

    local seen = {}
    local count = 0

    for _, entryVariantID in ipairs(results) do
        local recordID = entryVariantID.recordID

        if recordID and not seen[recordID] then
            seen[recordID] = true

            local info = GetCatalogInfoByRecord(entryVariantID.entryType, recordID)
            local record = BuildCatalogRecord(entryVariantID, info)

            if record then
                table.insert(Gallery.catalogRecords, record)

                Gallery.catalogByDecorID[record.decorID] = record

                if record.itemID then
                    Gallery.catalogByItemID[record.itemID] = record
                end

                count = count + 1
            end
        end
    end

    Gallery.catalogLoaded = true
    Gallery.catalogLoading = false

if Gallery.frame and Gallery.frame.bottom and Gallery.frame.bottom.tipText then
    Gallery.frame.bottom.tipText:SetText("|cffffd100Tip:|r First Gallery load may take a moment.")
end
    -- Optional Gallery UI refresh.
    -- DecorVendorData should not require the Gallery addon, but if Gallery is loaded,
    -- refresh it after the shared catalog records update.
    local G = _G.DecorVendorGallery

    if G and G.frame and G.frame:IsShown() then
        if G.BuildItemList then
            G.BuildItemList()
        end

        if G.RefreshGrid then
            G.RefreshGrid()
        end
    end
end

function Gallery.LoadCatalogRecords(callback)
    if Gallery.catalogLoaded then
        if callback then callback(true) end
        return
    end

    if Gallery.catalogLoading then
        if callback then
            C_Timer.After(0.25, function()
                callback(Gallery.catalogLoaded)
            end)
        end
        return
    end

    if not C_HousingCatalog or not C_HousingCatalog.CreateCatalogSearcher then
        print("|cffff4040Decor Vendor Gallery:|r Housing catalog API is not ready.")
        if callback then callback(false) end
        return
    end

    local searcher = C_HousingCatalog.CreateCatalogSearcher()

    if not searcher then
        print("|cffff4040Decor Vendor Gallery:|r Could not create housing catalog searcher.")
        if callback then callback(false) end
        return
    end

    Gallery.catalogSearcher = searcher
    Gallery.catalogLoading = true

    searcher:SetStoredOnly(false)
    searcher:SetBaseVariantOnly(true)
    searcher:SetCollected(true)
    searcher:SetUncollected(true)
    searcher:SetAutoUpdateOnParamChanges(false)

    -- nil = full catalog context, like Blizzard's catalog/dashboard behavior.
    if searcher.SetEditorModeContext then
        searcher:SetEditorModeContext(nil)
    end

    searcher:SetResultsUpdatedCallback(function()
        Gallery.ProcessCatalogSearchResults()

        if callback then
            callback(Gallery.catalogLoaded)
        end
    end)

    searcher:RunSearch()

    -- Fallback if callback is slow/weird.
    C_Timer.After(5, function()
        if Gallery.catalogLoading then
            Gallery.ProcessCatalogSearchResults()

            if callback then
                callback(Gallery.catalogLoaded)
            end
        end
    end)
end
end)(...);

-- ------------------------------------------------------------
-- SECTION: Data/ActiveItems.lua
-- ------------------------------------------------------------
(function(...)
-- ============================================================
-- Decor Vendor Data
-- Expansions/ActiveItems.lua
-- Combined ActiveItems database
--minInterface = 120007
-- ============================================================
-- Total Compiled Items: 2121
--1442 sold by

local addonName, DVD = ...

DVD.ActiveItems = DVD.ActiveItems or {}

do -- Regular Vendors

do -- 🏪 VENDOR NPC: 1247 (Innkeeper Belm)
DVD.ActiveItems[256330] = { decorID = 11130, model3D = 7385421, soldBy = {1247}, source = "vendor" } -- Kharanos Stone Bed
end

do -- 🏪 VENDOR NPC: 3178 (Stuart Fleming)
DVD.ActiveItems[257405] = { decorID = 11495, model3D = 306198, soldBy = {3178}, source = "vendor" } -- Baradin Bay Fishing Rack
end

do -- 🏪 VENDOR NPC: 13217 (Thanthaldis Snowgleam)
DVD.ActiveItems[246424] = { decorID = 2241, model3D = 197557, soldBy = {13217}, source = "vendor" } -- Square Stormpike Table
end

do -- 🏪 VENDOR NPC: 50304 (Captain Donald Adams)
DVD.ActiveItems[245505] = { decorID = 924, model3D = 397901, soldBy = {50304}, source = "vendor", noxp = true } -- Lordaeron Fencepost
end

do -- 🏪 VENDOR NPC: 68363 (Quackenbush) 68364 (Paul North)
DVD.ActiveItems[255840] = { decorID = 10913, model3D = 7377919, soldBy = {68363, 68364}, source = "vendor" } -- Champion Brawler's Gloves
DVD.ActiveItems[259071] = { decorID = 12263, model3D = 7434011, soldBy = {68363, 68364}, source = "vendor" } -- Brawler's Guild Punching Bag
DVD.ActiveItems[263026] = { decorID = 14815, model3D = 378577, soldBy = {68363, 68364}, source = "vendor", noxp = true } -- Brawler's Barricade
end

do -- 🏪 VENDOR NPC: 76872 (Supplymaster Eri)
DVD.ActiveItems[244324] = { decorID = 1416, model3D = 1021574, soldBy = {76872}, source = "vendor" } -- Peon's Work Bucket
end

do -- 🏪 VENDOR NPC: 78564 (Sergeant Crowler Alliance)
DVD.ActiveItems[245275] = { decorID = 126, model3D = 936441, soldBy = {78564}, source = "vendor", noxp = true } -- Rolled Scroll
end

do -- 🏪 VENDOR NPC: 79774 (Sergeant Grimjaw Horde)
DVD.ActiveItems[244316] = { decorID = 1408, model3D = 984690, soldBy = {79774}, source = "vendor", noxp = true } -- Warsong Workbench
DVD.ActiveItems[245443] = { decorID = 1353, model3D = 971720, soldBy = {79774}, source = "vendor", noxp = true  } -- Frostwolf Round Table
DVD.ActiveItems[244653] = { decorID = 1443, model3D = 974442, soldBy = {79774}, source = "vendor", noxp = true  } -- Orcish Scribe's Drafting Table
end

do -- 🏪 VENDOR NPC: 79812 (Moz'def)
DVD.ActiveItems[245437] = { decorID = 1326, model3D = 1005516, soldBy = {79812}, source = "vendor" } -- Orc-Forged Weaponry
DVD.ActiveItems[245442] = { decorID = 1352, model3D = 971718, soldBy = {79812}, source = "vendor" } -- Warsong Footrest
end

do -- 🏪 VENDOR NPC: 81133 (Artificer Kallaes)
DVD.ActiveItems[257349] = { decorID = 11451, model3D = 903885, soldBy = {81133}, source = "vendor", noxp = true } -- Naaru Crystal Icon
end

do -- 🏪 VENDOR NPC: 85427 (Maaria)
DVD.ActiveItems[245424] = { decorID = 931, model3D = 1062118, soldBy = {85427}, source = "vendor", noxp = true } -- Draenic Storage Chest
DVD.ActiveItems[251544] = { decorID = 8235, model3D = 875051, soldBy = {85427}, source = "vendor", noxp = true } -- Telredor Recliner
end

do -- 🏪 VENDOR NPC: 85932 (Vindicator Nuurem)
DVD.ActiveItems[245423] = { decorID = 927, model3D = 904942, soldBy = {85932}, source = "vendor" } -- Spherical Draenic Topiary
DVD.ActiveItems[251476] = { decorID = 8185, model3D = 874768, soldBy = {85932}, source = "vendor" } -- Embroidered Embaari Tent
DVD.ActiveItems[251479] = { decorID = 8188, model3D = 894509, soldBy = {85932}, source = "vendor" } -- Shadowmoon Greenhouse
DVD.ActiveItems[251481] = { decorID = 8190, model3D = 918042, soldBy = {85932}, source = "vendor" } -- Elodor Armory Rack
DVD.ActiveItems[251483] = { decorID = 8192, model3D = 942495, soldBy = {85932}, source = "vendor" } -- Draenethyst Lantern
DVD.ActiveItems[251484] = { decorID = 8193, model3D = 944222, soldBy = {85932}, source = "vendor", noxp = true } -- "Dawning Hope" Mosaic
DVD.ActiveItems[251493] = { decorID = 8194, model3D = 874865, soldBy = {85932}, source = "vendor" } -- Small Karabor Fountain
DVD.ActiveItems[251551] = { decorID = 8242, model3D = 6438667, soldBy = {85932}, source = "vendor" } -- Grand Draenethyst Lamp
end

do -- 🏪 VENDOR NPC: 85946 (Shadow-Sage Brakoss Alliance) 86037 (Ravenspeaker Skeega Horde)
DVD.ActiveItems[258743] = { decorID = 12203, model3D = 968980, soldBy = {85946, 86037}, source = "vendor", noxp = true } -- Arakkoan Alchemy Tools
DVD.ActiveItems[258746] = { decorID = 12206, model3D = 7277024, soldBy = {85946, 86037}, source = "vendor" } -- High Arakkoan Alchemist's Shelf
DVD.ActiveItems[258747] = { decorID = 12207, model3D = 7277025, soldBy = {85946, 86037}, source = "vendor" } -- High Arakkoan Shelf

end

do -- 🏪 VENDOR NPC: 85950 (Trader Caerel)
DVD.ActiveItems[251330] = { decorID = 8177, model3D = 916603, soldBy = {85950}, source = "vendor", noxp = true } -- Draenic Fencepost
end

do -- 🏪 VENDOR NPC: 86779 (Krixel Pinchwhistle)
DVD.ActiveItems[244321] = { decorID = 1413, model3D = 996210, soldBy = {86779}, source = "vendor" } -- Orcish Lumberjack's Stool
DVD.ActiveItems[244322] = { decorID = 1414, model3D = 996214, soldBy = {86779}, source = "vendor" } -- Frostwolf Banded Stool
DVD.ActiveItems[245444] = { decorID = 1354, model3D = 996155, soldBy = {86779}, source = "vendor" } -- Orcish Communal Stove
DVD.ActiveItems[245445] = { decorID = 1355, model3D = 996162, soldBy = {86779}, source = "vendor" } -- Frostwolf Axe-Dart Board
end

do -- 🏪 VENDOR NPC: 87015 (Kil'rip)
DVD.ActiveItems[245431] = { decorID = 1317, model3D = 879812, soldBy = {87015}, source = "vendor" } -- Draenor Cookpot
DVD.ActiveItems[245433] = { decorID = 1322, model3D = 1005490, soldBy = {87015}, source = "vendor" } -- Blackrock Strongbox
end

do -- 🏪 VENDOR NPC: 88220 (Peter Alliance) 87312 (Vora Strongarm Horde)
DVD.ActiveItems[239162] = { decorID = 751, model3D = 1002891, soldBy = {88220, 87312}, source = "vendor", noxp = true } -- Wooden Mug
end

do -- 🏪 VENDOR NPC: 93971 (Leyweaver Inondra)
DVD.ActiveItems[247912] = { decorID = 4026, model3D = 1361706, soldBy = {93971}, source = "vendor" } -- Large Traditional Shal'dorei Rug
DVD.ActiveItems[247919] = { decorID = 4033, model3D = 1378306, soldBy = {93971}, source = "vendor" } -- Traditional Shal'dorei Rug
end

do -- 🏪 VENDOR NPC: 108537 (Crafty Palu)
DVD.ActiveItems[258219] = { decorID = 11905, model3D = 1091544, soldBy = {108537}, source = "vendor" } -- Driftwood Barrel
end

do -- 🏪 VENDOR NPC: 109306 (Myria Glenbrook)
DVD.ActiveItems[245699] = { decorID = 1883, model3D = 1096766, soldBy = {109306}, source = "vendor", noxp = true } -- Kaldorei Stone Fencepost
end

do -- 🏪 VENDOR NPC: 112401 (Meridelle Lightspark)
DVD.ActiveItems[250302] = { decorID = 7606, model3D = 1321771, soldBy = {112401}, source = "vendor" } -- Netherlight Conclave Voidwell
DVD.ActiveItems[250303] = { decorID = 7607, model3D = 1321796, soldBy = {112401}, source = "vendor" } -- Conclave Pedestal
DVD.ActiveItems[250304] = { decorID = 7608, model3D = 1323033, soldBy = {112401}, source = "vendor" } -- Netherlight Lightwell
DVD.ActiveItems[250789] = { decorID = 7821, model3D = 7240005, soldBy = {112401}, source = "vendor" } -- Netherlight Conclave Banner
end

do -- 🏪 VENDOR NPC: 112634 (Hilseth Travelstride)
DVD.ActiveItems[238863] = { decorID = 679, model3D = 1240416, soldBy = {112634}, source = "vendor" } -- Kaldorei Desk
DVD.ActiveItems[245260] = { decorID = 1694, model3D = 1240419, soldBy = {112634}, source = "vendor" } -- Kaldorei Chef's Table
end

do -- 🏪 VENDOR NPC: 144129 (Plugger Spazzring)
DVD.ActiveItems[245291] = { decorID = 1120, model3D = 4993909, soldBy = {144129}, source = "vendor" } -- Replica Dark Iron Mole Machine
end

do -- 🏪 VENDOR NPC: 148923 (Captain Zen'taga)
DVD.ActiveItems[245482] = { decorID = 943, model3D = 2579334, soldBy = {148923}, source = "vendor" } -- Undercity Spiked Chest
end

do -- 🏪 VENDOR NPC: 148924 (Provisioner Mukra)
DVD.ActiveItems[241067] = { decorID = 949, model3D = 6431409, soldBy = {148924}, source = "vendor" } -- Large Forsaken Spiked Brazier
DVD.ActiveItems[245464] = { decorID = 839, model3D = 2351845, soldBy = {148924}, source = "vendor" } -- Inert Blight Canister
DVD.ActiveItems[245471] = { decorID = 939, model3D = 2493893, soldBy = {148924}, source = "vendor" } -- Blightfire Lantern
DVD.ActiveItems[245472] = { decorID = 940, model3D = 2493894, soldBy = {148924}, source = "vendor" } -- Blightfire Hanging Lantern
DVD.ActiveItems[245474] = { decorID = 932, model3D = 2341258, soldBy = {148924}, source = "vendor" } -- Forsaken War Planning Table
DVD.ActiveItems[245477] = { decorID = 938, model3D = 2481225, soldBy = {148924}, source = "vendor" } -- Small Forsaken War Tent
end

do -- 🏪 VENDOR NPC: 174710 (Chachi the Artiste)
DVD.ActiveItems[245501] = { decorID = 756, model3D = 3533100, soldBy = {174710}, source = "vendor" } -- Venthyr Tome of Unforgiven Sins
end

do -- 🏪 VENDOR NPC: 196637 (Tethalash)
DVD.ActiveItems[249545] = { decorID = 5556, model3D = 4215255, soldBy = {196637}, source = "vendor" } -- Preserver's Censer
DVD.ActiveItems[249547] = { decorID = 5558, model3D = 4248068, soldBy = {196637}, source = "vendor" } -- Evoker's Elegant Rug
DVD.ActiveItems[249548] = { decorID = 5559, model3D = 4317329, soldBy = {196637}, source = "vendor" } -- Augmenter's Opal Banner
DVD.ActiveItems[249824] = { decorID = 5689, model3D = 7209758, soldBy = {196637}, source = "vendor" } -- Devastator's Brazier
end

do -- 🏪 VENDOR NPC: 209192 (Provisioner Aristta)
DVD.ActiveItems[248117] = { decorID = 4173, model3D = 4298566, soldBy = {209192}, source = "vendor" } -- Studious Dracthyr's Tomes
end

do -- 🏪 VENDOR NPC: 210608 (Celestine of the Harvest)
DVD.ActiveItems[255673] = { decorID = 10888, model3D = 4756268, soldBy = {210608}, source = "vendor" } -- Moonclasp Satchel
end

do -- 🏪 VENDOR NPC: 216284 (Mythrin'dir)
DVD.ActiveItems[246091] = { decorID = 1989, model3D = 4871267, soldBy = {216284}, source = "vendor", noxp = true } -- Bel'ameth Crafter's Tent
DVD.ActiveItems[248759] = { decorID = 4561, model3D = 7152354, soldBy = {216284}, source = "vendor", noxp = true } -- Amirdrassil Stool
end

do -- 🏪 VENDOR NPC: 216285 (Ellandrieth)
DVD.ActiveItems[245625] = { decorID = 1834, model3D = 4690348, soldBy = {216285}, source = "vendor" } -- Bel'ameth Bench
DVD.ActiveItems[245704] = { decorID = 1888, model3D = 4690345, soldBy = {216285}, source = "vendor" } -- Bel'ameth Barrel
DVD.ActiveItems[246089] = { decorID = 1987, model3D = 4690346, soldBy = {216285}, source = "vendor" } -- Bel'ameth Wooden Table
DVD.ActiveItems[246100] = { decorID = 1990, model3D = 4196083, soldBy = {216285}, source = "vendor" } -- Small Bel'ameth Tent
end

do -- 🏪 VENDOR NPC: 216888 (Samantha Buckley) 211065 (Marie Allen)
DVD.ActiveItems[245515] = { decorID = 860, model3D = 322817, soldBy = {216888, 211065}, source = "vendor" } -- Gilnean Wooden Bed
DVD.ActiveItems[245516] = { decorID = 859, model3D = 7508748, soldBy = {216888, 211065}, source = "vendor" } -- Gilnean Bench
DVD.ActiveItems[245604] = { decorID = 1795, model3D = 6930896, soldBy = {216888, 211065}, source = "vendor" } -- Arched Rose Trellis
DVD.ActiveItems[245617] = { decorID = 1826, model3D = 304631, soldBy = {216888, 211065}, source = "vendor" } -- Gilnean Stocks
DVD.ActiveItems[258301] = { decorID = 11944, model3D = 305756, soldBy = {216888, 211065}, source = "vendor" } -- Gilnean Washing Line
end

do -- 🏪 VENDOR NPC: 223728 (Auditor Balwurz)
DVD.ActiveItems[245295] = { decorID = 760, model3D = 5346791, soldBy = {223728}, source = "vendor", noxp = true } -- Literature of Dornogal
DVD.ActiveItems[245296] = { decorID = 761, model3D = 5346792, soldBy = {223728}, source = "vendor", noxp = true } -- Literature of Taelloch
DVD.ActiveItems[245297] = { decorID = 762, model3D = 5346796, soldBy = {223728}, source = "vendor", noxp = true } -- Literature of Gundargaz
DVD.ActiveItems[245561] = { decorID = 1750, model3D = 6924253, soldBy = {223728}, source = "vendor", noxp = true } -- Ornate Ochre Window
end

do -- 🏪 VENDOR NPC: 226205 (Cendvin)
DVD.ActiveItems[246707] = { decorID = 2470, model3D = 5203781, soldBy = {226205}, source = "vendor" } -- Decorative Cinder Honeypot
end

do -- 🏪 VENDOR NPC: 226994 (Blair Bass)
DVD.ActiveItems[245309] = { decorID = 1277, model3D = 5793104, soldBy = {226994}, source = "vendor" } -- Rusty Patchwork Tub
end

do -- 🏪 VENDOR NPC: 235252 (Om'sirik)
DVD.ActiveItems[247751] = { decorID = 3891, model3D = 6009484, soldBy = {235252}, source = "vendor", noxp = true } -- Deactivated K'areshi Warp Cannon
DVD.ActiveItems[258306] = { decorID = 11948, model3D = 6118548, soldBy = {235252}, source = "vendor" } -- K'areshi Warp Platform
DVD.ActiveItems[258320] = { decorID = 11952, model3D = 7280689, soldBy = {235252}, source = "vendor", noxp = true } -- K'areshi Protectorate Portal
DVD.ActiveItems[258666] = { decorID = 12195, model3D = 7280639, soldBy = {235252}, source = "vendor" } -- Ethereal Pipe Segment
DVD.ActiveItems[258667] = { decorID = 12196, model3D = 7280677, soldBy = {235252}, source = "vendor" } -- Angled Ethereal Pipe Segment
DVD.ActiveItems[258668] = { decorID = 12197, model3D = 7280685, soldBy = {235252}, source = "vendor" } -- Long Ethereal Pipe Segment
DVD.ActiveItems[258669] = { decorID = 12198, model3D = 7280687, soldBy = {235252}, source = "vendor" } -- Corner Ethereal Pipe Segment
DVD.ActiveItems[258766] = { decorID = 12211, model3D = 7280678, soldBy = {235252}, source = "vendor" } -- Exposed Corner Ethereal Pipe Segment
DVD.ActiveItems[258767] = { decorID = 12212, model3D = 7280680, soldBy = {235252}, source = "vendor" } -- Exposed Long Ethereal Pipe Segment
DVD.ActiveItems[258835] = { decorID = 12217, model3D = 7280634, soldBy = {235252}, source = "vendor" } -- Exposed Intersecting Ethereal Pipe Segment
DVD.ActiveItems[258836] = { decorID = 12218, model3D = 7280686, soldBy = {235252}, source = "vendor" } -- Reinforced Corner Ethereal Pipe Segment
DVD.ActiveItems[258885] = { decorID = 12220, model3D = 7280676, soldBy = {235252}, source = "vendor" } -- Exposed Angled Ethereal Pipe Segment
end

do -- 🏪 VENDOR NPC: 235621 (Ando the Gat)
DVD.ActiveItems[239213] = { decorID = 828, model3D = 5929345, soldBy = {235621}, source = "vendor" } -- Well-Lit Incontinental Loveseat
end

do -- 🏪 VENDOR NPC: 239333 (Street Food Vendor)
DVD.ActiveItems[256328] = { decorID = 11128, model3D = 5793085, soldBy = {239333}, source = "vendor", noxp = true } -- Leftover Undermine Takeout
end

do -- 🏪 VENDOR NPC: 240407 (Naynar) 276362 Harati Representative
DVD.ActiveItems[246402] = { decorID = 2219, model3D = 6326907, soldBy = {240407, 276362}, source = "vendor" } -- Hollowed Harandar Gourds
DVD.ActiveItems[246408] = { decorID = 2225, model3D = 6326916, soldBy = {240407, 276362}, source = "vendor" } -- Haranir Herb Rack
DVD.ActiveItems[246959] = { decorID = 2588, model3D = 6225716, soldBy = {240407, 276362}, source = "vendor" } -- Sealed Fungal Jar
DVD.ActiveItems[249768] = { decorID = 5651, model3D = 6225714, soldBy = {240407, 276362}, source = "vendor" } -- Fungarian Barrel
DVD.ActiveItems[251980] = { decorID = 8916, model3D = 6225715, soldBy = {240407, 276362}, source = "vendor" } -- Fungarian Sack
DVD.ActiveItems[263019] = { decorID = 14808, model3D = 4732017, soldBy = {240407, 276362}, source = "vendor" } -- Haranir Pennant
DVD.ActiveItems[263039] = { decorID = 14825, model3D = 4905308, soldBy = {240407, 276362}, source = "vendor" } -- Harandar Flowering Lamp
DVD.ActiveItems[263194] = { decorID = 14965, model3D = 4927951, soldBy = {240407, 276362}, source = "vendor" } -- Harandar Glowvine Sconce
DVD.ActiveItems[263195] = { decorID = 14967, model3D = 5264290, soldBy = {240407, 276362}, source = "vendor" } -- Harandar Glowvine Lamppost
DVD.ActiveItems[264267] = { decorID = 15502, model3D = 6780543, soldBy = {240407, 276362}, source = "vendor" } -- Rutaani Birdfeeder
DVD.ActiveItems[264268] = { decorID = 15503, model3D = 6780544, soldBy = {240407, 276362}, source = "vendor" } -- Rutaani Birdbath
DVD.ActiveItems[264269] = { decorID = 15504, model3D = 6780545, soldBy = {240407, 276362}, source = "vendor" } -- Rutaani Bird Perch
end

do -- 🏪 VENDOR NPC: 241928 (Chel the Chip)
DVD.ActiveItems[256923] = { decorID = 11323, model3D = 6125162, soldBy = {241928}, source = "vendor" } -- Amani Crafter's Tool Rack
DVD.ActiveItems[264249] = { decorID = 15484, model3D = 6075572, soldBy = {241928}, source = "vendor" } -- Woodblock Stool
DVD.ActiveItems[264254] = { decorID = 15489, model3D = 6212413, soldBy = {241928}, source = "vendor" } -- Three-Tier Zul'Aman Shelf
DVD.ActiveItems[264655] = { decorID = 15851, model3D = 6706733, soldBy = {241928}, source = "vendor" } -- Amani Slate Bench
end

do -- 🏪 VENDOR NPC: 242398 (Naleidea Rivergleam)
DVD.ActiveItems[246779] = { decorID = 2503, model3D = 7079626, soldBy = {242398}, source = "vendor", noxp = true } -- Hanging Mana Brazier
DVD.ActiveItems[250770] = { decorID = 7780, model3D = 6190522, soldBy = {242398}, source = "vendor", noxp = true } -- Silvermoon Privacy Screen
DVD.ActiveItems[275857] = { decorID = 24765, model3D = 5947874, soldBy = {242398}, source =  "vendor"} -- Zul'Aman Creeping Pangoroot
DVD.ActiveItems[275853] = { decorID = 25296, model3D = 6684643, soldBy = {242398}, source =  "vendor"} -- Zul'Aman Burning Pinecone
end

do -- 🏪 VENDOR NPC: 242399 (Telemancer Astrandis Delivers Journey)
DVD.ActiveItems[263994] = { decorID = 15399, model3D = 5838194, soldBy = {242399}, noxp = true, source = "vendor"} -- Fungal Chest
DVD.ActiveItems[263995] = { decorID = 15400, model3D = 5869301, soldBy = {242399}, noxp = true, source = "vendor"} -- Delver's Bountiful Coffer
DVD.ActiveItems[263996] = { decorID = 15401, model3D = 5975175, soldBy = {242399}, noxp = true, source = "vendor"} -- Twilight Tabernacle
DVD.ActiveItems[264007] = { decorID = 15412, model3D = 6210898, soldBy = {242399}, noxp = true, source = "vendor"} -- Corewarden's Spoils
DVD.ActiveItems[264008] = { decorID = 15413, model3D = 6730919, soldBy = {242399}, noxp = true, source = "vendor"} -- Root-Wrapped Reliquary
DVD.ActiveItems[264170] = { decorID = 15455, model3D = 1349621, soldBy = {242399}, noxp = true, source = "vendor"} -- Ancient Kaldorei Coffer
DVD.ActiveItems[264175] = { decorID = 15460, model3D = 6195763, soldBy = {242399}, noxp = true, source = "vendor"} -- Amani Strongbox

DVD.ActiveItems[265033] = { decorID = 16316, model3D = 6163862, soldBy = {242399}, source =  "vendor"} -- Zul'Aman Brazier Post
DVD.ActiveItems[265386] = { decorID = 16808, model3D = 6153836, soldBy = {242399}, source =  "vendor"} -- Fortified Amani Awning
DVD.ActiveItems[267207] = { decorID = 18798, model3D = 6195758, soldBy = {242399}, source =  "vendor"} -- Amani Territorial Totem
DVD.ActiveItems[272360] = { decorID = 21951, model3D = 7277153, soldBy = {242399}, source =  "vendor"} -- Ula'tek Ritual Stone
end

do -- 🏪 VENDOR NPC: 246721 (Janey Forrest)
DVD.ActiveItems[252390] = { decorID = 9039, model3D = 1602481, soldBy = {246721}, source = "vendor" } -- Small Hull'n'Home Table
DVD.ActiveItems[252391] = { decorID = 9040, model3D = 1602482, soldBy = {246721}, source = "vendor" } -- Large Hull'n'Home Table
DVD.ActiveItems[252393] = { decorID = 9042, model3D = 1602484, soldBy = {246721}, source = "vendor" } -- Hull'n'Home Dresser
DVD.ActiveItems[252404] = { decorID = 9053, model3D = 1907403, soldBy = {246721}, source = "vendor" } -- Hull'n'Home Chair
DVD.ActiveItems[258765] = { decorID = 12210, model3D = 1668010, soldBy = {246721}, source = "vendor" } -- Hull'n'Home Window
end

do -- 🏪 VENDOR NPC: 248594 (Sundries Merchant)
DVD.ActiveItems[244654] = { decorID = 1444, model3D = 1361687, requirement = { type = "reputation", faction = "The Nightfallen", rank = 2 }, soldBy = {248594}, source = "vendor"}-- Small Purple Suramar Seat Cushion
DVD.ActiveItems[244676] = { decorID = 1464, model3D = 1361698, requirement = { type = "reputation", faction = "The Nightfallen", rank = 3 }, soldBy = {248594}, source = "vendor"}-- Teal Suramar Seat Cushion
DVD.ActiveItems[244677] = { decorID = 1465, model3D = 1361699, requirement = { type = "reputation", faction = "The Nightfallen", rank = 4 }, soldBy = {248594}, source = "vendor"} -- Purple Suramar Seat Cushion
DVD.ActiveItems[244678] = { decorID = 1466, model3D = 1390429, requirement = { type = "reputation", faction = "The Nightfallen", rank = 2 }, soldBy = {248594}, source = "vendor"}-- Small Red Suramar Seat Cushion
DVD.ActiveItems[246001] = { decorID = 1919, model3D = 1390430, requirement = { type = "reputation", faction = "The Nightfallen", rank = 3 }, soldBy = {248594}, source = "vendor"}-- Orange Suramar Seat Cushion
DVD.ActiveItems[246002] = { decorID = 1920, model3D = 1390431, requirement = { type = "reputation", faction = "The Nightfallen", rank = 4 }, soldBy = {248594}, source = "vendor"}-- Red Suramar Seat Cushion
end

do -- 🏪 VENDOR NPC: 251911 (Stacks Topskimmer) 231409 (Smaks Topskimmer)
DVD.ActiveItems[243312] = { decorID = 1258, model3D = 5689815, soldBy = {231409, 251911}, source = "vendor" } -- Undermine Rectangular Table
DVD.ActiveItems[245314] = { decorID = 1257, model3D = 5689813, soldBy = {231409, 251911}, source = "vendor" } -- Undermine Round Table
DVD.ActiveItems[245318] = { decorID = 1263, model3D = 5689825, soldBy = {231409, 251911}, source = "vendor" } -- Undermine Fence
DVD.ActiveItems[245319] = { decorID = 1262, model3D = 5689824, soldBy = {231409, 251911}, source = "vendor" } -- Undermine Fencepost
end

do -- 🏪 VENDOR NPC: 252312 (Second Chair Pawdo)
DVD.ActiveItems[245655] = { decorID = 1861, model3D = 1114215, soldBy = {252312, 216285}, source = "vendor", noxp = true } -- Filigree Moon Lamp
DVD.ActiveItems[246601] = { decorID = 2433, model3D = 1842737, soldBy = {252312}, source = "vendor", noxp = true } -- Bolt Chair
DVD.ActiveItems[247908] = { decorID = 4022, model3D = 1309258, soldBy = {252312}, source = "vendor", noxp = true } -- Nightborne Lantern
DVD.ActiveItems[253168] = { decorID = 9242, model3D = 5015161, soldBy = {252312, 50488}, source = "vendor", noxp = true } -- Earthen Storage Crate
DVD.ActiveItems[256168] = { decorID = 10962, model3D = 4075131, soldBy = {252312}, source = "vendor", noxp = true } -- Draconic Sconce
end

do -- 🏪 VENDOR NPC: 252316 (Delphine)
DVD.ActiveItems[252405] = { decorID = 9054, model3D = 1939942, soldBy = {252316}, source = "vendor" } -- Admiral's Low-Hanging Chandelier
end

do -- 🏪 VENDOR NPC: 252873 (Morta Gage)
DVD.ActiveItems[269316] = { decorID = 20679, model3D = 7696290, soldBy = {252873}, source = "vendor"} -- Bartender Bob's "No Weapons Allowed" Rack
end

do -- 🏪 VENDOR NPC: 252887 (Chert) 221390 (Waxmonger Squick)
DVD.ActiveItems[253162] = { decorID = 9236, model3D = 4860710, soldBy = {221390, 252887}, source = "vendor", noxp = true } -- Earthen Chain Wall Shelf
end

do -- 🏪 VENDOR NPC: 252915 (Corlen Hordralin)
DVD.ActiveItems[253602] = { decorID = 9479, model3D = 6033625, soldBy = {252915}, source = "vendor" } -- "Silvermoon in Summer" Painting
DVD.ActiveItems[253603] = { decorID = 9480, model3D = 6033626, soldBy = {252915}, source = "vendor" } -- "The Last Day of the Semester" Painting
DVD.ActiveItems[253604] = { decorID = 9481, model3D = 6033627, soldBy = {252915}, source = "vendor" } -- "A Bridge Over Calm Waters" Painting
DVD.ActiveItems[253605] = { decorID = 9482, model3D = 6880011, soldBy = {252915}, source = "vendor" } -- "Family Portrait" Painting
DVD.ActiveItems[253607] = { decorID = 9484, model3D = 6929059, soldBy = {252915}, source = "vendor" } -- "Eversong in Bloom" Painting
DVD.ActiveItems[253608] = { decorID = 9485, model3D = 6929060, soldBy = {252915}, source = "vendor" } -- "Nature's Strength" Painting
DVD.ActiveItems[253614] = { decorID = 9491, model3D = 7241253, soldBy = {252915}, source = "vendor" } -- "Brunch and a Book" Painting
DVD.ActiveItems[253615] = { decorID = 9492, model3D = 7241254, soldBy = {252915}, source = "vendor" } -- "Autumnal Eversong" Painting
DVD.ActiveItems[253616] = { decorID = 9493, model3D = 7241255, soldBy = {252915}, source = "vendor" } -- "Isolation" Painting
DVD.ActiveItems[253617] = { decorID = 9494, model3D = 7241256, soldBy = {252915}, source = "vendor" } -- "Reclamation" Painting
DVD.ActiveItems[253618] = { decorID = 9495, model3D = 7241257, soldBy = {252915}, source = "vendor" } -- "The Light Blooms" Painting
DVD.ActiveItems[253619] = { decorID = 9496, model3D = 7241258, soldBy = {252915}, source = "vendor"} -- "The Fallen Protectors" Painting
DVD.ActiveItems[253620] = { decorID = 9497, model3D = 7241259, soldBy = {252915}, source = "vendor" } -- "River's Protectors" Painting
end

do -- 🏪 VENDOR NPC: 252916 (Hesta Forlath)
DVD.ActiveItems[253606] = { decorID = 9483, model3D = 6929057, soldBy = {252916}, source = "vendor", noxp = true } -- "Brunch and a Book" Unframed Painting
DVD.ActiveItems[253609] = { decorID = 9486, model3D = 7241244, soldBy = {252916}, source = "vendor", noxp = true } -- "River's Protectors" Unframed Painting
DVD.ActiveItems[253610] = { decorID = 9487, model3D = 7241245, soldBy = {252916}, source = "vendor", noxp = true } -- "Isolation" Unframed Painting
DVD.ActiveItems[253611] = { decorID = 9488, model3D = 7241247, soldBy = {252916}, source = "vendor", noxp = true } -- "The Fallen Protectors" Unframed Painting
DVD.ActiveItems[253612] = { decorID = 9489, model3D = 7241248, soldBy = {252916}, source = "vendor", noxp = true } -- "Autumnal Eversong" Unframed Painting
DVD.ActiveItems[253613] = { decorID = 9490, model3D = 7241249, soldBy = {252916}, source = "vendor", noxp = true } -- "Reclamation" Unframed Painting
DVD.ActiveItems[253704] = { decorID = 9628, model3D = 6929058, soldBy = {252916}, source = "vendor", noxp = true } -- Fresh Canvas
DVD.ActiveItems[253705] = { decorID = 9629, model3D = 7241246, soldBy = {252916}, source = "vendor", noxp = true } -- "The Light Blooms" Unframed Painting
DVD.ActiveItems[244656] = { decorID = 1446, model3D = 4239029, soldBy = {252916}, source = "achievement", noxp = true } -- Silvermoon Painter's Cushion
end

do -- 🏪 VENDOR NPC: 253232 (Inge Brightview)
DVD.ActiveItems[246411] = { decorID = 2228, model3D = 197281, soldBy = {253232}, source = "vendor", noxp = true } -- Ironforge Bookcase
DVD.ActiveItems[246412] = { decorID = 2229, model3D = 197282, soldBy = {253232}, source = "vendor", noxp = true } -- Small Ironforge Bookcase
end

do -- 🏪 VENDOR NPC: 254944 (Tajaka Sawtusk)
DVD.ActiveItems[264480] = { decorID = 15744, model3D = 6212407, soldBy = {254944}, source = "vendor"} -- Greenvine Amani Tapestry
DVD.ActiveItems[264481] = { decorID = 15745, model3D = 6212408, soldBy = {254944}, source = "vendor"} -- Earthhide Amani Tapestry

end

do -- 🏪 VENDOR NPC: 255101 (Mynde)
DVD.ActiveItems[257393] = { decorID = 11483, model3D = 1318183, soldBy = {255101}, source = "vendor"} -- Suramar Stepping Stone
DVD.ActiveItems[257598] = { decorID = 11708, model3D = 7414263, soldBy = {255101}, source = "vendor" } -- Suramar Stepping Stone Set
end

do -- 🏪 VENDOR NPC: 256071 (Solelo) 256119 (Lonalo)
DVD.ActiveItems[239177] = { decorID = 766, model3D = 6717970, soldBy = {256071, 256119}, source = "vendor", noxp = true } -- Open Tome of Twilight Nihilism
DVD.ActiveItems[239179] = { decorID = 768, model3D = 6717974, soldBy = {256071, 256119}, source = "vendor" } -- Tome of Twilight Nihilism
DVD.ActiveItems[246845] = { decorID = 2511, model3D = 375548, soldBy = {256071, 256119}, source = "vendor" } -- Tome of Shadowforge Cunning
DVD.ActiveItems[246847] = { decorID = 2513, model3D = 916183, soldBy = {256071, 256119}, source = "vendor", noxp = true } -- Tome of Draenei Faith
DVD.ActiveItems[246848] = { decorID = 2514, model3D = 948845, soldBy = {256071, 256119}, source = "vendor" } -- Scribe's Working Notes
DVD.ActiveItems[246860] = { decorID = 2526, model3D = 2499912, soldBy = {256071, 256119}, source = "vendor" } -- Tome of Forsaken Resilience
end

do -- 🏪 VENDOR NPC: 259864 (Sathren Azuredawn)
DVD.ActiveItems[251911] = { decorID = 8874, model3D = 6051296, soldBy = {259864}, source = "vendor" } -- Eversong Dessert Platter
DVD.ActiveItems[264248] = { decorID = 15483, model3D = 6026041, soldBy = {259864}, source = "vendor", noxp = true } -- Sin'dorei Storage Jar
DVD.ActiveItems[253488] = { decorID = 1160, model3D = 6036096, soldBy = {259864}, source = "vendor", noxp = true  } -- Diamond Honor Stone
end

do -- 🏪 VENDOR NPC: 260180 (Depthdiver Tu'nakit)
DVD.ActiveItems[258535] = { decorID = 12140, model3D = 6212443, soldBy = {260180}, source = "vendor" } -- Simple Bone-Tied Charm
DVD.ActiveItems[258536] = { decorID = 12141, model3D = 6212444, soldBy = {260180}, source = "vendor" } -- Windmark Tribal Charm
DVD.ActiveItems[258537] = { decorID = 12142, model3D = 6212445, soldBy = {260180}, source = "vendor" } -- Amani Dreamer's Charm
DVD.ActiveItems[258538] = { decorID = 12143, model3D = 6212446, soldBy = {260180}, source = "vendor" } -- Barebone Rope Charm
DVD.ActiveItems[264251] = { decorID = 15486, model3D = 6125172, soldBy = {260180}, source = "vendor" } -- Depthdiver's Cooking Spit
DVD.ActiveItems[264252] = { decorID = 15487, model3D = 6195748, soldBy = {260180}, source = "vendor" } -- Zul'Aman Forest Hammock
end

do -- 🏪 VENDOR NPC: 262880  272751 (Skull of Er'inye)
DVD.ActiveItems[275628] = { decorID = 23871, model3D = 7277158, soldBy = {272751}, source =  "vendor"} -- Cauldron of Ula'tek
DVD.ActiveItems[269637] = { decorID = 21102, model3D = 7277157, soldBy = {272751}, source =  "vendor"} --Serpent-Caller Spike
DVD.ActiveItems[266169] = { decorID = 17799, model3D = 7277140, soldBy = {272751}, source =  "vendor"} --Soulcoiler Canopy
DVD.ActiveItems[279919] = { decorID = 24519, model3D = 1835148, soldBy = {272751}, source =  "vendor"} --Soulcoiler Jaw
DVD.ActiveItems[275578] = { decorID = 23881, model3D = 7354106, soldBy = {272751}, source =  "vendor"} --Soulcoiler Sconce
DVD.ActiveItems[279917] = { decorID = 24512, model3D = 1834576, soldBy = {272751}, source =  "vendor"} --Soulcoiler Skull
DVD.ActiveItems[253455] = { decorID = 1140, model3D = 6195752, soldBy = {272751}, source =  "vendor"} --Unearthed Sarcophagus Lid
DVD.ActiveItems[253473] = { decorID = 1150, model3D = 6195751, soldBy = {272751}, source =  "vendor"} --Unearthed Sarcophagus Base
DVD.ActiveItems[272362] = { decorID = 21953, model3D = 7355771, soldBy = {272751}, source =  "vendor"} --Venombound Ropes
DVD.ActiveItems[271850] = { decorID = 21832, model3D = 7277150, soldBy = {272751}, source =  "vendor"} --Venomous Tendril
DVD.ActiveItems[267378] = { decorID = 18901, model3D = 7277160, soldBy = {272751}, source =  "vendor"} --Venom Scholar's Focus
DVD.ActiveItems[271358] = { decorID = 21653, model3D = 7277182, soldBy = {272751}, source =  "vendor"} -- Clutch of Ula'tek
DVD.ActiveItems[271604] = { decorID = 21720, model3D = 7277175, soldBy = {272751}, source =  "vendor"} -- Egg of Ula'tek
DVD.ActiveItems[281573] = { decorID = 25137, model3D = 7277142, soldBy = {272751}, source =  "vendor"} -- Venomous Thread
DVD.ActiveItems[281620] = { decorID = 26204, model3D = 7277206, soldBy = {272751}, source =  "vendor"} -- Corrosive Cache
DVD.ActiveItems[280764] = { decorID = 25139, model3D = 7277198, soldBy = {272751}, source =  "vendor"} -- Venomous Defender's Barricade
DVD.ActiveItems[281577] = { decorID = 25138, model3D = 7701866, soldBy = {272751}, source =  "vendor"} -- Venomous Globule
end

do -- 🏪 VENDOR NPC: 270399 (Firetender Zab'ni)
DVD.ActiveItems[271851] = { decorID = 21833, model3D = 7277199, soldBy = {270399}, source =  "vendor"} -- Oozing Vilescar Barricade
DVD.ActiveItems[279452] = { decorID = 27041, model3D = 7498517, soldBy = {270399}, source =  "vendor"} -- "Summoning of Ula'tek" Mural
DVD.ActiveItems[279285] = { decorID = 26484, model3D = 1675098, soldBy = {270399}, source =  "vendor"} -- Lost Tortollan Scroll
DVD.ActiveItems[279292] = { decorID = 26377, model3D = 5933618, soldBy = {270399}, source =  "vendor"} -- Zul'Aman Pine Tree
DVD.ActiveItems[279508] = { decorID = 27042, model3D = 8117702, soldBy = {270399}, source =  "vendor"} -- "The Hunger Awakens" Mural
DVD.ActiveItems[280218] = { decorID = 26481, model3D = 1661561, soldBy = {270399}, source =  "vendor"} -- Tortollan Scholar Satchel
DVD.ActiveItems[271175] = { decorID = 21615, model3D = 7277161, soldBy = {270399}, source =  "vendor"} -- Venomjade Necklace = venomjade necklace treasure
DVD.ActiveItems[281580] = { decorID = 26375, model3D = 5789862, soldBy = {270399}, source =  "vendor"} -- Pungent Atal'Utek Shroom = stinking vessel treasure
DVD.ActiveItems[244345] = { decorID = 1428, model3D = 6870562, soldBy = {270399}, source =  "vendor"} -- Forgotten Amani Urn = forgotten treasure
DVD.ActiveItems[281582] = { decorID = 26376, model3D = 5857761, soldBy = {270399}, source =  "vendor"} -- Atal'Utek Ivy = crumbling urn treasure
DVD.ActiveItems[271176] = { decorID = 21616, model3D = 7277162, soldBy = {270399}, source =  "vendor"} -- Feathered Ula'tek Talisman
end

do--	🏪 VENDOR NPC: 274668 Curator IIlaris Bastion 
DVD.ActiveItems[284460] = { decorID = 27617, model3D = 7967425, soldBy = {274668}, source = "vendor" } -- Kyrian Waymarker Plaque
DVD.ActiveItems[284544] = { decorID = 28536, model3D = 3006764, soldBy = {274668}, source = "vendor" } -- Kyrian Waymarker
DVD.ActiveItems[284540] = { decorID = 28564, model3D = 3113679, soldBy = {274668}, source = "vendor" } -- Narrow Kyrian Drapes
DVD.ActiveItems[284532] = { decorID = 28553, model3D = 3046665, soldBy = {274668}, source = "vendor" } -- Radiant Elysian Water Lily
DVD.ActiveItems[284530] = { decorID = 28554, model3D = 3051188, soldBy = {274668}, source = "vendor" } -- Winged Elysian Spiralbloom
DVD.ActiveItems[284508] = { decorID = 28527, model3D = 2966063, soldBy = {274668}, source = "vendor" } -- Lush Elysian Lotus
DVD.ActiveItems[284524] = { decorID = 28529, model3D = 2976102, soldBy = {274668}, source = "vendor" } -- Elysian Bulbflower
DVD.ActiveItems[284520] = { decorID = 28560, model3D = 3059912, soldBy = {274668}, source = "vendor" } -- Hanging Elysian Skyvy
DVD.ActiveItems[284522] = { decorID = 28561, model3D = 3059918, soldBy = {274668}, source = "vendor" } -- Lush Elysian Bellflower Bush
DVD.ActiveItems[284518] = { decorID = 28528, model3D = 2976098, soldBy = {274668}, source = "vendor" } -- Windswept Elysian Shrub
DVD.ActiveItems[284516] = { decorID = 28526, model3D = 2962132, soldBy = {274668}, source = "vendor" } -- Windswept Elysian Skyplume
DVD.ActiveItems[284536] = { decorID = 28522, model3D = 2845730, soldBy = {274668}, source = "vendor" } -- Elysian Skyfrond
DVD.ActiveItems[284514] = { decorID = 28520, model3D = 2736110, soldBy = {274668}, source = "vendor" } -- Sparse Elysian Pondweed
DVD.ActiveItems[284534] = { decorID = 28516, model3D = 2575497, soldBy = {274668}, source = "vendor" } -- Windswept Elysian Grass
DVD.ActiveItems[284512] = { decorID = 28519, model3D = 2736104, soldBy = {274668}, source = "vendor" } -- Verdant Elysian Crownblossom
DVD.ActiveItems[284510] = { decorID = 28573, model3D = 3230280, soldBy = {274668}, source = "vendor" } -- Elysian Heart-Lotus
DVD.ActiveItems[284528] = { decorID = 28521, model3D = 2835147, soldBy = {274668}, source = "vendor" } -- Windswept Elysian Willow
DVD.ActiveItems[284526] = { decorID = 28523, model3D = 2921865, soldBy = {274668}, source = "vendor" } -- Lush Elysian Lily

end

do--	🏪 VENDOR NPC: 274668 Curator IIlaris Bastion 
DVD.ActiveItems[284542] = { decorID = 28571, model3D = 3220602, soldBy = {274668}, source = "quest", noxp = true } -- Kyrian Steward Effigy
end

do--	🏪 VENDOR NPC: 274668 Curator IIlaris and 160470 Adjutant Nikos
DVD.ActiveItems[284548] = { decorID = 28354, model3D = 3566528, soldBy = {274668, 160470}, source = "vendor" } -- Ceremonial Kyrian Standard
end

do--	🏪 VENDOR NPC: 112716 (Rasil Fireborne)
DVD.ActiveItems[284264] = { decorID = 22399, model3D = 1470706, soldBy = {112716}, source = "vendor" } -- "Gnoma Lisa" Painting

end

do--	🏪 VENDOR NPC: 242399 Telemancer Astrandis
DVD.ActiveItems[244349] = { decorID = 1432, model3D = 6904852, soldBy = {242399}, source = "vendor" } -- Ruined Amani Ritual Urn
DVD.ActiveItems[264486] = { decorID = 15750, model3D = 6797444, soldBy = {242399}, source = "vendor" } -- Brown Amani Tapestry
DVD.ActiveItems[284357] = { decorID = 27458, model3D = 7498516, soldBy = {242399}, source = "vendor" } -- Ancient Amani Mural
end

do--	🏪 VENDOR NPC: 242398 Naleidea Rivergleam
DVD.ActiveItems[284353] = { decorID = 29117, model3D = 6125170, soldBy = {242398}, source = "vendor" } -- Amani Open Fire Grill
DVD.ActiveItems[252043] = { decorID = 8991, model3D = 6212458, soldBy = {242398}, source = "vendor" } -- Amani Horn Beaker
DVD.ActiveItems[264485] = { decorID = 15749, model3D = 6797443, soldBy = {242398}, source = "vendor" } -- Green Amani Tapestry
DVD.ActiveItems[284355] = { decorID = 26385, model3D = 7515871, soldBy = {242398}, source = "vendor" } -- Amani Hex Candle
DVD.ActiveItems[284362] = { decorID = 23552, model3D = 7815515, soldBy = {242398}, source = "vendor" } -- Tusked Amani Canoe
DVD.ActiveItems[264719] = { decorID = 16096, model3D = 6195765, soldBy = {242398}, source = "vendor" } -- Worn Amani Oar
DVD.ActiveItems[244346] = { decorID = 1429, model3D = 6870563, soldBy = {242398}, source = "vendor" } -- Broken Amani Ritual Urn
DVD.ActiveItems[244348] = { decorID = 1431, model3D = 6904850, soldBy = {242398}, source = "vendor" } -- Cracked Amani Funerary Urn
end

do--	🏪 VENDOR NPC: 274690 Fenwir 
DVD.ActiveItems[284488] = { decorID = 28497, model3D = 1858291, soldBy = {274690}, source = "vendor" } -- Drustvar Leaf Patch
DVD.ActiveItems[284490] = { decorID = 28458, model3D = 1630453, soldBy = {274690}, source = "vendor" } -- Drustvar Leaf Clump
DVD.ActiveItems[284472] = { decorID = 28493, model3D = 1794799, soldBy = {274690}, source = "vendor" } -- Drustvar Shelfcap
DVD.ActiveItems[284470] = { decorID = 28485, model3D = 1693617, soldBy = {274690}, source = "vendor" } -- Withered Barrow-weed
DVD.ActiveItems[284462] = { decorID = 28499, model3D = 1863166, soldBy = {274690}, source = "vendor" } -- Arching Crimson Ivy
DVD.ActiveItems[284464] = { decorID = 28490, model3D = 1728708, soldBy = {274690}, source = "vendor" } -- Twisted Crimson Root
DVD.ActiveItems[284466] = { decorID = 28489, model3D = 1728706, soldBy = {274690}, source = "vendor" } -- Drustvar Glowcap Cluster
DVD.ActiveItems[284468] = { decorID = 28491, model3D = 1780106, soldBy = {274690}, source = "vendor" } -- Short Crimson Oak Stump
DVD.ActiveItems[284486] = { decorID = 28492, model3D = 1780604, soldBy = {274690}, source = "vendor" } -- Short Drustvar Oak Stump
DVD.ActiveItems[284474] = { decorID = 28494, model3D = 1795057, soldBy = {274690}, source = "vendor" } -- Snowbound Highroad Pine
DVD.ActiveItems[284476] = { decorID = 28487, model3D = 1720389, soldBy = {274690}, source = "vendor" } -- Lush Drustvar Witchfern
DVD.ActiveItems[284478] = { decorID = 28456, model3D = 1616781, soldBy = {274690}, source = "vendor" } -- Withered Crimson Oak
DVD.ActiveItems[284480] = { decorID = 28694, model3D = 1622532, soldBy = {274690}, source = "vendor" } -- Tall Crimson Oak
DVD.ActiveItems[284482] = { decorID = 28488, model3D = 1723796, soldBy = {274690}, source = "vendor" } -- Scarlet Drustvar Oak
DVD.ActiveItems[284484] = { decorID = 28486, model3D = 1699071, soldBy = {274690}, source = "vendor" } -- Scarlet Drustvar Thornwood
end

do--	🏪 VENDOR NPC: 127518 Adjutant Vortus argus
DVD.ActiveItems[282136] = { decorID = 28435, model3D = 1616777, soldBy = {127518}, source = "vendor" } -- Raw Argunite Supply
DVD.ActiveItems[282138] = { decorID = 28436, model3D = 1616778, soldBy = {127518}, source = "vendor" } -- Carved Argunite Supply
DVD.ActiveItems[282150] = { decorID = 28442, model3D = 1687823, soldBy = {127518}, source = "vendor" } -- Golden Argunite Crystal
DVD.ActiveItems[282152] = { decorID = 28443, model3D = 1687829, soldBy = {127518}, source = "vendor" } -- Celadon Argunite Crystal
DVD.ActiveItems[282154] = { decorID = 28444, model3D = 1687835, soldBy = {127518}, source = "vendor" } -- Amethyst Argunite Crystal
DVD.ActiveItems[282024] = { decorID = 28427, model3D = 1607322, soldBy = {127518}, source = "vendor" } -- Decorative Lightforged Holo-Screen
DVD.ActiveItems[282119] = { decorID = 28109, model3D = 1607368, soldBy = {127518}, source = "vendor" } -- Lightforged Holo-Shield
DVD.ActiveItems[282113] = { decorID = 28106, model3D = 1607336, soldBy = {127518}, source = "vendor" } -- Lightforged Holo-Tower
DVD.ActiveItems[282115] = { decorID = 28107, model3D = 1607345, soldBy = {127518}, source = "vendor" } -- Lightforged Holo-Barricade
DVD.ActiveItems[282117] = { decorID = 28108, model3D = 1607367, soldBy = {127518}, source = "vendor" } -- Lightforged Holo-Parapet
end

do--	🏪 VENDOR NPC: 127518 Adjutant Vortus argus
DVD.ActiveItems[282148] = { decorID = 28441, model3D = 1686555, soldBy = {127518}, source = "quest", noxp = true } -- Replica Crown of the Triumvirate
end

do--	🏪 VENDOR NPC: 175419 Lunelle Ardenweld
DVD.ActiveItems[283281] = { decorID = 28567, model3D = 3158899, soldBy = {175419}, source = "vendor" } -- Wildgrove Leaf Pile
DVD.ActiveItems[281670] = { decorID = 28542, model3D = 3036126, soldBy = {175419}, source = "vendor" } -- Anima-Infused Dreamcatcher
DVD.ActiveItems[283383] = { decorID = 28557, model3D = 3053190, soldBy = {175419}, source = "vendor" } -- Leaning Celestial Orchid
DVD.ActiveItems[283267] = { decorID = 28555, model3D = 3053180, soldBy = {175419}, source = "vendor" } -- Celestial Grovebush
DVD.ActiveItems[283379] = { decorID = 28551, model3D = 3045013, soldBy = {175419}, source = "vendor" } -- Hanging Wildgrove Ivy
DVD.ActiveItems[283339] = { decorID = 27614, model3D = 3486891, soldBy = {175419}, source = "vendor" } -- Starseed Sapling
DVD.ActiveItems[282714] = { decorID = 28540, model3D = 3036098, soldBy = {175419}, source = "vendor" } -- Fae Anima Wall Lantern
DVD.ActiveItems[283273] = { decorID = 28541, model3D = 3036113, soldBy = {175419}, source = "vendor" } -- Fae Moonbough Table
DVD.ActiveItems[283381] = { decorID = 28556, model3D = 3053186, soldBy = {175419}, source = "vendor" } -- Lush Celestial Moonbough
DVD.ActiveItems[282327] = { decorID = 28577, model3D = 3543723, soldBy = {175419}, source = "vendor" } -- Fae Animashroom
DVD.ActiveItems[283385] = { decorID = 28562, model3D = 3067212, soldBy = {175419}, source = "vendor" } -- Fae Animashroom Circle
DVD.ActiveItems[283285] = { decorID = 28550, model3D = 3045006, soldBy = {175419}, source = "vendor" } -- Lush Wildgrove Fern

end

do--	🏪 VENDOR NPC: 175419 Lunelle Ardenweld
DVD.ActiveItems[283341] = { decorID = 28537, model3D = 3024728, soldBy = {175419}, source = "quest", noxp = true } -- Dormant Wildseed
end

do--	🏪 VENDOR NPC: 274686 Verayn
DVD.ActiveItems[284554] = { decorID = 28568, model3D = 3187916, soldBy = {274686}, source = "vendor" } -- Confessor's Anima Jar
DVD.ActiveItems[284566] = { decorID = 28535, model3D = 2991928, soldBy = {274686}, source = "vendor" } -- Venthyr Fencepost
DVD.ActiveItems[284564] = { decorID = 28534, model3D = 2991927, soldBy = {274686}, source = "vendor" } -- Venthyr Fence
DVD.ActiveItems[284568] = { decorID = 27684, model3D = 3051536, soldBy = {274686}, source = "vendor" } -- Sinfall Dining Table
DVD.ActiveItems[284556] = { decorID = 28576, model3D = 3529582, soldBy = {274686}, source = "vendor" } -- Sinfall Arched Bookcase

end

do--	🏪 VENDOR NPC: 274062 Mumples 
DVD.ActiveItems[282681] = { decorID = 28525, model3D = 2958037, soldBy = {274062}, source = "vendor" } -- Brightburned Nathrian Clawbush
DVD.ActiveItems[282683] = { decorID = 28530, model3D = 2976104, soldBy = {274062}, source = "vendor" } -- Brightburned Nathrian Root
DVD.ActiveItems[282689] = { decorID = 28353, model3D = 3076363, soldBy = {274062}, source = "vendor" } -- Endmire Anima Blossom
DVD.ActiveItems[282687] = { decorID = 28558, model3D = 3057974, soldBy = {274062}, source = "vendor" } -- Endmire Sinsticker Bush
DVD.ActiveItems[282695] = { decorID = 27613, model3D = 2564960, soldBy = {274062}, source = "vendor" } -- Large Nathrian Bladebush
DVD.ActiveItems[282665] = { decorID = 28511, model3D = 2529727, soldBy = {274062}, source = "vendor" } -- Large Nathrian Briar Root
DVD.ActiveItems[282663] = { decorID = 28510, model3D = 2529716, soldBy = {274062}, source = "vendor" } -- Nathrian Forked Briar
DVD.ActiveItems[282691] = { decorID = 28517, model3D = 2576856, soldBy = {274062}, source = "vendor" } -- Nathrian Fungal Rotcap
DVD.ActiveItems[282669] = { decorID = 28513, model3D = 2563803, soldBy = {274062}, source = "vendor" } -- Nathrian Leafy Briar
DVD.ActiveItems[282661] = { decorID = 27612, model3D = 2529715, soldBy = {274062}, source = "vendor" } -- Nathrian Reaching Briar
DVD.ActiveItems[282697] = { decorID = 28524, model3D = 2932047, soldBy = {274062}, source = "vendor" } -- Nathrian Rubyroot Growth
DVD.ActiveItems[282679] = { decorID = 28514, model3D = 2565491, soldBy = {274062}, source = "vendor" } -- Nathrian Sinstain Bush
DVD.ActiveItems[282685] = { decorID = 28515, model3D = 2565498, soldBy = {274062}, source = "vendor" } -- Nathrian Sinstain Ivy Cluster
DVD.ActiveItems[282671] = { decorID = 28533, model3D = 2991609, soldBy = {274062}, source = "vendor" } -- Nathrian Thicket Hedge
DVD.ActiveItems[282693] = { decorID = 28552, model3D = 3045415, soldBy = {274062}, source = "vendor" } -- Pale Nathrian Rose
DVD.ActiveItems[282667] = { decorID = 28512, model3D = 2529729, soldBy = {274062}, source = "vendor" } -- Small Nathrian Briar Root
DVD.ActiveItems[282673] = { decorID = 28518, model3D = 2615788, soldBy = {274062}, source = "vendor" } -- Lonely Banewood Pine
DVD.ActiveItems[282677] = { decorID = 28509, model3D = 2490914, soldBy = {274062}, source = "vendor" } -- Nathrian Sinstain Oak
DVD.ActiveItems[282675] = { decorID = 28563, model3D = 3067304, soldBy = {274062}, source = "vendor" } -- Spherical Nathrian Topiary
end

do--	🏪 VENDOR NPC: 169524 Acquirer Ta'gosh
DVD.ActiveItems[284216] = { decorID = 28110, model3D = 3674847, soldBy = {169524}, source = "vendor" } -- Mysterious Imported Piranha
end

do--	🏪 VENDOR NPC: 274250 Botanist Taania 
DVD.ActiveItems[283234] = { decorID = 28319, model3D = 897156, soldBy = {274250}, source = "vendor" } -- Curved Karabor Hedge
DVD.ActiveItems[283236] = { decorID = 28320, model3D = 897158, soldBy = {274250}, source = "vendor" } -- Elaborate Karabor Hedge
DVD.ActiveItems[283242] = { decorID = 28323, model3D = 902336, soldBy = {274250}, source = "vendor" } -- Gloomshade Glowpod
DVD.ActiveItems[283232] = { decorID = 28318, model3D = 894516, soldBy = {274250}, source = "vendor" } -- Huddled Nightmarsh Blossom
DVD.ActiveItems[283238] = { decorID = 28321, model3D = 897160, soldBy = {274250}, source = "vendor" } -- Karabor Hedge
DVD.ActiveItems[283226] = { decorID = 27606, model3D = 893968, soldBy = {274250}, source = "vendor" } -- Mature Star Lily
DVD.ActiveItems[283222] = { decorID = 25324, model3D = 894399, soldBy = {274250}, source = "vendor" } -- Overgrown Valuun Shrub
DVD.ActiveItems[283240] = { decorID = 28322, model3D = 900281, soldBy = {274250}, source = "vendor" } -- Shadow Lily Bloom
DVD.ActiveItems[283220] = { decorID = 25323, model3D = 798115, soldBy = {274250}, source = "vendor" } -- Small Shadowmoon Shadebrush
DVD.ActiveItems[283224] = { decorID = 25325, model3D = 897834, soldBy = {274250}, source = "vendor" } -- Verdant Mire Scale-Leaf
DVD.ActiveItems[283228] = { decorID = 27683, model3D = 877186, soldBy = {274250}, source = "vendor" } -- Embaari Beech Tree
DVD.ActiveItems[283230] = { decorID = 28317, model3D = 797885, soldBy = {274250}, source = "vendor" } -- Pale Shadowmoon Willow
DVD.ActiveItems[283246] = { decorID = 28325, model3D = 925255, soldBy = {274250}, source = "vendor" } -- Verdant Shadowmoon Willow
DVD.ActiveItems[283248] = { decorID = 28629, model3D = 877196, soldBy = {274250}, source = "vendor" } -- Lunarfall Beech Tree
DVD.ActiveItems[283244] = { decorID = 28324, model3D = 903764, soldBy = {274250}, source = "vendor" } -- Karabor Beech Tree
end

do--	🏪 VENDOR NPC: 274291 Botanist Gril'ka 
DVD.ActiveItems[284126] = { decorID = 28336, model3D = 970239, soldBy = {274291}, source = "vendor" } -- Aborius Pod Plant
DVD.ActiveItems[284128] = { decorID = 28337, model3D = 971014, soldBy = {274291}, source = "vendor" } -- Gordawg Mossy Rock
DVD.ActiveItems[284134] = { decorID = 28693, model3D = 1036822, soldBy = {274291}, source = "vendor" } -- Incineratus Grass Patch
DVD.ActiveItems[284124] = { decorID = 28335, model3D = 970236, soldBy = {274291}, source = "vendor" } -- Kalandrios Lily
DVD.ActiveItems[284106] = { decorID = 28326, model3D = 940783, soldBy = {274291}, source = "vendor" } -- Nagrand Clover Cluster
DVD.ActiveItems[284130] = { decorID = 28338, model3D = 971433, soldBy = {274291}, source = "vendor" } -- Nagrand Heart Ivy
DVD.ActiveItems[284108] = { decorID = 28327, model3D = 940795, soldBy = {274291}, source = "vendor" } -- Nagrand Wild Wheat
DVD.ActiveItems[284118] = { decorID = 28332, model3D = 969775, soldBy = {274291}, source = "vendor" } -- Spiritwood Oak Stump
DVD.ActiveItems[284120] = { decorID = 28333, model3D = 969875, soldBy = {274291}, source = "vendor" } -- Sentinel Tree Root
DVD.ActiveItems[284110] = { decorID = 28328, model3D = 948111, soldBy = {274291}, source = "vendor" } -- Young Sentinel Tree
DVD.ActiveItems[284112] = { decorID = 28329, model3D = 948113, soldBy = {274291}, source = "vendor" } -- Highmaul Sentinel Tree
DVD.ActiveItems[284116] = { decorID = 28331, model3D = 968135, soldBy = {274291}, source = "vendor" } -- Mature Spiritwood Oak
DVD.ActiveItems[284132] = { decorID = 28450, model3D = 948119, soldBy = {274291}, source = "vendor" } -- Skysong Sentinel Tree
DVD.ActiveItems[284122] = { decorID = 28334, model3D = 969881, soldBy = {274291}, source = "vendor" } -- Stonecrag Sentinel Tree
DVD.ActiveItems[284114] = { decorID = 28330, model3D = 948121, soldBy = {274291}, source = "vendor" } -- Wandering Sentinel Tree

end

do--	🏪 VENDOR NPC: 274682 Collector Xorik 
DVD.ActiveItems[284492] = { decorID = 28544, model3D = 3036559, soldBy = {274682}, source = "vendor" } -- Open Bonewood Barrel
DVD.ActiveItems[284494] = { decorID = 28367, model3D = 3222232, soldBy = {274682}, source = "vendor" } -- Ossified Maldraxxi Spike
DVD.ActiveItems[284496] = { decorID = 28545, model3D = 3036566, soldBy = {274682}, source = "vendor" } -- Highback Bonewood Chair
DVD.ActiveItems[284502] = { decorID = 28548, model3D = 3040074, soldBy = {274682}, source = "vendor" } -- Maldraxxi Horned Beast Skull
end

do--	🏪 VENDOR NPC: 274682 Collector Xorik 
DVD.ActiveItems[284500] = { decorID = 28344, model3D = 3307174, soldBy = {274682}, source = "quest", noxp = true } -- Maldraxxi Shielding Lattice
end

do--	🏪 VENDOR NPC: 143244 Victor Esquivas 
DVD.ActiveItems[284384] = { decorID = 28495, model3D = 1852964, soldBy = {143244}, source = "vendor" } -- Boralus Swill Bottle
end

do--	🏪 VENDOR NPC: 143325 Jeni  
DVD.ActiveItems[283325] = { decorID = 28468, model3D = 1674744, soldBy = {143325}, source = "vendor" } -- Nomad's Worn Water Gourd
DVD.ActiveItems[283327] = { decorID = 28469, model3D = 1674745, soldBy = {143325}, source = "vendor" } -- Nomad's Water Gourd
DVD.ActiveItems[283287] = { decorID = 28467, model3D = 1674743, soldBy = {143325}, source = "vendor" } -- Nomad's Warped Water Gourd
DVD.ActiveItems[283307] = { decorID = 28473, model3D = 1674794, soldBy = {143325}, source = "vendor" } -- Nomad's Mortar and Pestle
DVD.ActiveItems[283309] = { decorID = 28474, model3D = 1674795, soldBy = {143325}, source = "vendor" } -- Nomad's Covered Serving Bowl
DVD.ActiveItems[283311] = { decorID = 28475, model3D = 1674796, soldBy = {143325}, source = "vendor" } -- Nomad's Serving Bowl
DVD.ActiveItems[283313] = { decorID = 28476, model3D = 1674797, soldBy = {143325}, source = "vendor" } -- Nomad's Stone Pitcher
DVD.ActiveItems[283331] = { decorID = 28477, model3D = 1674798, soldBy = {143325}, source = "vendor" } -- Nomad's Stone Urn
DVD.ActiveItems[283293] = { decorID = 28480, model3D = 1674801, soldBy = {143325}, source = "vendor" } -- Nomad's Serving Sundries
DVD.ActiveItems[283315] = { decorID = 28479, model3D = 1674800, soldBy = {143325}, source = "vendor" } -- Nomad's Bowl Set
DVD.ActiveItems[283333] = { decorID = 28478, model3D = 1674799, soldBy = {143325}, source = "vendor" } -- Nomad's Refreshment Set
DVD.ActiveItems[283337] = { decorID = 28483, model3D = 1675209, soldBy = {143325}, source = "vendor" } -- Black Vulpera Cushion
DVD.ActiveItems[283335] = { decorID = 28482, model3D = 1675208, soldBy = {143325}, source = "vendor" } -- Blue Vulpera Cushion
DVD.ActiveItems[283295] = { decorID = 28484, model3D = 1675210, soldBy = {143325}, source = "vendor" } -- Long Red Vulpera Cushion
DVD.ActiveItems[283329] = { decorID = 28470, model3D = 1674746, soldBy = {143325}, source = "vendor" } -- Nomad's Wooden Table

end

do--	🏪 VENDOR NPC: 143325 Jeni 
DVD.ActiveItems[283343] = { decorID = 27610, model3D = 1674721, soldBy = {143325}, source = "quest", noxp = true } -- Ornate Vulpera Caravan
DVD.ActiveItems[283269] = { decorID = 27982, model3D = 3154166, soldBy = {143325}, source = "quest", noxp = true} -- Vulpera War Banner
end

do-- 🏪 VENDOR NPC: 254944 (Tajaka Sawtusk)
DVD.ActiveItems[264718] = { decorID = 16095, model3D = 6195764, soldBy = {254944}, source = "quest" } -- Amani Fishing Canoe
DVD.ActiveItems[279067] = { decorID = 25308, model3D = 6935592, soldBy = {254944}, source = "quest" } -- Symbol of Halazzi, Loa of the Hunt
end

do-- 🏪 VENDOR NPC: 266188 (Estella Archtender)
DVD.ActiveItems[280050] = { decorID = 27216, model3D = 8123341, soldBy = {266188}, source = "quest" } -- Aqir Hunter's Trophy
end


end
-------------------------------------------
--Housing Vendors
--------------------------------------------
do --Housing Vendors

do -- 🏪 VENDOR NPC: 257321 (Fel'orei Moonstrider) 257303 (Den Nightshade)
DVD.ActiveItems[280625] = { decorID = 25765, model3D = 7967692, soldBy = {257321, 257303}, source = "vendor" } -- Framed Moonbrook Quilt
DVD.ActiveItems[280627] = { decorID = 25895, model3D = 7967693, soldBy = {257321, 257303}, source = "vendor" } -- Jansen Farm Floral Basket
DVD.ActiveItems[280637] = { decorID = 27045, model3D = 7967689, soldBy = {257321, 257303}, source = "vendor" } -- Torquewrench Tractor
DVD.ActiveItems[280639] = { decorID = 25896, model3D = 7967696, soldBy = {257321, 257303}, source = "vendor" } -- Saldean Autumnal Woven Rug
DVD.ActiveItems[280642] = { decorID = 26705, model3D = 7967699, soldBy = {257321, 257303}, source = "vendor" } -- Furlbrow Farm Pumpkin Trio
DVD.ActiveItems[280644] = { decorID = 26706, model3D = 7967700, soldBy = {257321, 257303}, source = "vendor" } -- Molsen Farm Corn Row
DVD.ActiveItems[280646] = { decorID = 26707, model3D = 7967701, soldBy = {257321, 257303}, source = "vendor" } -- Old Moonbrook Creeping Ivy
DVD.ActiveItems[280633] = { decorID = 26875, model3D = 7967691, soldBy = {257321, 257303}, source = "vendor" } -- Westfall Harvest Lamp
DVD.ActiveItems[280650] = { decorID = 26708, model3D = 7967702, soldBy = {257321, 257303}, source = "vendor" } -- Westfall Farmer's Shed
DVD.ActiveItems[280654] = { decorID = 26877, model3D = 8035585, soldBy = {257321, 257303}, source = "vendor" } -- Old Moonbrook Daylight Window
DVD.ActiveItems[282347] = { decorID = 27973, model3D = 8035586, soldBy = {257321, 257303}, source = "vendor" } -- Old Moonbrook Nighttime Window
DVD.ActiveItems[280635] = { decorID = 26940, model3D = 8117693, soldBy = {257321, 257303}, source = "vendor" } -- Maxwell Stables Saddle
DVD.ActiveItems[280631] = { decorID = 26704, model3D = 7967695, soldBy = {257321, 257303}, source = "vendor" } -- Demont Orchard Juicer
DVD.ActiveItems[280629] = { decorID = 26703, model3D = 7967690, soldBy = {257321, 257303}, source = "vendor" } -- Sentinel Hill Rocking Chair
DVD.ActiveItems[280652] = { decorID = 26876, model3D = 7967698, soldBy = {257321, 257303}, source = "vendor" } -- Sentinel Hill Picnic Table
end

do -- 🏪 VENDOR NPC: 255221 (Trevor Grenner Alliance) 255319 ("Yen" Malone Horde)
DVD.ActiveItems[248337] = { decorID = 4406, model3D = 7142957, soldBy = {255301, 255221, 255230}, source = "vendor", noxp = true } -- Round-Top Boulder
DVD.ActiveItems[248338] = { decorID = 4407, model3D = 7142958, soldBy = {255301, 255221, 255230}, source = "vendor", noxp = true } -- Flat Boulder
DVD.ActiveItems[248339] = { decorID = 4408, model3D = 7142959, soldBy = {255301, 255221, 255230}, source = "vendor", noxp = true } -- Hilltop Boulder
DVD.ActiveItems[266244] = { decorID = 17873, model3D = 7553110, soldBy = {255301, 255221, 255230}, source = "vendor", noxp = true } -- Granite Cobblestone Path Corner
DVD.ActiveItems[266245] = { decorID = 17874, model3D = 7553111, soldBy = {255301, 255221, 255230}, source = "vendor", noxp = true } -- Granite Cobblestone Path Arc
DVD.ActiveItems[266443] = { decorID = 17918, model3D = 7557398, soldBy = {255301, 255221, 255230}, source = "vendor", noxp = true } -- Granite Cobblestone Long Path
DVD.ActiveItems[266444] = { decorID = 17919, model3D = 7557399, soldBy = {255301, 255221, 255230}, source = "vendor", noxp = true } -- Granite Cobblestone Path
DVD.ActiveItems[245327] = { decorID = 772, model3D = 6717275, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Creeping Corner Ivy
DVD.ActiveItems[245328] = { decorID = 773, model3D = 6254055, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Small Boxwood Bush
DVD.ActiveItems[245329] = { decorID = 771, model3D = 6242990, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Small Poppy Cluster
DVD.ActiveItems[245369] = { decorID = 520, model3D = 6383338, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Gift of Gilneas
DVD.ActiveItems[245371] = { decorID = 521, model3D = 6383339, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Charming Laurel Tree
DVD.ActiveItems[245658] = { decorID = 1864, model3D = 6795024, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Elwynn Cobblestone Round
DVD.ActiveItems[245659] = { decorID = 1865, model3D = 6795025, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Elwynn Cobblestone
DVD.ActiveItems[245660] = { decorID = 1866, model3D = 6795026, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Elwynn Cobblestone Pair
DVD.ActiveItems[245661] = { decorID = 1867, model3D = 6795027, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Elwynn Cobblestone Cluster
DVD.ActiveItems[248635] = { decorID = 4461, model3D = 6382414, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Elwynn Whitebrush
DVD.ActiveItems[248639] = { decorID = 4465, model3D = 6717236, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Gloomrose
DVD.ActiveItems[248640] = { decorID = 4466, model3D = 6717239, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Duskberry Bush
DVD.ActiveItems[248641] = { decorID = 4467, model3D = 6717242, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Duskwood Shadebrush
DVD.ActiveItems[248642] = { decorID = 4468, model3D = 6717278, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Creeping Lattice Ivy
DVD.ActiveItems[248643] = { decorID = 4469, model3D = 6717284, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Duskwood Sycamore Shrub
DVD.ActiveItems[248644] = { decorID = 4470, model3D = 6736324, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Spiritbloom Flower
DVD.ActiveItems[248645] = { decorID = 4471, model3D = 6799055, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Pink Gilnean Rose
DVD.ActiveItems[248646] = { decorID = 4472, model3D = 6799058, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Silvermoon Sunrise Bush
DVD.ActiveItems[248647] = { decorID = 4473, model3D = 6799070, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Founder's Point Blooming Grass Patch
DVD.ActiveItems[248648] = { decorID = 4474, model3D = 6799089, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Autumn Leaf Pile
DVD.ActiveItems[248649] = { decorID = 4475, model3D = 6799093, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Young Chestnut Tree
DVD.ActiveItems[248802] = { decorID = 4822, model3D = 6225391, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Elwynn Grass Patch
DVD.ActiveItems[248803] = { decorID = 4823, model3D = 6225392, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Elwynn Grass Spread
DVD.ActiveItems[248811] = { decorID = 4845, model3D = 7154457, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Elwynn Small Grass Patch
DVD.ActiveItems[255644] = { decorID = 10855, model3D = 6656155, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Elwynn Apple Tree
DVD.ActiveItems[255646] = { decorID = 10856, model3D = 6656156, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Founder's Point Apple Tree
DVD.ActiveItems[258658] = { decorID = 12189, model3D = 6799102, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Elwynn Autumn Apple Tree
DVD.ActiveItems[258659] = { decorID = 12190, model3D = 6799103, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Founder's Point Autumn Apple Tree
DVD.ActiveItems[266239] = { decorID = 17868, model3D = 7552289, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Outer Banks Large Garden Cluster
DVD.ActiveItems[266240] = { decorID = 17869, model3D = 7552290, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Founder's Point Large Garden Cluster
DVD.ActiveItems[266241] = { decorID = 17870, model3D = 7552291, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Brumewood Hollow Large Garden Cluster
DVD.ActiveItems[266242] = { decorID = 17871, model3D = 7552292, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Gilded Oaks Large Garden Cluster
DVD.ActiveItems[266243] = { decorID = 17872, model3D = 7552293, soldBy = {255319, 255221}, source = "vendor", noxp = true } -- Stoneveil Ridge Large Garden Cluster
DVD.ActiveItems[245298] = { decorID = 582, model3D = 4684656, soldBy = {255221, 255319}, source = "vendor", noxp = true } -- Wild Violet Bellflowers
DVD.ActiveItems[245299] = { decorID = 584, model3D = 4684657, soldBy = {255221, 255319}, source = "vendor", noxp = true } -- Reaching Violet Bellflowers
DVD.ActiveItems[245300] = { decorID = 586, model3D = 4684658, soldBy = {255221, 255319}, source = "vendor", noxp = true } -- Arched Violet Bellflowers
end

do -- 🏪 VENDOR NPC: 255278 (Gronthul 83) 255222 ("High Tides" Ren Alliance 84)
DVD.ActiveItems[244533] = { decorID = 1437, model3D = 6379085, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Iron Chain Chandelier
DVD.ActiveItems[244534] = { decorID = 1438, model3D = 6379088, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Iron-Reinforced Door
DVD.ActiveItems[244661] = { decorID = 1451, model3D = 6379081, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Tied-Left Leather Curtains
DVD.ActiveItems[244662] = { decorID = 1452, model3D = 6379082, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Closed Leather Curtains
DVD.ActiveItems[244663] = { decorID = 1453, model3D = 6379083, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Leather Valance
DVD.ActiveItems[245264] = { decorID = 1698, model3D = 6379077, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Round Stitched Cushion
DVD.ActiveItems[245265] = { decorID = 1699, model3D = 6379078, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Stitched Pillow Roll
DVD.ActiveItems[245266] = { decorID = 1700, model3D = 6379084, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Iron-Studded Wooden Window
DVD.ActiveItems[245398] = { decorID = 81, model3D = 6033664, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Tusked Fireplace
DVD.ActiveItems[245532] = { decorID = 1723, model3D = 6379057, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Orgrimmar Chair
DVD.ActiveItems[245545] = { decorID = 1736, model3D = 6379068, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Orgrimmar Nightstand
DVD.ActiveItems[245555] = { decorID = 1744, model3D = 6379056, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Orgrimmar Tusked Bed
DVD.ActiveItems[245680] = { decorID = 1879, model3D = 6379065, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Orgrimmar Bureaucrat's Desk
DVD.ActiveItems[246036] = { decorID = 1977, model3D = 6379058, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- High-Backed Orgrimmar Chair
DVD.ActiveItems[246037] = { decorID = 1978, model3D = 6379073, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Iron-Reinforced Wooden Rack
DVD.ActiveItems[246038] = { decorID = 1979, model3D = 6389812, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Stitched Leather Rug
DVD.ActiveItems[246223] = { decorID = 2092, model3D = 6379061, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Cozy Hide-Covered Bench
DVD.ActiveItems[246224] = { decorID = 2093, model3D = 6379070, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Large Orgrimmar Bookcase
DVD.ActiveItems[246225] = { decorID = 2094, model3D = 6389811, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Small Leather Rug
DVD.ActiveItems[246259] = { decorID = 2114, model3D = 7000948, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Orgrimmar Beam Platform
DVD.ActiveItems[246260] = { decorID = 2115, model3D = 7000949, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Orgrimmar Round Platform
DVD.ActiveItems[246261] = { decorID = 2116, model3D = 7000950, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Orgrimmar Large Platform
DVD.ActiveItems[246262] = { decorID = 2117, model3D = 7000951, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Orgrimmar Small Platform
DVD.ActiveItems[246263] = { decorID = 2118, model3D = 7000952, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Orgrimmar Angled Platform
DVD.ActiveItems[246587] = { decorID = 2384, model3D = 6379071, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Short Orgrimmar Bookcase
DVD.ActiveItems[246607] = { decorID = 2439, model3D = 6379063, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Durable Hex Table
DVD.ActiveItems[246608] = { decorID = 2440, model3D = 6379064, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Long Leather-Clad Table
DVD.ActiveItems[246609] = { decorID = 2441, model3D = 6379067, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Orgrimmar Open Dresser
DVD.ActiveItems[246610] = { decorID = 2442, model3D = 6379074, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Razorwind Standing Mirror
DVD.ActiveItems[246613] = { decorID = 2445, model3D = 6435865, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Long Durable Table
DVD.ActiveItems[246614] = { decorID = 2446, model3D = 7009610, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Razorwind Bar Table
DVD.ActiveItems[246687] = { decorID = 2454, model3D = 6379086, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Tusked Candleholder
DVD.ActiveItems[246869] = { decorID = 2535, model3D = 6379090, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Razorwind Wall Mirror
DVD.ActiveItems[246879] = { decorID = 2545, model3D = 7048161, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Tusked Hanging Sconce
DVD.ActiveItems[247221] = { decorID = 2592, model3D = 6379089, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Small Orgrimmar Chair
DVD.ActiveItems[248246] = { decorID = 4386, model3D = 7080290, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Razorwind Storage Table
DVD.ActiveItems[250093] = { decorID = 5853, model3D = 7080314, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Tusked Weapon Rack
DVD.ActiveItems[250094] = { decorID = 5854, model3D = 7134790, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Empty Orgrimmar Bathtub
DVD.ActiveItems[250913] = { decorID = 7836, model3D = 7080308, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Small Razorwind Bar Table
DVD.ActiveItems[250920] = { decorID = 7842, model3D = 7048159, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Horned Hanging Sconce
DVD.ActiveItems[251639] = { decorID = 8771, model3D = 7053550, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Hide-Covered Bench
DVD.ActiveItems[251973] = { decorID = 8907, model3D = 6379072, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Hide-Covered Wall Shelf
DVD.ActiveItems[251974] = { decorID = 8910, model3D = 7048164, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Tusked Chandelier
DVD.ActiveItems[251975] = { decorID = 8911, model3D = 7048166, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Tusked Sconce
DVD.ActiveItems[251976] = { decorID = 8912, model3D = 7080303, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Wolf Pelt Rug
DVD.ActiveItems[252657] = { decorID = 9143, model3D = 7312624, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Tied-Right Leather Curtains
DVD.ActiveItems[254316] = { decorID = 10324, model3D = 7080287, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Small Orgrimmar Tusked Bed
DVD.ActiveItems[254560] = { decorID = 10367, model3D = 7135879, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Small Razorwind Square Table
DVD.ActiveItems[256050] = { decorID = 10952, model3D = 7302332, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Razorwind Shores Front Door
DVD.ActiveItems[257389] = { decorID = 11480, model3D = 7080315, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Iron-Reinforced Wooden Window
DVD.ActiveItems[258148] = { decorID = 11874, model3D = 7080286, soldBy = {255278, 255222}, source = "vendor", noxp = true } -- Orgrimmar Bathtub
DVD.ActiveItems[267088] = { decorID = 18620, model3D = 7048170, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Iron Candlelight Lantern
DVD.ActiveItems[250691] = { decorID = 7688, model3D = 6794470, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Tusked Leather Tapestry
DVD.ActiveItems[250692] = { decorID = 7689, model3D = 6794471, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Razorwind Banner Pelt
DVD.ActiveItems[254395] = { decorID = 10334, model3D = 6938191, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Razorwind Smith's Hammer
DVD.ActiveItems[254396] = { decorID = 10335, model3D = 6938192, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Razorwind Miner's Pickaxe
DVD.ActiveItems[254397] = { decorID = 10336, model3D = 6938193, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Razorwind Woodworker's Hand Saw
DVD.ActiveItems[254398] = { decorID = 10337, model3D = 6938194, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Razorwind Crafter's Chisel
DVD.ActiveItems[254399] = { decorID = 10338, model3D = 6938195, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Razorwind Peon's Shovel
DVD.ActiveItems[254678] = { decorID = 10381, model3D = 6938190, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Razorwind Logger's Axe
DVD.ActiveItems[255706] = { decorID = 10890, model3D = 6938171, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Razorwind Iron Chandelier
DVD.ActiveItems[255707] = { decorID = 10891, model3D = 7375399, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Low-Hanging Razorwind Iron Chandelier
DVD.ActiveItems[256329] = { decorID = 11129, model3D = 6938187, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Razorwind Standing Tusk
DVD.ActiveItems[258664] = { decorID = 12193, model3D = 6938200, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Tusk-Adorned Stitched Rug
DVD.ActiveItems[258665] = { decorID = 12194, model3D = 6938201, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Small Stitched Rug
DVD.ActiveItems[259464] = { decorID = 12453, model3D = 6938189, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Rolled Razorwind Leathers
DVD.ActiveItems[259465] = { decorID = 12454, model3D = 6938202, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Low-Hanging Razorwind Ropes
DVD.ActiveItems[259466] = { decorID = 12455, model3D = 6938203, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Knotted Hanging Razorwind Ropes
DVD.ActiveItems[259467] = { decorID = 12456, model3D = 6938204, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Tusked Hanging Razorwind Ropes
DVD.ActiveItems[259468] = { decorID = 12457, model3D = 6938205, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Plain Hanging Razorwind Ropes
DVD.ActiveItems[259469] = { decorID = 12458, model3D = 6938206, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Adorned Hanging Razorwind Ropes
DVD.ActiveItems[259470] = { decorID = 12459, model3D = 6938207, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Lightly Adorned Hanging Razorwind Ropes
DVD.ActiveItems[265924] = { decorID = 17609, model3D = 7550546, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- High-Mounted Razorwind Bowl Chandelier
DVD.ActiveItems[265925] = { decorID = 17610, model3D = 7550547, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Razorwind Bowl Chandelier
DVD.ActiveItems[265926] = { decorID = 17611, model3D = 7550548, soldBy = {255222, 255278}, source = "vendor", noxp = true } -- Low-Hanging Razorwind Bowl Chandelier
end

do -- 🏪 VENDOR NPC: 255297 (Shon'ja) 255228 (Len Splinthoof Alliance)
DVD.ActiveItems[244532] = { decorID = 1436, model3D = 6379059, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Rugged Stool
DVD.ActiveItems[244535] = { decorID = 1439, model3D = 6435780, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Tusked Gazebo
DVD.ActiveItems[245533] = { decorID = 1724, model3D = 6379087, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Rugged Brazier
DVD.ActiveItems[245546] = { decorID = 1737, model3D = 6379069, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Durable Wooden Chest
DVD.ActiveItems[246217] = { decorID = 2087, model3D = 6379060, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Short Orgrimmar Bench
DVD.ActiveItems[246218] = { decorID = 2088, model3D = 6379079, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Iron-Reinforced Crate
DVD.ActiveItems[246220] = { decorID = 2090, model3D = 6435783, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Leather-Banded Wooden Bench
DVD.ActiveItems[246241] = { decorID = 2098, model3D = 6379080, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Spiky Banded Barrel
DVD.ActiveItems[246611] = { decorID = 2443, model3D = 6435782, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Fountain
DVD.ActiveItems[246612] = { decorID = 2444, model3D = 6435784, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Logger's Picnic Table
DVD.ActiveItems[246615] = { decorID = 2447, model3D = 7009611, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Open Spiky Banded Barrel
DVD.ActiveItems[246616] = { decorID = 2448, model3D = 7009612, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Open Iron-Reinforced Crate
DVD.ActiveItems[246868] = { decorID = 2534, model3D = 6379062, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Wide Hide-Covered Bench
DVD.ActiveItems[246880] = { decorID = 2546, model3D = 7080284, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Horned Banded Barrel
DVD.ActiveItems[246881] = { decorID = 2547, model3D = 7080285, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Open Horned Banded Barrel
DVD.ActiveItems[246882] = { decorID = 2548, model3D = 7080288, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Long Orgrimmar Bench
DVD.ActiveItems[246883] = { decorID = 2549, model3D = 7080295, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Crude Banded Crate
DVD.ActiveItems[246884] = { decorID = 2550, model3D = 7080296, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Open Crude Banded Crate
DVD.ActiveItems[249550] = { decorID = 5561, model3D = 7109341, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Wind Rider Roost
DVD.ActiveItems[251545] = { decorID = 8236, model3D = 7048168, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Cooking Grill
DVD.ActiveItems[251637] = { decorID = 8769, model3D = 6435773, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Tusked Weapon Stand
DVD.ActiveItems[251638] = { decorID = 8770, model3D = 7009609, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Jagged Orgrimmar Trellis
DVD.ActiveItems[254893] = { decorID = 10791, model3D = 7080298, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Large Razorwind Gazebo
DVD.ActiveItems[255708] = { decorID = 10892, model3D = 7080310, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Small Jagged Orgrimmar Trellis
DVD.ActiveItems[256357] = { decorID = 11139, model3D = 7080292, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Porch Chair
DVD.ActiveItems[257099] = { decorID = 11437, model3D = 7080313, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Covered Well
DVD.ActiveItems[267083] = { decorID = 18618, model3D = 7080289, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Campfire Grill
DVD.ActiveItems[263031] = { decorID = 14817, model3D = 6938188, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Twisted Rope Coil
DVD.ActiveItems[251012] = { decorID = 7872, model3D = 6938182, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Painted Wood Scrap Pile
DVD.ActiveItems[251011] = { decorID = 7871, model3D = 6938181, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Painted Wood Scraps
DVD.ActiveItems[263582] = { decorID = 15262, model3D = 6938186, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Roofer's Shingle Pile
DVD.ActiveItems[263581] = { decorID = 15261, model3D = 6938185, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Roofer's Shingle
DVD.ActiveItems[253019] = { decorID = 9177, model3D = 6794472, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Banded Planter
DVD.ActiveItems[252008] = { decorID = 8978, model3D = 6794474, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Wheelbarrow
DVD.ActiveItems[258663] = { decorID = 12192, model3D = 6938173, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind River Paddle
DVD.ActiveItems[255709] = { decorID = 10893, model3D = 6938172, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Shores Canoe
DVD.ActiveItems[258300] = { decorID = 11943, model3D = 7266541, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Sparse Razorwind Fisher's Rack
DVD.ActiveItems[258307] = { decorID = 11949, model3D = 6938178, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Fisher's Rack
DVD.ActiveItems[263032] = { decorID = 14818, model3D = 6938208, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Fishing Net
DVD.ActiveItems[263584] = { decorID = 15264, model3D = 6938217, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Construction Crane
DVD.ActiveItems[260488] = { decorID = 14348, model3D = 6938198, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Small Razorwind Farmer's Hay Pile
DVD.ActiveItems[260487] = { decorID = 14347, model3D = 6938197, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Razorwind Farmer's Hay Pile
DVD.ActiveItems[260486] = { decorID = 14346, model3D = 6938196, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Large Razorwind Farmer's Hay Pile
DVD.ActiveItems[263583] = { decorID = 15263, model3D = 6938199, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Tiny Clump of Hay
DVD.ActiveItems[267616] = { decorID = 19159, model3D = 7583302, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Loose Wisps of Hay
DVD.ActiveItems[268028] = { decorID = 19217, model3D = 7583305, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Trampled Wisps of Hay
DVD.ActiveItems[268027] = { decorID = 19216, model3D = 7583304, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Windblown Wisps of Hay
DVD.ActiveItems[268026] = { decorID = 19215, model3D = 7583303, soldBy = {255297, 255228}, source = "vendor", noxp = true } -- Scattered Wisps of Hay
end

do -- 🏪 VENDOR NPC: 255299 (Lefton Farrer 14) 255218 (Argan Hammerfist)
DVD.ActiveItems[241623] = { decorID = 990, model3D = 6435037, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Elegant Elven Barrel
DVD.ActiveItems[243088] = { decorID = 1155, model3D = 6435831, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Standing Ornate Weapon Rack
DVD.ActiveItems[244118] = { decorID = 1350, model3D = 6435836, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Rectangular Elegant Table
DVD.ActiveItems[244169] = { decorID = 1356, model3D = 6435023, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Elegant Almond Table
DVD.ActiveItems[244780] = { decorID = 1486, model3D = 6435022, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Circular Elven Table
DVD.ActiveItems[244782] = { decorID = 1488, model3D = 6435041, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Elven Floral Window
DVD.ActiveItems[247502] = { decorID = 3827, model3D = 6855760, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Elven Woodvine Trellis
DVD.ActiveItems[248658] = { decorID = 4484, model3D = 6435036, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Elven Wood Crate
DVD.ActiveItems[253437] = { decorID = 986, model3D = 6435019, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Elegant Covered Bench
DVD.ActiveItems[253439] = { decorID = 991, model3D = 6711382, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Elegant Carved Bench
DVD.ActiveItems[253495] = { decorID = 1165, model3D = 6435835, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Grand Elven Bench
DVD.ActiveItems[257691] = { decorID = 11720, model3D = 6712073, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Open Elegant Elven Barrel
DVD.ActiveItems[257692] = { decorID = 11721, model3D = 7412674, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Elegant Curved Table
DVD.ActiveItems[267202] = { decorID = 18793, model3D = 7552514, soldBy = {255299, 255218}, source = "vendor", noxp = true } -- Elegant Elven Water Well
end

do -- 🏪 VENDOR NPC: 255301 (Botanist Boh'an 32) 255230 ("Yen" Malone)
DVD.ActiveItems[248625] = { decorID = 4451, model3D = 5917522, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Razorwind Succulent Palm
DVD.ActiveItems[248626] = { decorID = 4452, model3D = 5930373, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Razorwind Fighting Cactus
DVD.ActiveItems[248627] = { decorID = 4453, model3D = 5975189, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Razorwind Tumbleweed
DVD.ActiveItems[248628] = { decorID = 4454, model3D = 6009471, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Razorwind Palm Tree
DVD.ActiveItems[248629] = { decorID = 4455, model3D = 6043927, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Nagrand Blueberry Bush
DVD.ActiveItems[248630] = { decorID = 4456, model3D = 6043931, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Barrens Hosta Bush
DVD.ActiveItems[248631] = { decorID = 4457, model3D = 6043949, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Azsharan Firespear Tree
DVD.ActiveItems[248632] = { decorID = 4458, model3D = 6067030, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Hardy Razorwind Grass Patch
DVD.ActiveItems[248633] = { decorID = 4459, model3D = 6135282, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Flowering Durotar Cactus
DVD.ActiveItems[248634] = { decorID = 4460, model3D = 6363040, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Razorwind Acacia Tree
DVD.ActiveItems[248636] = { decorID = 4462, model3D = 6695766, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Razorwind Gobtree
DVD.ActiveItems[248637] = { decorID = 4463, model3D = 6711665, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Sunset Aster Flowers
DVD.ActiveItems[248638] = { decorID = 4464, model3D = 6711668, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Pink Razorwind Paintbrush
DVD.ActiveItems[248650] = { decorID = 4476, model3D = 6933428, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Razorwind Flamebrush
DVD.ActiveItems[257359] = { decorID = 11461, model3D = 7291386, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Slate Cobblestone Pair
DVD.ActiveItems[257388] = { decorID = 11479, model3D = 7291384, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Slate Cobblestone
DVD.ActiveItems[257390] = { decorID = 11481, model3D = 7296327, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Slate Cobblestone Path
DVD.ActiveItems[257392] = { decorID = 11482, model3D = 7291385, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Slate Cobblestone Trio
DVD.ActiveItems[260701] = { decorID = 14382, model3D = 6024875, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Red Razorwind Paintbrush
DVD.ActiveItems[260702] = { decorID = 14383, model3D = 6067033, soldBy = {255301, 255230}, source = "vendor", noxp = true } -- Dry Razorwind Grass Patch
DVD.ActiveItems[266234] = { decorID = 17863, model3D = 7552284, soldBy = {255230, 255301}, source = "vendor", noxp = true } -- Saltfang Shoals Large Garden Cluster
DVD.ActiveItems[266235] = { decorID = 17864, model3D = 7552285, soldBy = {255230, 255301}, source = "vendor", noxp = true } -- Razorwind Cactus Large Garden Cluster
DVD.ActiveItems[266236] = { decorID = 17865, model3D = 7552286, soldBy = {255230, 255301}, source = "vendor", noxp = true } -- Razorwind Blooms Large Garden Cluster
DVD.ActiveItems[266237] = { decorID = 17866, model3D = 7552287, soldBy = {255230, 255301}, source = "vendor", noxp = true } -- Runetotem's Bounty Large Garden Cluster
DVD.ActiveItems[266238] = { decorID = 17867, model3D = 7552288, soldBy = {255230, 255301}, source = "vendor", noxp = true } -- Cragthorn Highlands Large Garden Cluster
end

do -- 🏪 VENDOR NPC: 255325 ("High Tides" Ren Horde) 255203 (Xiao Dan)
DVD.ActiveItems[235633] = { decorID = 498, model3D = 6375820, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Circular Woolen Rug
DVD.ActiveItems[239075] = { decorID = 726, model3D = 6712076, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Wrought Iron Chandelier
DVD.ActiveItems[242255] = { decorID = 1044, model3D = 6390440, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Stormwind Hall Rug
DVD.ActiveItems[244530] = { decorID = 1434, model3D = 6390438, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Sturdy Wall Rack
DVD.ActiveItems[244531] = { decorID = 1435, model3D = 6390441, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Sturdy Fireplace
DVD.ActiveItems[244664] = { decorID = 1454, model3D = 6390445, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Tied-Open Folk Curtains
DVD.ActiveItems[244665] = { decorID = 1455, model3D = 6390446, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Closed Folk Curtains
DVD.ActiveItems[244666] = { decorID = 1456, model3D = 6390447, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Durable Folk Valance
DVD.ActiveItems[245267] = { decorID = 1701, model3D = 6390442, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Charming Seat Cushion
DVD.ActiveItems[245268] = { decorID = 1702, model3D = 6435011, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Checkered Charming Seat Cushion
DVD.ActiveItems[245334] = { decorID = 1123, model3D = 6390444, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Wicker Basket
DVD.ActiveItems[245335] = { decorID = 1244, model3D = 6712067, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Empty Wicker Basket
DVD.ActiveItems[245352] = { decorID = 483, model3D = 6324626, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Sturdy Wooden Coffin
DVD.ActiveItems[245353] = { decorID = 484, model3D = 6324627, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Open Wooden Coffin
DVD.ActiveItems[245354] = { decorID = 478, model3D = 6319980, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Wooden Coffin Lid
DVD.ActiveItems[245355] = { decorID = 378, model3D = 6008934, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Sturdy Wooden Interior Door
DVD.ActiveItems[245356] = { decorID = 389, model3D = 6008945, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Goldshire Window
DVD.ActiveItems[245358] = { decorID = 379, model3D = 6008935, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Small Fruit Platter
DVD.ActiveItems[245383] = { decorID = 388, model3D = 6008944, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- "Sunrise Canyon" Painting
DVD.ActiveItems[245384] = { decorID = 374, model3D = 6008929, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Sturdy Wooden Shelf
DVD.ActiveItems[245547] = { decorID = 1738, model3D = 6390431, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Wide Charming Couch
DVD.ActiveItems[245548] = { decorID = 1739, model3D = 6390435, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Iron-Reinforced Cupboard
DVD.ActiveItems[245556] = { decorID = 1745, model3D = 6390439, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Iron-Reinforced Standing Mirror
DVD.ActiveItems[246101] = { decorID = 1991, model3D = 6390428, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Small Wooden Stool
DVD.ActiveItems[246243] = { decorID = 2099, model3D = 7000933, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Stormwind Beam Platform
DVD.ActiveItems[246245] = { decorID = 2100, model3D = 7000934, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Stormwind Round Platform
DVD.ActiveItems[246246] = { decorID = 2101, model3D = 7000935, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Stormwind Large Platform
DVD.ActiveItems[246247] = { decorID = 2102, model3D = 7000936, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Stormwind Small Platform
DVD.ActiveItems[246248] = { decorID = 2103, model3D = 7000937, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Stormwind Angled Platform
DVD.ActiveItems[246502] = { decorID = 2342, model3D = 6390430, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Charming Couch
DVD.ActiveItems[252417] = { decorID = 9064, model3D = 7291553, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Plush Cushioned Chair
DVD.ActiveItems[252659] = { decorID = 9144, model3D = 7302333, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Founder's Point Front Door
DVD.ActiveItems[253589] = { decorID = 9471, model3D = 7151263, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Short Wooden Cabinet
DVD.ActiveItems[253592] = { decorID = 9473, model3D = 7151265, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Sturdy Wooden Washbasin
DVD.ActiveItems[253593] = { decorID = 9474, model3D = 7151266, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Sturdy Wooden Bathtub
DVD.ActiveItems[258670] = { decorID = 12199, model3D = 7387380, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Empty Wooden Bathtub
DVD.ActiveItems[235675] = { decorID = 377, model3D = 6008933, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Three-Candle Wrought Iron Chandelier
DVD.ActiveItems[235677] = { decorID = 383, model3D = 6008939, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Wrought Iron Floor Lamp
DVD.ActiveItems[245375] = { decorID = 373, model3D = 6008928, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Sturdy Wooden Bookcase
DVD.ActiveItems[245376] = { decorID = 390, model3D = 6046867, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Tall Sturdy Wooden Bookcase
DVD.ActiveItems[246103] = { decorID = 1993, model3D = 6390436, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Small Wooden Nightstand
DVD.ActiveItems[245336] = { decorID = 495, model3D = 6373411, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Sturdy Wooden Bed
DVD.ActiveItems[245370] = { decorID = 1083, model3D = 6840500, soldBy = {255325, 255203}, source = "vendor", noxp = true } -- Secretive Bookcase Wall
DVD.ActiveItems[244778] = { decorID = 1482, model3D = 1591071, soldBy = {255222, 255325}, source = "vendor", noxp = true } -- Sethraliss Priest's Pillow
DVD.ActiveItems[246934] = { decorID = 2578, model3D = 6794411, soldBy = {255203, 255325}, source = "vendor", noxp = true } -- Small Covered Wooden Table
DVD.ActiveItems[246935] = { decorID = 2579, model3D = 6794413, soldBy = {255203, 255325}, source = "vendor", noxp = true } -- Small Sturdy Wooden Table
DVD.ActiveItems[250092] = { decorID = 5851, model3D = 6794418, soldBy = {255203, 255325}, source = "vendor", noxp = true } -- Small Wooden Footstool
DVD.ActiveItems[252037] = { decorID = 8985, model3D = 6794412, soldBy = {255203, 255325}, source = "vendor", noxp = true } -- Covered Wooden Desk
DVD.ActiveItems[252038] = { decorID = 8986, model3D = 6794414, soldBy = {255203, 255325}, source = "vendor", noxp = true } -- Sturdy Wooden Desk
DVD.ActiveItems[258570] = { decorID = 12174, model3D = 7338171, soldBy = {255203, 255325}, source = "vendor", noxp = true } -- Refined Wooden Bed
DVD.ActiveItems[262962] = { decorID = 14807, model3D = 7338173, soldBy = {255203, 255325}, source = "vendor", noxp = true } -- Carved Wooden Chair
DVD.ActiveItems[266233] = { decorID = 17862, model3D = 7205469, soldBy = {255203, 255325}, source = "vendor", noxp = true } -- Short Hanging Tavern Lantern
DVD.ActiveItems[266249] = { decorID = 17879, model3D = 7205470, soldBy = {255203, 255325}, source = "vendor", noxp = true } -- Hanging Tavern Lantern
DVD.ActiveItems[266250] = { decorID = 17880, model3D = 7205471, soldBy = {255203, 255325}, source = "vendor", noxp = true } -- Long Hanging Tavern Lantern
DVD.ActiveItems[268029] = { decorID = 19218, model3D = 7583306, soldBy = {255203, 255325}, source = "vendor", noxp = true } -- Mounted Founder's Point Lantern
DVD.ActiveItems[268030] = { decorID = 19219, model3D = 7583307, soldBy = {255203, 255325}, source = "vendor", noxp = true } -- Mounted Tavern Lantern
DVD.ActiveItems[272359] = { decorID = 21950, model3D = 7798088, soldBy = {255203, 255325}, source = "vendor", noxp = true } -- Square Woolen Rug
DVD.ActiveItems[246106] = { decorID = 1996, model3D = 6390548, soldBy = {255326, 255325, 255203, 255213}, source = "vendor", noxp = true } -- Wooden Chamberstick
end

do -- 🏪 VENDOR NPC: 255326 ("Len" Splinthoof) 255213 (Faarden the Builder)
DVD.ActiveItems[235523] = { decorID = 494, model3D = 6372825, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Sturdy Wooden Chair
DVD.ActiveItems[242951] = { decorID = 1122, model3D = 6390429, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Sturdy Wooden Bench
DVD.ActiveItems[243334] = { decorID = 1280, model3D = 6390437, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Reinforced Wooden Chest
DVD.ActiveItems[244667] = { decorID = 1457, model3D = 6390452, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Restful Wooden Bench
DVD.ActiveItems[245357] = { decorID = 482, model3D = 6324625, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Gryphon Roost
DVD.ActiveItems[245359] = { decorID = 488, model3D = 6324637, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Large Stonework Fountain
DVD.ActiveItems[245360] = { decorID = 487, model3D = 6324635, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Small Stonework Fountain
DVD.ActiveItems[245365] = { decorID = 479, model3D = 6324619, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Empty Stormwind Market Stand
DVD.ActiveItems[245366] = { decorID = 480, model3D = 6324620, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Stormwind Bean Seller's Stand
DVD.ActiveItems[245367] = { decorID = 770, model3D = 6324621, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Stormwind Produce Seller's Stand
DVD.ActiveItems[245368] = { decorID = 481, model3D = 6324622, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Stormwind Spice Merchant's Stand
DVD.ActiveItems[245372] = { decorID = 496, model3D = 6373543, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Covered Wooden Table
DVD.ActiveItems[245374] = { decorID = 497, model3D = 6373544, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Sturdy Wooden Table
DVD.ActiveItems[245377] = { decorID = 485, model3D = 6324628, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Open-Air Sturdy Tent
DVD.ActiveItems[245378] = { decorID = 486, model3D = 6324629, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Sturdy Sheltering Tent
DVD.ActiveItems[245379] = { decorID = 489, model3D = 6324639, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Sturdy Roofed Wagon
DVD.ActiveItems[245380] = { decorID = 490, model3D = 6324640, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Sturdy Open Wagon
DVD.ActiveItems[245382] = { decorID = 491, model3D = 6324641, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Sturdy Covered Wagon
DVD.ActiveItems[245385] = { decorID = 492, model3D = 6324642, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Well-Built Well
DVD.ActiveItems[245386] = { decorID = 493, model3D = 6324643, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Sturdy Wooden Wheelbarrow
DVD.ActiveItems[245551] = { decorID = 1742, model3D = 6390433, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Worker's Wooden Desk
DVD.ActiveItems[245656] = { decorID = 1862, model3D = 6390449, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Wooden Gazebo
DVD.ActiveItems[245657] = { decorID = 1863, model3D = 6390451, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Stonework Fountain
DVD.ActiveItems[245662] = { decorID = 1878, model3D = 6390434, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Carved Wooden Bar Table
DVD.ActiveItems[246102] = { decorID = 1992, model3D = 6390432, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Large Covered Wooden Table
DVD.ActiveItems[246104] = { decorID = 1994, model3D = 6390443, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Carved Wooden Crate
DVD.ActiveItems[246105] = { decorID = 1995, model3D = 6390448, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Sturdy Weapon Rack
DVD.ActiveItems[246107] = { decorID = 1997, model3D = 6435012, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Large Sturdy Wooden Table
DVD.ActiveItems[246109] = { decorID = 1999, model3D = 6712066, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Open Carved Wooden Crate
DVD.ActiveItems[246219] = { decorID = 2089, model3D = 6390453, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Weather-Treated Wooden Table
DVD.ActiveItems[246588] = { decorID = 2385, model3D = 6996568, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Sturdy Wooden Trellis
DVD.ActiveItems[246742] = { decorID = 2496, model3D = 6390427, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Tall Sturdy Wooden Chair
DVD.ActiveItems[253590] = { decorID = 9472, model3D = 7151264, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Coal-Fired Stovetop
DVD.ActiveItems[263025] = { decorID = 14814, model3D = 7487232, soldBy = {255326, 255213}, source = "vendor", noxp = true } -- Sturdy Wine Press
DVD.ActiveItems[246803] = { decorID = 2506, model3D = 6794415, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Arched Wooden Bench
DVD.ActiveItems[246870] = { decorID = 2536, model3D = 6794407, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Farmer's Water Trough
DVD.ActiveItems[246872] = { decorID = 2538, model3D = 6794416, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Carved Stone Bench
DVD.ActiveItems[246874] = { decorID = 2540, model3D = 6794419, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Sturdy Brazier
DVD.ActiveItems[246875] = { decorID = 2541, model3D = 6794422, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Founder's Point Street Light
DVD.ActiveItems[246876] = { decorID = 2542, model3D = 6794423, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Founder's Point Lamppost
DVD.ActiveItems[246877] = { decorID = 2543, model3D = 6918564, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Sturdy Feeding Trough
DVD.ActiveItems[248400] = { decorID = 4422, model3D = 6794424, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Founder's Point Signpost
DVD.ActiveItems[249822] = { decorID = 5687, model3D = 6794425, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Founder's Point Street Sign
DVD.ActiveItems[249823] = { decorID = 5688, model3D = 7139687, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Founder's Point Navigation Sign
DVD.ActiveItems[250095] = { decorID = 5855, model3D = 7139667, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Runed Stone Placard
DVD.ActiveItems[250249] = { decorID = 7582, model3D = 7233300, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Founder's Point Gravestone
DVD.ActiveItems[250250] = { decorID = 7583, model3D = 7233301, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Small Founder's Point Gravestone
DVD.ActiveItems[250251] = { decorID = 7584, model3D = 7233302, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Tall Founder's Point Gravestone
DVD.ActiveItems[250252] = { decorID = 7585, model3D = 7233303, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Large Founder's Point Gravestone
DVD.ActiveItems[252004] = { decorID = 8974, model3D = 6794409, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Wooden Planter Pot
DVD.ActiveItems[252005] = { decorID = 8975, model3D = 6794410, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Wooden Planter Row
DVD.ActiveItems[252006] = { decorID = 8976, model3D = 6794426, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Founder's Point Fence
DVD.ActiveItems[252007] = { decorID = 8977, model3D = 6794427, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Long Founder's Point Fence
DVD.ActiveItems[252407] = { decorID = 9056, model3D = 6794420, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Founder's Point Framed Torch
DVD.ActiveItems[252408] = { decorID = 9057, model3D = 6794428, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Long Old Founder's Point Fence
DVD.ActiveItems[252409] = { decorID = 9058, model3D = 6794429, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Old Founder's Point Fence
DVD.ActiveItems[252410] = { decorID = 9059, model3D = 6794430, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Founder's Point Fencepost
DVD.ActiveItems[252412] = { decorID = 9060, model3D = 6794431, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Old Founder's Point Fencepost
DVD.ActiveItems[252414] = { decorID = 9062, model3D = 6933770, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Broken Founder's Point Fence
DVD.ActiveItems[252416] = { decorID = 9063, model3D = 6933771, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Old Broken Founder's Point Fence
DVD.ActiveItems[253018] = { decorID = 9176, model3D = 6794421, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Founder's Point Standing Torch
DVD.ActiveItems[253707] = { decorID = 9630, model3D = 7338178, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Open Sturdy Wooden Crate
DVD.ActiveItems[258565] = { decorID = 12169, model3D = 6930900, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Reinforced Wooden Barrel
DVD.ActiveItems[258566] = { decorID = 12170, model3D = 6930901, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Empty Reinforced Wooden Barrel
DVD.ActiveItems[258818] = { decorID = 12214, model3D = 7338174, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Padded Wooden Bench
DVD.ActiveItems[258819] = { decorID = 12215, model3D = 7338177, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Sturdy Wooden Crate
DVD.ActiveItems[246871] = { decorID = 2537, model3D = 6794408, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Hay-Filled Sturdy Feeding Trough
DVD.ActiveItems[267084] = { decorID = 18619, model3D = 7550626, soldBy = {255213, 255326}, source = "vendor", noxp = true } -- Founder's Point Hay Bale
end

do -- 🏪 VENDOR NPC: 256750 (Klasa 5) 240465 (Lonomia 5)
DVD.ActiveItems[245400] = { decorID = 721, model3D = 6709919, soldBy = {256750, 240465}, source = "vendor", noxp = true } -- Ceiling Cobweb
DVD.ActiveItems[245401] = { decorID = 722, model3D = 6709920, soldBy = {256750, 240465}, source = "vendor", noxp = true } -- Tented Cobweb
DVD.ActiveItems[245402] = { decorID = 723, model3D = 6709924, soldBy = {256750, 240465}, source = "vendor", noxp = true } -- Small Dangling Cobweb
DVD.ActiveItems[245403] = { decorID = 724, model3D = 6709925, soldBy = {256750, 240465}, source = "vendor", noxp = true } -- Large Dangling Cobweb
DVD.ActiveItems[245404] = { decorID = 725, model3D = 6709926, soldBy = {256750, 240465}, source = "vendor", noxp = true } -- Pillar Cobweb
end

do -- 🏪 VENDOR NPC: 255216 (Balen Starfinder) 255298 (Jehzar Starfall 51)
DVD.ActiveItems[246250] = { decorID = 2105, model3D = 7000939, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Silvermoon Large Platform
DVD.ActiveItems[243495] = { decorID = 1329, model3D = 6435020, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Padded Divan
DVD.ActiveItems[241618] = { decorID = 985, model3D = 6435018, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Padded Footstool
DVD.ActiveItems[246255] = { decorID = 2110, model3D = 7000944, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Bel'ameth Large Platform
DVD.ActiveItems[241620] = { decorID = 987, model3D = 6435025, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Wooden Dresser
DVD.ActiveItems[241621] = { decorID = 988, model3D = 6435026, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Small Elegant End Table
DVD.ActiveItems[241622] = { decorID = 989, model3D = 6435030, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Ornate Weapon Rack
DVD.ActiveItems[243242] = { decorID = 1245, model3D = 6435032, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Circular Elven Floor Rug
DVD.ActiveItems[243243] = { decorID = 1246, model3D = 6435033, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Rectangular Elven Floor Rug
DVD.ActiveItems[235994] = { decorID = 80, model3D = 6033663, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Ornate Stonework Fireplace
DVD.ActiveItems[241617] = { decorID = 984, model3D = 6435017, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Padded Chair
DVD.ActiveItems[244781] = { decorID = 1487, model3D = 6435039, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Wall Drape
DVD.ActiveItems[246249] = { decorID = 2104, model3D = 7000938, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Silvermoon Beam Platform
DVD.ActiveItems[246251] = { decorID = 2106, model3D = 7000940, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Silvermoon Small Platform
DVD.ActiveItems[246252] = { decorID = 2107, model3D = 7000941, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Silvermoon Angled Platform
DVD.ActiveItems[246253] = { decorID = 2108, model3D = 7000942, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Silvermoon Round Platform
DVD.ActiveItems[246254] = { decorID = 2109, model3D = 7000943, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Bel'ameth Beam Platform
DVD.ActiveItems[246256] = { decorID = 2111, model3D = 7000945, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Bel'ameth Small Platform
DVD.ActiveItems[246257] = { decorID = 2112, model3D = 7000946, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Bel'ameth Angled Platform
DVD.ActiveItems[246258] = { decorID = 2113, model3D = 7000947, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Bel'ameth Round Platform
DVD.ActiveItems[246431] = { decorID = 2254, model3D = 6435038, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Tied Curtain
DVD.ActiveItems[246691] = { decorID = 2458, model3D = 6435040, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Grand Elven Wall Curtain
DVD.ActiveItems[246711] = { decorID = 2474, model3D = 6435034, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Pillow Roll
DVD.ActiveItems[246961] = { decorID = 2590, model3D = 6435035, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Seat Cushion
DVD.ActiveItems[247501] = { decorID = 3826, model3D = 6435840, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Carved Door
DVD.ActiveItems[248760] = { decorID = 4562, model3D = 6435029, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Lovely Elven Shelf
DVD.ActiveItems[249558] = { decorID = 5563, model3D = 6435031, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elven Standing Mirror
DVD.ActiveItems[251981] = { decorID = 8917, model3D = 6435837, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Elven Chandelier
DVD.ActiveItems[251982] = { decorID = 8918, model3D = 6435839, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Gilded Silvermoon Candelabra
DVD.ActiveItems[253180] = { decorID = 9254, model3D = 6435015, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Elven Canopy Bed
DVD.ActiveItems[253181] = { decorID = 9255, model3D = 6435027, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Gemmed Elven Chest
DVD.ActiveItems[253441] = { decorID = 994, model3D = 6783465, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Grand Elven Bookcase
DVD.ActiveItems[253479] = { decorID = 1153, model3D = 6435016, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Small Elegant Padded Chair
DVD.ActiveItems[253490] = { decorID = 1162, model3D = 6435024, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Elven Desk
DVD.ActiveItems[253493] = { decorID = 1163, model3D = 6435028, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Carved Elven Bookcase
DVD.ActiveItems[255650] = { decorID = 10860, model3D = 6435838, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Table Lamp
DVD.ActiveItems[257690] = { decorID = 11719, model3D = 6435021, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Padded Chaise
DVD.ActiveItems[264169] = { decorID = 15454, model3D = 7506135, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Homestone Doormat
DVD.ActiveItems[264352] = { decorID = 15598, model3D = 7506479, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Elven Bathtub
DVD.ActiveItems[264353] = { decorID = 15599, model3D = 7506480, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Empty Elegant Elven Bathtub
DVD.ActiveItems[265653] = { decorID = 17358, model3D = 7506481, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Storage Table
DVD.ActiveItems[265654] = { decorID = 17359, model3D = 7506482, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Elegant Elven Washbasin
DVD.ActiveItems[267075] = { decorID = 18614, model3D = 7506483, soldBy = {255216, 255298}, source = "vendor", noxp = true } -- Ornate Elven Stove

DVD.ActiveItems[243337] = { decorID = 1283, model3D = 6872663, soldBy = {255216, 255298}, source =  "vendor", noxp = true} -- Bound-Left Silvermoon Drapes
DVD.ActiveItems[243338] = { decorID = 1284, model3D = 6872664, soldBy = {255216, 255298}, source =  "vendor", noxp = true} -- Bound-Right Silvermoon Drapes
end

do -- 🏪 VENDOR NPC: 253596 (The Last Architect Horde) 248854 (The Last Architect Alliance)
DVD.ActiveItems[262453] = { decorID = 14583, model3D = 6033622, soldBy = {253596, 248854}, source = "vendor", noxp = true } -- Hearthlight Armillary
end

do -- 🏪 VENDOR NPC: 267794 (Agratha) 267995 (Perry Winkles)
DVD.ActiveItems[277163] = { decorID = 25122, model3D = 6023432, noxp = true, soldBy = {267794, 267795}, source =  "vendor"} -- Loyal Companion's Plinth
DVD.ActiveItems[277121] = { decorID = 25121, model3D = 5199469, noxp = true, soldBy = {267794, 267795}, source =  "vendor"} -- Cozy Bird Nest
DVD.ActiveItems[277160] = { decorID = 25106, model3D = 6080227, noxp = true, soldBy = {267794, 267795}, source =  "vendor"} -- Cozy Lightbloom Lilypad
DVD.ActiveItems[277149] = { decorID = 25103, model3D = 876116, noxp = true, soldBy = {267794, 267795}, source =  "vendor"} -- Crude Pet Cage
DVD.ActiveItems[277144] = { decorID = 25102, model3D = 1021562, noxp = true, soldBy = {267794, 267795}, source =  "vendor"} -- Crossroads Pet Cage
DVD.ActiveItems[277142] = { decorID = 25101, model3D = 970227, noxp = true, soldBy = {267794, 267795}, source =  "vendor"} -- Westfall Pet Cage
DVD.ActiveItems[277138] = { decorID = 25105, model3D = 6323400, noxp = true, soldBy = {267794, 267795}, source =  "vendor"} -- Silvermoon Dragonhawk Incubator
DVD.ActiveItems[263880] = { decorID = 15290, model3D = 7349991, noxp = true, soldBy = {267794, 267795}, source =  "vendor" } -- Cherished Pet's Rug

DVD.ActiveItems[276246] = { decorID = 25546, model3D = 7959391, soldBy = {267794, 267795}, source =  "treasure", category = "treasure", noxp = true} -- Pepe
--DVD.ActiveItems[276230] = { decorID = 25546, model3D = 7959391, soldBy = {267794, 267795}, source =  "treasure", category = "treasure"} -- Pepe
end

do -- 🏪 VENDOR NPC: 257332 (Devin Slatesmith) 257257 (Merki)
DVD.ActiveItems[280142] = { decorID = 23553, model3D = 7834745, soldBy = {257332, 257257}, source =  "vendor", noxp = true } -- Small Wooden Floor Tile
DVD.ActiveItems[280144] = { decorID = 23554, model3D = 7834746, soldBy = {257332, 257257}, source =  "vendor", noxp = true } -- Large Wooden Floor Tile
DVD.ActiveItems[280146] = { decorID = 23555, model3D = 7834747, soldBy = {257332, 257257}, source =  "vendor", noxp = true } -- Small Triangular Wooden Tile
DVD.ActiveItems[280148] = { decorID = 23556, model3D = 7834748, soldBy = {257332, 257257}, source =  "vendor", noxp = true } -- Large Triangular Wooden Tile
DVD.ActiveItems[280150] = { decorID = 23557, model3D = 7834749, soldBy = {257332, 257257}, source =  "vendor", noxp = true } -- Tall Round Wooden Column
DVD.ActiveItems[280152] = { decorID = 23558, model3D = 7834750, soldBy = {257332, 257257}, source =  "vendor", noxp = true } -- Short Round Wooden Column
DVD.ActiveItems[280154] = { decorID = 23559, model3D = 7834751, soldBy = {257332, 257257}, source =  "vendor", noxp = true } -- Short Square Wooden Column
DVD.ActiveItems[280156] = { decorID = 23560, model3D = 7834752, soldBy = {257332, 257257}, source =  "vendor", noxp = true } -- Tall Square Wooden Column
DVD.ActiveItems[280158] = { decorID = 23707, model3D = 7834753, soldBy = {257332, 257257}, source =  "vendor", noxp = true } -- Small Wooden Wall Tile
DVD.ActiveItems[280160] = { decorID = 23708, model3D = 7834754, soldBy = {257332, 257257}, source =  "vendor", noxp = true } -- Large Wooden Wall Tile
DVD.ActiveItems[280162] = { decorID = 23709, model3D = 7834756, soldBy = {257332, 257257}, source =  "vendor", noxp = true } -- Wide Wooden Staircase
DVD.ActiveItems[280164] = { decorID = 23710, model3D = 7834757, soldBy = {257332, 257257}, source =  "vendor", noxp = true } -- Spiral Wooden Stairs
end

do -- 🏪 VENDOR NPC: 271173 (Timicky) Endeavor 16
DVD.ActiveItems[280269] = { decorID = 26938, model3D = 5348713, soldBy = {271173}, source =  "vendor"} -- Cozy Kobold Crate
DVD.ActiveItems[280265] = { decorID = 26789, model3D = 5794799, soldBy = {271173}, source =  "vendor"} -- Hot Kobold Treasure
DVD.ActiveItems[280267] = { decorID = 26788, model3D = 5341079, soldBy = {271173}, source =  "vendor"} -- Bold Kobold Kabin
DVD.ActiveItems[280261] = { decorID = 26786, model3D = 5169946, soldBy = {271173}, source =  "vendor"} -- Large Threedium Warrens Candle
DVD.ActiveItems[280263] = { decorID = 26787, model3D = 5169950, soldBy = {271173}, source =  "vendor"} -- Candle Cage
DVD.ActiveItems[280255] = { decorID = 26618, model3D = 5169941, soldBy = {271173}, source =  "vendor"} -- Small Warrens Candle
DVD.ActiveItems[280257] = { decorID = 26621, model3D = 5169940, soldBy = {271173}, source =  "vendor"} -- Medium Warrens Candle
DVD.ActiveItems[280259] = { decorID = 26785, model3D = 5169943, soldBy = {271173}, source =  "vendor"} -- Large Warrens Candle
DVD.ActiveItems[280251] = { decorID = 26619, model3D = 5350458, soldBy = {271173}, source =  "vendor"} -- Kobold Sit-Thing
DVD.ActiveItems[280253] = { decorID = 26617, model3D = 5169938, soldBy = {271173}, source =  "vendor"} -- Highlighting High Light
DVD.ActiveItems[280249] = { decorID = 26614, model3D = 5355798, soldBy = {271173}, source =  "vendor"} -- Kobold Dig-Thing
DVD.ActiveItems[280246] = { decorID = 26613, model3D = 5347569, soldBy = {271173}, source =  "vendor"} -- Warrens Candlecooker
DVD.ActiveItems[280271] = { decorID = 26937, model3D = 5345654, soldBy = {271173}, source =  "vendor"} -- Longwick Rope
DVD.ActiveItems[280273] = { decorID = 26936, model3D = 5345653, soldBy = {271173}, source =  "vendor"} -- Droopy Longwick Rope
DVD.ActiveItems[280275] = { decorID = 26939, model3D = 5350460, soldBy = {271173}, source =  "vendor"} -- Hanging Longwick Rope
DVD.ActiveItems[280513] = { decorID = 27167, model3D = 8118955, soldBy = {271173}, source =  "vendor"} -- Color-Curious Candle
end

do -- 🏪 VENDOR NPC: 257897 (Harlowe Marl) 13
DVD.ActiveItems[264915] = { decorID = 16227, model3D = 4689406, soldBy = {257897}, source = "vendor", noxp = true } -- Decorated Underground Table
DVD.ActiveItems[264916] = { decorID = 16228, model3D = 4689410, soldBy = {257897}, source = "vendor", noxp = true } -- Loamm Bartering Stall
DVD.ActiveItems[264917] = { decorID = 16229, model3D = 4884000, soldBy = {257897}, source = "vendor", noxp = true } -- Ceramic Loamm Bowl
DVD.ActiveItems[264918] = { decorID = 16230, model3D = 4907678, soldBy = {257897}, source = "vendor", noxp = true } -- Zaralek Candles
DVD.ActiveItems[264919] = { decorID = 16231, model3D = 4913563, soldBy = {257897}, source = "vendor", noxp = true } -- Loamm Archway
DVD.ActiveItems[264920] = { decorID = 16232, model3D = 5001189, soldBy = {257897}, source = "vendor", noxp = true } -- Gooey Niffen Jar
DVD.ActiveItems[264921] = { decorID = 16233, model3D = 5002668, soldBy = {257897}, source = "vendor", noxp = true } -- Zaralek Snail Cart
DVD.ActiveItems[264922] = { decorID = 16234, model3D = 5002711, soldBy = {257897}, source = "vendor", noxp = true } -- Strong Sniffin' Incense
DVD.ActiveItems[264923] = { decorID = 16235, model3D = 5051824, soldBy = {257897}, source = "vendor", noxp = true } -- Underdecorated Underground Table
DVD.ActiveItems[264924] = { decorID = 16236, model3D = 5096997, soldBy = {257897}, source = "vendor", noxp = true } -- Loamm Wheelpot
DVD.ActiveItems[264925] = { decorID = 16237, model3D = 5151238, soldBy = {257897}, source = "vendor", noxp = true } -- Kilnmaster's Bucket
DVD.ActiveItems[265032] = { decorID = 16315, model3D = 4884004, soldBy = {257897}, source = "vendor", noxp = true } -- Hearty Niffen Grub
DVD.ActiveItems[265541] = { decorID = 16962, model3D = 605596, soldBy = {257897}, source = "vendor", noxp = true } -- Loammy Soil
end

do -- 🏪 VENDOR NPC: 252917 (Hesta Forlath) 9
DVD.ActiveItems[253522] = { decorID = 9419, model3D = 6017293, soldBy = {252917}, source = "vendor", noxp = true } -- Thalassian Chest
DVD.ActiveItems[253523] = { decorID = 9420, model3D = 6024530, soldBy = {252917}, source = "vendor", noxp = true } -- Astalor's Hookah
DVD.ActiveItems[253524] = { decorID = 9421, model3D = 6025946, soldBy = {252917}, source = "vendor", noxp = true } -- 590 Quel'Lithien Red Display Bottle
DVD.ActiveItems[253525] = { decorID = 9422, model3D = 6935638, soldBy = {252917}, source = "vendor", noxp = true } -- Thalassian Academy Dictation Device
DVD.ActiveItems[253526] = { decorID = 9423, model3D = 6998416, soldBy = {252917}, source = "vendor", noxp = true } -- Sin'dorei Wine Display
DVD.ActiveItems[253599] = { decorID = 9476, model3D = 6017291, soldBy = {252917}, source = "vendor", noxp = true } -- Artisanal Display Tent
DVD.ActiveItems[253600] = { decorID = 9477, model3D = 6025942, soldBy = {252917}, source = "vendor", noxp = true } -- Eversong Crystal Glass
DVD.ActiveItems[253601] = { decorID = 9478, model3D = 6025944, soldBy = {252917}, source = "vendor", noxp = true } -- 590 Quel'Lithien Red
DVD.ActiveItems[254235] = { decorID = 10273, model3D = 7338840, soldBy = {252917}, source = "vendor", noxp = true } -- Sin'dorei Artisan's Easel
end

do -- 🏪 VENDOR NPC: 268106 (Taifa) Endeavor 15
DVD.ActiveItems[280846] = { decorID = 27044, model3D = 7833482, soldBy = {268106}, source =  "vendor", note = "Requires the achievement Souvenir Seeker to see"} -- Beguiling Memories of the Sea
	DVD.ActiveItems[280215] = { decorID = 26871, model3D = 1659640, soldBy = {268106}, source =  "vendor"} -- Tortollan Tarp Tent
	DVD.ActiveItems[280225] = { decorID = 26564, model3D = 1663983, soldBy = {268106}, source =  "vendor"} -- Mason's Tortollan Display Rack
	DVD.ActiveItems[280223] = { decorID = 26483, model3D = 1663984, soldBy = {268106}, source =  "vendor" } -- Collector's Tortollan Display Rack
	DVD.ActiveItems[280221] = { decorID = 26482, model3D = 1662185, soldBy = {268106}, source =  "vendor"} -- Sealeather Sack
	DVD.ActiveItems[280236] = { decorID = 26478, model3D = 307788, soldBy = {268106}, source =  "vendor"} -- Ancient Memories of the Sea
	DVD.ActiveItems[280227] = { decorID = 26389, model3D = 1663982, soldBy = {268106}, source =  "vendor"} -- Apothecary's Tortollan Display Rack
	DVD.ActiveItems[280232] = { decorID = 26387, model3D = 1661568, soldBy = {268106}, source =  "vendor"} -- Sea Glass Lamp Post
	DVD.ActiveItems[280238] = { decorID = 26386, model3D = 1661558, soldBy = {268106}, source =  "vendor"} -- Half-Shell Hot Pot
	DVD.ActiveItems[280242] = { decorID = 26373, model3D = 1706189, soldBy = {268106}, source =  "vendor"} -- Tortollan Traveler's Chest
	DVD.ActiveItems[280234] = { decorID = 26371, model3D = 1667789, soldBy = {268106}, source =  "vendor"} -- Sea Glass Bauble
	DVD.ActiveItems[280230] = { decorID = 26370, model3D = 1663980, soldBy = {268106}, source =  "vendor"} -- Empty Tortollan Display Rack

	DVD.ActiveItems[280240] = { decorID = 26365, model3D = 1659639, soldBy = {268106}, source =  "vendor"} -- Compact Cookfire
	DVD.ActiveItems[280244] = { decorID = 26364, model3D = 1634604, soldBy = {268106}, source =  "vendor"} -- Tortollan Traveler's Tincture
	DVD.ActiveItems[280873] = { decorID = 26367, model3D = 1661563, soldBy = {268106}, source =  "vendor"} -- Protected Tortollan Scroll Case
end

do -- 🏪 VENDOR NPC: 265551 (Roshai Lightstep) Endeavor 15
DVD.ActiveItems[276650] = { decorID = 23176, model3D = 4182508, soldBy = {265551}, source =  "vendor" } -- Maruukai Barricade
DVD.ActiveItems[276626] = { decorID = 23177, model3D = 4182509, soldBy = {265551}, source =  "vendor" } -- Wide Maruukai Barricade
DVD.ActiveItems[276669] = { decorID = 23178, model3D = 4207254, soldBy = {265551}, source =  "vendor" } -- Maruukai Storage Basket
DVD.ActiveItems[276671] = { decorID = 23179, model3D = 4207255, soldBy = {265551}, source =  "vendor" } -- Open Maruukai Storage Basket
DVD.ActiveItems[276656] = { decorID = 23180, model3D = 4282525, soldBy = {265551}, source =  "vendor" } -- Maruukai Wooden Table
DVD.ActiveItems[276658] = { decorID = 23181, model3D = 4286993, soldBy = {265551}, source =  "vendor" } -- Maruukai Feast Table
DVD.ActiveItems[276663] = { decorID = 23182, model3D = 4291399, soldBy = {265551}, source =  "vendor" } -- Bakar's Napping Rug
DVD.ActiveItems[276665] = { decorID = 23183, model3D = 4291400, soldBy = {265551}, source =  "vendor" } -- Ornate Khanam's Rug
DVD.ActiveItems[276667] = { decorID = 23184, model3D = 4298411, soldBy = {265551}, source =  "vendor" } -- Large Ornate Khanam's Rug
DVD.ActiveItems[276661] = { decorID = 23185, model3D = 4324622, soldBy = {265551}, source =  "vendor" } -- Maruukai Chef's Stove
DVD.ActiveItems[276652] = { decorID = 23186, model3D = 4479330, soldBy = {265551}, source =  "vendor" } -- Tapered Maruukai Barricade
DVD.ActiveItems[276654] = { decorID = 23548, model3D = 969722, soldBy = {265551}, source =  "vendor" } -- Bakar's Favorite Ball
DVD.ActiveItems[276677] = { decorID = 23549, model3D = 969746, soldBy = {265551}, source =  "vendor" } -- Pet Food and Water Tray
DVD.ActiveItems[276673] = { decorID = 23550, model3D = 4288081, soldBy = {265551}, source =  "vendor" } -- Bakar's Snack
DVD.ActiveItems[276675] = { decorID = 23551, model3D = 4288082, soldBy = {265551}, source =  "vendor" } -- Bakar's Dinner
end

do -- 🏪 VENDOR NPC: 260485 (Griftah) Endeavor 15
DVD.ActiveItems[255649] = { decorID = 10859, model3D = 6195755, soldBy = {260485}, source =  "vendor" } -- Amani Water Well
DVD.ActiveItems[263317] = { decorID = 15157, model3D = 6075564, soldBy = {260485}, source =  "vendor" } -- Amani Wicker Crate
DVD.ActiveItems[263708] = { decorID = 15265, model3D = 6075562, soldBy = {260485}, source =  "vendor" } -- Amani Anvil
DVD.ActiveItems[274518] = { decorID = 22916, model3D = 6155553, soldBy = {260485}, source =  "vendor" } -- Amani Decorative Plinth
DVD.ActiveItems[274521] = { decorID = 22917, model3D = 6195759, soldBy = {260485}, source =  "vendor" } -- Amani Road Marker
DVD.ActiveItems[274523] = { decorID = 22918, model3D = 6212403, soldBy = {260485}, source =  "vendor" } -- Woven Forest Troll Rug
DVD.ActiveItems[274525] = { decorID = 22919, model3D = 6212411, soldBy = {260485}, source =  "vendor" } -- Steamy Romance Tablet
DVD.ActiveItems[274527] = { decorID = 22920, model3D = 6225023, soldBy = {260485}, source =  "vendor" } -- Amani Building Peg
DVD.ActiveItems[274529] = { decorID = 22921, model3D = 6225620, soldBy = {260485}, source =  "vendor" } -- Forest Troll Fence
DVD.ActiveItems[274531] = { decorID = 22922, model3D = 6225624, soldBy = {260485}, source =  "vendor" } -- Forest Troll Fencepost
DVD.ActiveItems[274533] = { decorID = 22924, model3D = 7345745, soldBy = {260485}, source =  "vendor" } -- Witch Doctor's Punch Bowl
DVD.ActiveItems[274535] = { decorID = 22925, model3D = 7833324, soldBy = {260485}, source =  "vendor" } -- Shrine of Nalorakk, Loa of War
DVD.ActiveItems[274537] = { decorID = 22926, model3D = 7833325, soldBy = {260485}, source =  "vendor" } -- Shrine of Jan'alai, Loa of Fire
DVD.ActiveItems[274505] = { decorID = 22927, model3D = 7833326, soldBy = {260485}, source =  "vendor" } -- Shrine of Akil'zon, Loa of Victory
DVD.ActiveItems[274539] = { decorID = 23188, model3D = 7833327, soldBy = {260485}, source =  "vendor" } -- Shrine of Halazzi, Loa of the Hunt
end

do -- 🏪 VENDOR NPC: 267870 (Unquestionably Griftah) Endeavor
DVD.ActiveItems[276312] = { decorID = 25128, model3D = 7914427, soldBy = {267870}, source =  "vendor"} -- Griftah's Torch of Rotation
DVD.ActiveItems[244344] = { decorID = 1427, model3D = 6870561, soldBy = {267870}, source =  "vendor"} -- Griftah's Mystical Polter-Urn
DVD.ActiveItems[263875] = { decorID = 15285, model3D = 6153817, soldBy = {267870}, source =  "vendor"} -- Griftah's Resizing Hex-Skull
end

do -- 🏪 VENDOR NPC: 257168 (Throska) Endeavor
DVD.ActiveItems[247776] = { decorID = 3913, model3D = 193949, soldBy = {257168}, source =  "vendor" } -- Glowing Zangarshroom Cup
DVD.ActiveItems[279458] = { decorID = 26477, model3D = 192399, soldBy = {257168}, source =  "vendor" } -- Draenei Rock Goblet
DVD.ActiveItems[279455] = { decorID = 26491, model3D = 3851908, soldBy = {257168}, source =  "vendor" } -- K'areshi Tea Cup
end

do -- 🏪 VENDOR NPC: 249741 (Cousin Shortkaf) Endeavor
DVD.ActiveItems[248404] = { decorID = 4426, model3D = 1305116, soldBy = {249741}, source =  "vendor"} -- Stack of Kafa Mugs
end

do -- 🏪 VENDOR NPC: 252605 (Aeeshna) 12
DVD.ActiveItems[262664] = { decorID = 14677, model3D = 5916219, soldBy = {252605}, source = "vendor", noxp = true } -- Complete Guide to K'areshi Wrappings, Vol. 11
DVD.ActiveItems[262665] = { decorID = 14678, model3D = 6380241, soldBy = {252605}, source = "vendor", noxp = true } -- K'areshi Holo-Crystal Projector
DVD.ActiveItems[262666] = { decorID = 14679, model3D = 6380243, soldBy = {252605}, source = "vendor", noxp = true } -- K'areshi Incense Burner
DVD.ActiveItems[262667] = { decorID = 14680, model3D = 6380244, soldBy = {252605}, source = "vendor", noxp = true } -- Oath Scale
DVD.ActiveItems[262884] = { decorID = 14793, model3D = 5916223, soldBy = {252605}, source = "vendor", noxp = true } -- Consortium Glowpost
DVD.ActiveItems[262907] = { decorID = 14800, model3D = 6323399, soldBy = {252605}, source = "vendor", noxp = true } -- Tazaveshi Hookah
DVD.ActiveItems[263043] = { decorID = 14829, model3D = 192556, soldBy = {252605}, source = "vendor", noxp = true } -- Consortium Energy Barrel
DVD.ActiveItems[263044] = { decorID = 14830, model3D = 192557, soldBy = {252605}, source = "vendor", noxp = true } -- Empty Consortium Energy Barrel
DVD.ActiveItems[263045] = { decorID = 14831, model3D = 192562, soldBy = {252605}, source = "vendor", noxp = true } -- Consortium Energy Collector
DVD.ActiveItems[263046] = { decorID = 14832, model3D = 192563, soldBy = {252605}, source = "vendor", noxp = true } -- Consortium Energy Crate
DVD.ActiveItems[263047] = { decorID = 14833, model3D = 192564, soldBy = {252605}, source = "vendor", noxp = true } -- Empty Consortium Energy Crate
DVD.ActiveItems[263048] = { decorID = 14834, model3D = 192576, soldBy = {252605}, source = "vendor", noxp = true } -- Consortium Energy Banner
end

do -- 🏪 VENDOR NPC: 249684 (Brother Dovetail) 15
DVD.ActiveItems[246686] = { decorID = 2453, model3D = 579120, soldBy = {249684}, source = "vendor", noxp = true } -- Grummle Sleeping Bag
DVD.ActiveItems[246741] = { decorID = 2495, model3D = 579122, soldBy = {249684}, source = "vendor", noxp = true } -- Grummle Bedroll
DVD.ActiveItems[246838] = { decorID = 2510, model3D = 1305131, soldBy = {249684}, source = "vendor", noxp = true } -- Kafa Press
DVD.ActiveItems[248402] = { decorID = 4424, model3D = 532503, soldBy = {249684}, source = "vendor", noxp = true } -- Grummle Kafa Refinery
DVD.ActiveItems[248403] = { decorID = 4425, model3D = 577606, soldBy = {249684}, source = "vendor", noxp = true } -- Grummle Tent
DVD.ActiveItems[248405] = { decorID = 4427, model3D = 1305118, soldBy = {249684}, source = "vendor", noxp = true } -- Kafa Creamer
DVD.ActiveItems[248406] = { decorID = 4428, model3D = 1305132, soldBy = {249684}, source = "vendor", noxp = true } -- Legerdemain Lounge Sign Board
DVD.ActiveItems[248407] = { decorID = 4429, model3D = 1400889, soldBy = {249684}, source = "vendor", noxp = true } -- Dalaran Kafa Table
DVD.ActiveItems[251472] = { decorID = 8179, model3D = 523264, soldBy = {249684}, source = "vendor", noxp = true } -- Pandaren Wooden Cart
DVD.ActiveItems[251473] = { decorID = 8180, model3D = 970083, soldBy = {249684}, source = "vendor", noxp = true } -- Commander's Kafa Mug
DVD.ActiveItems[251474] = { decorID = 8181, model3D = 1305117, soldBy = {249684}, source = "vendor", noxp = true } -- Ceramic Kafa Mug
DVD.ActiveItems[251475] = { decorID = 8182, model3D = 1305134, soldBy = {249684}, source = "vendor", noxp = true } -- Dalaran Kafa Grinder
DVD.ActiveItems[252039] = { decorID = 8987, model3D = 1305114, soldBy = {249684}, source = "vendor", noxp = true } -- Open Sack of Roasted Kafa
DVD.ActiveItems[252040] = { decorID = 8988, model3D = 1305115, soldBy = {249684}, source = "vendor", noxp = true } -- Sealed Sack of Roasted Kafa
DVD.ActiveItems[252041] = { decorID = 8989, model3D = 1305133, soldBy = {249684}, source = "vendor", noxp = true } -- Dalaran Espresso Machine
end

do -- 🏪 VENDOR NPC: 248525 (Pascal-K1N6) 17
DVD.ActiveItems[254400] = { decorID = 10339, model3D = 2261833, soldBy = {248525}, source = "vendor", noxp = true } -- Triple-Tested Steam Valve
DVD.ActiveItems[254401] = { decorID = 10340, model3D = 2439478, soldBy = {248525}, source = "vendor", noxp = true } -- Mad Science Blueprints
DVD.ActiveItems[254402] = { decorID = 10341, model3D = 2439523, soldBy = {248525}, source = "vendor", noxp = true } -- Safety Electrical Cabling
DVD.ActiveItems[254403] = { decorID = 10342, model3D = 2628252, soldBy = {248525}, source = "vendor", noxp = true } -- Mechagon Control Console
DVD.ActiveItems[254404] = { decorID = 10343, model3D = 2745101, soldBy = {248525}, source = "vendor", noxp = true } -- Sticky Lever
DVD.ActiveItems[254405] = { decorID = 10344, model3D = 2745103, soldBy = {248525}, source = "vendor", noxp = true } -- Dual-Action Turbo Pro Lever
DVD.ActiveItems[254406] = { decorID = 10345, model3D = 2745104, soldBy = {248525}, source = "vendor", noxp = true } -- Mechanical Gauge
DVD.ActiveItems[254407] = { decorID = 10346, model3D = 2745105, soldBy = {248525}, source = "vendor", noxp = true } -- Dual Mechanical Gauge
DVD.ActiveItems[254408] = { decorID = 10347, model3D = 2745106, soldBy = {248525}, source = "vendor", noxp = true } -- Lively Pistons
DVD.ActiveItems[254409] = { decorID = 10348, model3D = 2764153, soldBy = {248525}, source = "vendor", noxp = true } -- Sturdy Drive Belt
DVD.ActiveItems[254410] = { decorID = 10349, model3D = 2765485, soldBy = {248525}, source = "vendor", noxp = true } -- Blue-Glo Lantern
DVD.ActiveItems[254411] = { decorID = 10350, model3D = 2766212, soldBy = {248525}, source = "vendor", noxp = true } -- Z-205 Mechanical Device
DVD.ActiveItems[254412] = { decorID = 10351, model3D = 2816646, soldBy = {248525}, source = "vendor", noxp = true } -- Well-Oiled Machine Cog
DVD.ActiveItems[254413] = { decorID = 10352, model3D = 2903633, soldBy = {248525}, source = "vendor", noxp = true } -- Jury-Rigged Electrical Couple
DVD.ActiveItems[254415] = { decorID = 10354, model3D = 2932044, soldBy = {248525}, source = "vendor", noxp = true } -- Miniature Charging Station
DVD.ActiveItems[254416] = { decorID = 10355, model3D = 3279745, soldBy = {248525}, source = "vendor", noxp = true } -- Galvanic Storage and Maintenance Device
DVD.ActiveItems[254766] = { decorID = 10537, model3D = 2958572, soldBy = {248525}, source = "vendor", noxp = true } -- Ineffective Mechanical Privacy Screen
end

do -- 🏪 VENDOR NPC: 250820 (Hordranin ) 12
DVD.ActiveItems[250627] = { decorID = 7668, model3D = 4254398, soldBy = {250820}, source = "vendor", noxp = true } -- Forbidden Fork
DVD.ActiveItems[250694] = { decorID = 7691, model3D = 4095168, soldBy = {250820}, source = "vendor" } -- Draconic Metalshaper's Anvil
DVD.ActiveItems[250695] = { decorID = 7692, model3D = 4095171, soldBy = {250820}, source = "vendor" } -- Replica Grathardormu's Hammer
DVD.ActiveItems[250696] = { decorID = 7693, model3D = 4186848, soldBy = {250820}, source = "vendor", noxp = true } -- Green Thumb's Watering Can
DVD.ActiveItems[250697] = { decorID = 7694, model3D = 4420697, soldBy = {250820}, source = "vendor" } -- Draconic Auctioneer's Lectern
DVD.ActiveItems[250698] = { decorID = 7695, model3D = 4495212, soldBy = {250820}, source = "vendor", noxp = true } -- Obsidian Warder Pennant
DVD.ActiveItems[250699] = { decorID = 7696, model3D = 4495213, soldBy = {250820}, source = "vendor", noxp = true } -- Dark Talon Pennant
DVD.ActiveItems[250700] = { decorID = 7697, model3D = 4500571, soldBy = {250820}, source = "vendor", noxp = true } -- Roasted Ram Leg
DVD.ActiveItems[250701] = { decorID = 7698, model3D = 4543421, soldBy = {250820}, source = "vendor", noxp = true } -- Draconic Trader's Cart
DVD.ActiveItems[250702] = { decorID = 7699, model3D = 4551438, soldBy = {250820}, source = "vendor", noxp = true } -- Artisan's Measuring Scales
DVD.ActiveItems[250703] = { decorID = 7700, model3D = 4563732, soldBy = {250820}, source = "vendor", noxp = true } -- War Creche Teaching Crystal
DVD.ActiveItems[250704] = { decorID = 7701, model3D = 4572369, soldBy = {250820}, source = "vendor" } -- Ancient Weyrn Device
end

do -- 🏪 VENDOR NPC: 271604 Holly Twinklebright alliance and 271366 Jolli Maxiboom horde
DVD.ActiveItems[248101] = { decorID = 4157, model3D = 2918351, soldBy = {271604, 271366, 272042, 272030}, source = "brewfest"  } -- Traditional Brewfest Stein
DVD.ActiveItems[280335] = { decorID = 25675, model3D = 2958730, soldBy = {271604, 271366, 272042, 272030}, source = "brewfest"  } -- Brewfest Crate
end

do--🏪 VENDOR NPC: 271604 Holly Twinklebright alliance and 271366 Jolli Maxiboom horde  Halloween
DVD.ActiveItems[282086] = { decorID = 26020, model3D = 5358953, soldBy = {271604, 271366}, source = "halloween", noxp = true } -- Buckled Witch Hat
DVD.ActiveItems[282083] = { decorID = 26051, model3D = 8015706, soldBy = {271604, 271366}, source = "halloween", noxp = true } -- Unlit Smiling Jack-o'-Lantern
DVD.ActiveItems[282081] = { decorID = 26010, model3D = 201088, soldBy = {271604, 271366}, source = "halloween", noxp = true } -- Candlelit Smiling Jack-o'-Lantern
DVD.ActiveItems[282092] = { decorID = 26882, model3D = 1675689, soldBy = {271604, 271366}, source = "halloween", noxp = true } -- Heartsbane Ritual Markings
DVD.ActiveItems[282072] = { decorID = 26050, model3D = 8015704, soldBy = {271604, 271366}, source = "halloween", noxp = true } -- Enchanted Hallow's End Candle
DVD.ActiveItems[282095] = { decorID = 26886, model3D = 1698655, soldBy = {271604, 271366}, source = "halloween", noxp = true } -- Ominous Heartsbane Banner
DVD.ActiveItems[282075] = { decorID = 26889, model3D = 1892549, soldBy = {271604, 271366}, source = "halloween", noxp = true } -- Heartsbane Candle
DVD.ActiveItems[282098] = { decorID = 26887, model3D = 1711578, soldBy = {271604, 271366}, source = "halloween", noxp = true } -- Elaborate Heartsbane Doom Catcher
DVD.ActiveItems[282077] = { decorID = 26019, model3D = 5019441, soldBy = {271604, 271366}, source = "halloween", noxp = true } -- Spooky Scarecrow
DVD.ActiveItems[282090] = { decorID = 26018, model3D = 5019430, soldBy = {271604, 271366}, source = "halloween", noxp = true } -- Eternally Powered Glowskull
DVD.ActiveItems[282051] = { decorID = 26009, model3D = 199809, soldBy = {271604, 271366}, source = "halloween", noxp = true } -- Simple Hallow's End Candle
DVD.ActiveItems[282100] = { decorID = 26888, model3D = 1711590, soldBy = {271604, 271366}, source = "halloween", noxp = true } -- Heartsbane Doom Catcher
end

do -- 🏪 VENDOR NPC: 273470 Spew Gutstout horde and 273472 Cordula Wolfgang alliance Halloween
DVD.ActiveItems[282200] = { decorID = 26053, model3D = 8015708, soldBy = {273472, 273470, 273403, 273402}, source = "halloween" } -- Unlit Ogre Jack-o'-Lantern
DVD.ActiveItems[282198] = { decorID = 26052, model3D = 8015707, soldBy = {273472, 273470, 273403, 273402}, source = "halloween" } -- Unlit Shrieking Jack-o'-Lantern
DVD.ActiveItems[282194] = { decorID = 26012, model3D = 201090, soldBy = {273472, 273470, 273403, 273402}, source = "halloween" } -- Candlelit Ogre Jack-o'-Lantern
DVD.ActiveItems[282192] = { decorID = 26011, model3D = 201089, soldBy = {273472, 273470, 273403, 273402}, source = "halloween" } -- Candlelit Shrieking Jack-o'-Lantern
DVD.ActiveItems[282206] = { decorID = 26883, model3D = 1681368, soldBy = {273472, 273470, 273403, 273402}, source = "halloween" } -- Heartsbane Stone Circle
DVD.ActiveItems[282202] = { decorID = 26881, model3D = 1675684, soldBy = {273472, 273470, 273403, 273402}, source = "halloween" } -- Elaborate Heartsbane Ritual Markings
DVD.ActiveItems[282208] = { decorID = 26884, model3D = 1695273, soldBy = {273472, 273470, 273403, 273402}, source = "halloween" } -- Heartsbane Banner
DVD.ActiveItems[282204] = { decorID = 26885, model3D = 1697823, soldBy = {273472, 273470, 273403, 273402}, source = "halloween" } -- Ominous Heartsbane Shrine
DVD.ActiveItems[282196] = { decorID = 26016, model3D = 5019424, soldBy = {273472, 273470, 273403, 273402}, source = "halloween" } -- Filled Candy Bucket
DVD.ActiveItems[282213] = { decorID = 26880, model3D = 1675557, soldBy = {273472, 273470, 273403, 273402}, source = "halloween" } -- Looming Heartsbane Effigy
end

do --🏪 VENDOR NPC: 273403 Jack alliance Halloween and 273402 Echo horde  Halloween
DVD.ActiveItems[282289] = { decorID = 26054, model3D = 8018068, soldBy = {273403, 273402}, source = "halloween" } -- Horrific Head of the Horseman echo
end

do -- 🏪 VENDOR NPC: 271372 Fizz Alechux horde and 271603 Kay Stouthammer alliance
DVD.ActiveItems[280337] = { decorID = 25666, model3D = 2918357, soldBy = {271372, 271603, 272042, 272030}, source = "brewfest" } -- Traditional Brewfest Banner
DVD.ActiveItems[280339] = { decorID = 25672, model3D = 2918364, soldBy = {271372, 271603, 272042, 272030}, source = "brewfest" } -- Brewfest Fence
DVD.ActiveItems[280341] = { decorID = 25673, model3D = 2918369, soldBy = {271372, 271603, 272042, 272030}, source = "brewfest" } -- Brewfest Fencepost
DVD.ActiveItems[280343] = { decorID = 25674, model3D = 2918622, soldBy = {271372, 271603, 272042, 272030}, source = "brewfest" } -- Hanging Brewfest Wreath
end

end

-------------------------------------------
--Class Hall Vendors
--------------------------------------------
do -- 🏪 VENDOR NPC: 103693 (Outfitter Reynolds)
DVD.ActiveItems[245549] = { decorID = 1740, model3D = 6905474, soldBy = {103693}, source = "vendor" } -- Trueshot Lodge Fireplace
DVD.ActiveItems[250110] = { decorID = 5877, model3D = 1313898, soldBy = {103693}, source = "vendor" } -- Trueshot Lodge Weapon Rack
DVD.ActiveItems[250128] = { decorID = 5893, model3D = 7233612, soldBy = {103693}, source = "vendor" } -- Banner of the Unseen Path
end

do -- 🏪 VENDOR NPC: 112434 (Gigi Gigavoid)
DVD.ActiveItems[248943] = { decorID = 5120, model3D = 1394859, soldBy = {112434}, source = "vendor" } -- Black Harvest Banner
DVD.ActiveItems[248959] = { decorID = 5127, model3D = 6877677, soldBy = {112434}, source = "vendor" } -- Dreadscar Bookcase
DVD.ActiveItems[249004] = { decorID = 5292, model3D = 6877679, soldBy = {112434}, source = "vendor" } -- Black Harvest Orrery
end

do -- 🏪 VENDOR NPC: 112407 (Falara Nightsong)
DVD.ActiveItems[249462] = { decorID = 5530, model3D = 6892652, soldBy = {112407}, source = "vendor" } -- Illidari Banner
DVD.ActiveItems[249463] = { decorID = 5531, model3D = 6892653, soldBy = {112407}, source = "vendor" } -- Illidari Skull Sentinel
DVD.ActiveItems[256675] = { decorID = 11276, model3D = 1101719, soldBy = {112407}, source = "vendor" } -- Illidari Tent
end

do -- 🏪 VENDOR NPC: 93550 (Quartermaster Ozorg)
DVD.ActiveItems[250113] = { decorID = 5880, model3D = 1354764, soldBy = {93550}, source = "vendor", noxp = true } -- Ebon Blade Tome
DVD.ActiveItems[250114] = { decorID = 5881, model3D = 1355133, soldBy = {93550}, source = "vendor", noxp = true } -- Acherus Worktable
DVD.ActiveItems[250124] = { decorID = 5889, model3D = 6892710, soldBy = {93550}, source = "vendor", noxp = true } -- Ebon Blade Banner
end

do -- 🏪 VENDOR NPC: 112338 (Caydori Brightstar)
DVD.ActiveItems[248935] = { decorID = 5112, model3D = 520067, soldBy = {112338}, source = "vendor" } -- Five Dawns Weapon Rack
DVD.ActiveItems[248936] = { decorID = 5113, model3D = 529275, soldBy = {112338}, source = "vendor" } -- Five Dawns Shrine of the Smoking Fish
DVD.ActiveItems[267372] = { decorID = 18897, model3D = 6877676, soldBy = {112338}, source = "vendor", noxp = true } -- Banner of Five Dawns
end

do -- 🏪 VENDOR NPC: 100196 (Eadric the Pure)
DVD.ActiveItems[250231] = { decorID = 7572, model3D = 1267028, soldBy = {100196}, source = "vendor" } -- Silver Hand Banner
DVD.ActiveItems[250232] = { decorID = 7573, model3D = 1267032, soldBy = {100196}, source = "vendor" } -- Sanctum of Light Hallway Rug
DVD.ActiveItems[250235] = { decorID = 7576, model3D = 1267056, soldBy = {100196}, source = "vendor" } -- Silver Hand Tribute to the Fallen
end

do -- 🏪 VENDOR NPC: 112323 (Amurra Thistledew)
DVD.ActiveItems[245550] = { decorID = 1741, model3D = 7515605, soldBy = {112323}, source = "vendor" } -- Runed Dreamweaver Moonstone
DVD.ActiveItems[246216] = { decorID = 2086, model3D = 1108749, soldBy = {112323}, source = "vendor" } -- Sprouting Lamppost
DVD.ActiveItems[250133] = { decorID = 5897, model3D = 7233614, soldBy = {112323}, source = "vendor" } -- Dreamweaver Banner
end

do -- 🏪 VENDOR NPC: 112318 (Flamesmith Lanying) 
DVD.ActiveItems[250916] = { decorID = 7839, model3D = 1328745, soldBy = {112318}, source = "vendor" } -- Pedestal of the Maelstrom's Wisdom
DVD.ActiveItems[250918] = { decorID = 7841, model3D = 1396607, soldBy = {112318}, source = "vendor" } -- Maelstrom Banner
DVD.ActiveItems[251015] = { decorID = 7875, model3D = 7262795, soldBy = {112318}, source = "vendor" } -- Maelstrom Chimes
end

do -- 🏪 VENDOR NPC: 105986 (Kelsey Steelspark)
DVD.ActiveItems[250783] = { decorID = 7815, model3D = 1305341, soldBy = {105986}, source = "vendor" } -- Uncrowned Apothecary's Cabinet
DVD.ActiveItems[250784] = { decorID = 7816, model3D = 1305343, soldBy = {105986}, source = "vendor" } -- Uncrowned Apothecary's Supplies
DVD.ActiveItems[250785] = { decorID = 7817, model3D = 1305536, soldBy = {105986}, source = "vendor" } -- Uncrowned Banner
end

do -- 🏪 VENDOR NPC: 112392 (Quartermaster Durnolf)
DVD.ActiveItems[249460] = { decorID = 5528, model3D = 1332984, soldBy = {112392}, source = "vendor" } -- Skyhold Brazier
DVD.ActiveItems[249464] = { decorID = 5532, model3D = 7155603, soldBy = {112392}, source = "vendor" } -- Valarjar Banner
DVD.ActiveItems[249551] = { decorID = 5562, model3D = 7209759, soldBy = {112392}, source = "vendor" } -- Skyhold Spear Rack
end

do -- 🏪 VENDOR NPC: 112440 (Jackson Watkins)
DVD.ActiveItems[250130] = { decorID = 5894, model3D = 965876, soldBy = {112440}, source = "vendor" } -- Tirisgarde Candle
DVD.ActiveItems[250132] = { decorID = 5896, model3D = 1315103, soldBy = {112440}, source = "vendor" } -- Tirisgarde Brazier
DVD.ActiveItems[250239] = { decorID = 7579, model3D = 7233625, soldBy = {112440}, source = "vendor" } -- Tirisgarde Banner
end

-------------------------------------------
-- Reputation Vendors
--------------------------------------------
do --Reputation Vendors

do -- 🏪 VENDOR NPC: 16528 (Provisioner Vredigar)
DVD.ActiveItems[256049] = { decorID = 10950, model3D = 6050850, requirement = { type = "reputation", faction = "Tranquillien", rank = 5 }, soldBy = {16528}, source = "vendor" } -- Sin'dorei Sleeper
DVD.ActiveItems[257419] = { decorID = 11500, model3D = 6033615, requirement = { type = "reputation", faction = "Tranquillien", rank = 5 }, soldBy = {16528}, source = "vendor" } -- Sin'dorei Crafter's Forge
end

do -- 🏪 VENDOR NPC: 49877 (Captain Lancy Revshon)
DVD.ActiveItems[248333] = { decorID = 4402, model3D = 936473, requirement = { type = "reputation", faction = "Stormwind", rank = 3 }, soldBy = {49877}, source = "vendor", noxp = true } -- Stormwind Large Wooden Table
DVD.ActiveItems[248619] = { decorID = 4445, model3D = 1004948, requirement = { type = "reputation", faction = "Stormwind", rank = 5 }, soldBy = {49877}, source = "vendor", noxp = true } -- Stormwind Gazebo
DVD.ActiveItems[248620] = { decorID = 4446, model3D = 1004961, requirement = { type = "reputation", faction = "Stormwind", rank = 4 }, soldBy = {49877}, source = "vendor", noxp = true } -- Stormwind Trellis and Basin
DVD.ActiveItems[248617] = { decorID = 4443, model3D = 929381, requirement = { type = "reputation", faction = "Stormwind", rank = 4 }, soldBy = {49877}, source = "vendor", noxp = true } -- Stormwind Keg Stand
DVD.ActiveItems[248665] = { decorID = 4490, model3D = 1028015, requirement = { type = "reputation", faction = "Stormwind", rank = 5 }, soldBy = {49877}, source = "vendor", noxp = true } -- Stormwind Peddler's Cart
DVD.ActiveItems[248794] = { decorID = 4811, model3D = 194903, requirement = { type = "reputation", faction = "Stormwind", rank = 2 }, soldBy = {49877}, source = "vendor", noxp = true } -- Elwynn Fence
DVD.ActiveItems[248795] = { decorID = 4812, model3D = 194909, requirement = { type = "reputation", faction = "Stormwind", rank = 2 }, soldBy = {49877}, source = "vendor", noxp = true } -- Elwynn Fencepost
DVD.ActiveItems[248939] = { decorID = 5116, model3D = 960215, requirement = { type = "reputation", faction = "Stormwind", rank = 3 }, soldBy = {49877}, source = "vendor", noxp = true } -- Stormwind Lamppost
end

do -- 🏪 VENDOR NPC: 50307 (Lord Candren) 252520 (Ripley Kiefer)
DVD.ActiveItems[245603] = { decorID = 1794, model3D = 6930895, requirement = { type = "reputation", faction = "Gilneas", rank =  4}, soldBy = {50307, 252520}, source = "vendor"}-- Gilnean Noble's Trellis
DVD.ActiveItems[245605] = { decorID = 1796, model3D = 6930898, requirement = { type = "reputation", faction = "Gilneas", rank = 3 }, soldBy = {50307, 252520}, source = "vendor"}-- Gilnean Stone Wall
end

do -- 🏪 VENDOR NPC: 58414 (San Redscale)
DVD.ActiveItems[247730] = { decorID = 3870, model3D = 524268, requirement = { type = "reputation", faction = "Order of the Cloud Serpent", rank = 4 }, soldBy = {58414}, source = "vendor"} -- Red Crane Kite
DVD.ActiveItems[247732] = { decorID = 3872, model3D = 526372, requirement = { type = "reputation", faction = "Order of the Cloud Serpent", rank = 3 }, soldBy = {58414}, source = "vendor"} -- Lucky Hanging Lantern
end

do -- 🏪 VENDOR NPC: 58706 (Gina Mudclaw)
DVD.ActiveItems[245508] = { decorID = 1201, model3D = 528075, requirement = { type = "friendship", faction = "Tina Mudclaw", rank = 5 }, soldBy = {58706}, source = "vendor"}-- Pandaren Cooking Table
DVD.ActiveItems[247670] = { decorID = 3840, model3D = 6854357, requirement = { type = "friendship", faction = "Ella", rank = 5 }, soldBy = {58706}, source = "vendor"}-- Pandaren Pantry
DVD.ActiveItems[247734] = { decorID = 3874, model3D = 527720, requirement = { type = "friendship", faction = "Farmer Fung", rank = 5 }, soldBy = {58706}, source = "vendor"}-- Paw'don Well
DVD.ActiveItems[247737] = { decorID = 3877, model3D = 531170, requirement = { type = "friendship", faction = "Jogu the Drunk", rank = 5 }, soldBy = {58706}, source = "vendor"}-- Stormstout Brew Keg
end

do -- 🏪 VENDOR NPC: 64605 (Tan Shin Tiao)
DVD.ActiveItems[245512] = { decorID = 1172, model3D = 555960, requirement = { type = "reputation", faction = "The Lorewalkers", rank = 2}, soldBy = {64605}, source = "vendor"}-- Pandaren Cradle Stool
DVD.ActiveItems[247662] = { decorID = 3832, model3D = 535966, requirement = { type = "reputation", faction = "The Lorewalkers", rank = 3}, soldBy = {64605}, source = "vendor"} -- Pandaren Scholar's Lectern
DVD.ActiveItems[247663] = { decorID = 3833, model3D = 536629, requirement = { type = "reputation", faction = "The Lorewalkers", rank = 4}, soldBy = {64605}, source = "vendor"}-- Pandaren Scholar's Bookcase
DVD.ActiveItems[247855] = { decorID = 3993, model3D = 520092, requirement = { type = "reputation", faction = "The Lorewalkers", rank = 3}, soldBy = {64605}, source = "vendor"}-- Pandaren Lacquered Crate
DVD.ActiveItems[258147] = { decorID = 11873, model3D = 6854355, requirement = { type = "reputation", faction = "The Lorewalkers", rank = 4}, soldBy = {64605}, source = "vendor"}-- Empty Lorewalker's Bookcase
end

do -- 🏪 VENDOR NPC: 106902 (Ransa Greyfeather)
DVD.ActiveItems[243290] = { decorID = 1252, model3D = 6872427, requirement = { type = "reputation", faction = "Highmountain Tribe", rank = 5 }, soldBy = {106902}, source = "vendor"}-- Tauren Waterwheel
DVD.ActiveItems[243359] = { decorID = 1292, model3D = 1305135, requirement = { type = "reputation", faction = "Highmountain Tribe", rank = 4 }, soldBy = {106902}, source = "vendor"}-- Tauren Windmill
DVD.ActiveItems[245270] = { decorID = 1703, model3D = 6892736, requirement = { type = "reputation", faction = "Highmountain Tribe", rank = 4 }, soldBy = {106902}, source = "vendor"}-- Thunder Totem Kiln
DVD.ActiveItems[245450] = { decorID = 1297, model3D = 1861620, requirement = { type = "reputation", faction = "Highmountain Tribe", rank = 5 }, soldBy = {106902}, source = "vendor"}-- Highmountain Totem
DVD.ActiveItems[245452] = { decorID = 1231, model3D = 1255423, requirement = { type = "reputation", faction = "Highmountain Tribe", rank = 3 }, soldBy = {106902}, source = "vendor"}-- Stonebull Canoe
DVD.ActiveItems[245454] = { decorID = 1293, model3D = 1318477, requirement = { type = "reputation", faction = "Highmountain Tribe", rank = 2 }, soldBy = {106902}, source = "vendor"}-- Small Highmountain Drum
DVD.ActiveItems[245458] = { decorID = 1295, model3D = 1327167, requirement = { type = "reputation", faction = "Highmountain Tribe", rank = 2 }, soldBy = {106902}, source = "vendor"}-- Riverbend Jar
DVD.ActiveItems[248985] = { decorID = 5136, model3D = 7194087, requirement = { type = "reputation", faction = "Highmountain Tribe", rank = 3 }, soldBy = {106902}, source = "vendor"}-- Tauren Hanging Brazier	
end

do -- 🏪 VENDOR NPC: 115736 (First Arcanist Thalyssra)
DVD.ActiveItems[244536] = { decorID = 1440, model3D = 6905475, requirement = { type = "reputation", faction = "The Nightfallen", rank = 5 }, soldBy = {115736}, source = "vendor", noxp = true } -- Nightborne Fireplace
DVD.ActiveItems[246850] = { decorID = 2516, model3D = 1399651, requirement = { type = "reputation", faction = "The Nightfallen", rank = 5 }, soldBy = {115736}, source = "vendor", noxp = true } -- "Fruit of the Arcan'dor" Painting
DVD.ActiveItems[247844] = { decorID = 3983, model3D = 1366196, requirement = { type = "reputation", faction = "The Nightfallen", rank = 3 }, soldBy = {115736}, source = "vendor", noxp = true } -- Suramar Library
DVD.ActiveItems[247845] = { decorID = 3984, model3D = 1369308, requirement = { type = "reputation", faction = "The Nightfallen", rank = 4 }, soldBy = {115736}, source = "vendor"}-- Nightborne Bench
DVD.ActiveItems[247847] = { decorID = 3985, model3D = 1393424, requirement = { type = "reputation", faction = "The Nightfallen", rank = 4 }, soldBy = {115736}, source = "vendor"}-- Arcwine Counter
DVD.ActiveItems[247910] = { decorID = 4024, model3D = 1360655, requirement = { type = "reputation", faction = "The Nightfallen", rank = 2 }, soldBy = {115736}, source = "vendor"}-- Suramar Sconce
DVD.ActiveItems[247921] = { decorID = 4035, model3D = 1389475, requirement = { type = "reputation", faction = "The Nightfallen", rank = 2 }, soldBy = {115736}, source = "vendor"}-- Nightborne Wall Shelf
DVD.ActiveItems[247924] = { decorID = 4038, model3D = 1410429, requirement = { type = "reputation", faction = "The Nightfallen", rank = 4 }, soldBy = {115736}, source = "vendor", noxp = true } -- Suramar Street Light
end

do -- 🏪 VENDOR NPC: 135459 (Provisioner Lija)
DVD.ActiveItems[245413] = { decorID = 1199, model3D = 6653374, requirement = { type = "reputation", faction = "Talanji's Expedition", rank = 3 }, soldBy = {135459}, source = "vendor"}-- Zandalari Sconce
DVD.ActiveItems[245495] = { decorID = 1178, model3D = 1590834, requirement = { type = "reputation", faction = "Talanji's Expedition", rank = 4 }, soldBy = {135459}, source = "vendor"}-- Dazar'alor Market Tent
DVD.ActiveItems[245500] = { decorID = 1218, model3D = 1629654, requirement = { type = "reputation", faction = "Talanji's Expedition", rank = 4 }, soldBy = {135459}, source = "vendor"}-- Red Dazar'alor Tent
DVD.ActiveItems[257394] = { decorID = 11484, model3D = 668858, requirement = { type = "reputation", faction = "Talanji's Expedition", rank = 3 }, soldBy = {135459}, source = "vendor"} -- Zandalari War Torch 
end

do -- 🏪 VENDOR NPC: 135808 (Provisioner Fray)
DVD.ActiveItems[246222] = { decorID = 2091, model3D = 2026170, requirement = { type = "reputation", faction = "Proudmoore Admiralty", rank = 3 }, soldBy = {135808}, source = "vendor"}-- Boralus String Lights
DVD.ActiveItems[252036] = { decorID = 8984, model3D = 1901195, requirement = { type = "reputation", faction = "Proudmoore Admiralty", rank = 4 }, soldBy = {135808}, source = "vendor"}-- Tidesage's Bookcase
DVD.ActiveItems[252387] = { decorID = 9036, model3D = 1602432, requirement = { type = "reputation", faction = "Proudmoore Admiralty", rank = 2 }, soldBy = {135808}, source = "vendor"}-- Boralus Fence
DVD.ActiveItems[252388] = { decorID = 9037, model3D = 1602433, requirement = { type = "reputation", faction = "Proudmoore Admiralty", rank = 2 }, soldBy = {135808}, source = "vendor"}-- Boralus Fencepost
DVD.ActiveItems[252402] = { decorID = 9051, model3D = 1852952, requirement = { type = "reputation", faction = "Proudmoore Admiralty", rank = 4 }, soldBy = {135808}, source = "vendor"}-- Tidesage's Double Bookshelves
end

do -- 🏪 VENDOR NPC: 150716 (Stolen Royal Vendorbot)
DVD.ActiveItems[246484] = { decorID = 2327, model3D = 2765475, requirement = { type = "reputation", faction = "Rustbolt Resistance", rank = 2 }, soldBy = {150716}, source = "vendor"}-- Mechagon Hanging Floodlight
DVD.ActiveItems[246497] = { decorID = 2337, model3D = 2316618, requirement = { type = "reputation", faction = "Rustbolt Resistance", rank = 2 }, soldBy = {150716}, source = "vendor"}-- Small Emergency Warning Lamp
DVD.ActiveItems[246498] = { decorID = 2338, model3D = 2316619, requirement = { type = "reputation", faction = "Rustbolt Resistance", rank = 3 }, soldBy = {150716}, source = "vendor"}-- Emergency Warning Lamp
DVD.ActiveItems[246499] = { decorID = 2339, model3D = 2765473, requirement = { type = "reputation", faction = "Rustbolt Resistance", rank = 4 }, soldBy = {150716}, source = "vendor"}-- Mechagon Eyelight Lamp
DVD.ActiveItems[246501] = { decorID = 2341, model3D = 2929686, requirement = { type = "reputation", faction = "Rustbolt Resistance", rank = 5 }, soldBy = {150716}, source = "vendor"}-- Gnomish Safety Flamethrower
DVD.ActiveItems[246503] = { decorID = 2343, model3D = 6699746, requirement = { type = "reputation", faction = "Rustbolt Resistance", rank = 3 }, soldBy = {150716}, source = "vendor"}-- Large H.O.M.E. Cog
DVD.ActiveItems[246605] = { decorID = 2437, model3D = 2907352, requirement = { type = "reputation", faction = "Rustbolt Resistance", rank = 4 }, soldBy = {150716}, source = "vendor"}-- Mecha-Storage Mecha-Chest
DVD.ActiveItems[246480] = { decorID = 2323, model3D = 1089040, requirement = { type = "reputation", faction = "Rustbolt Resistance", rank = 5 }, soldBy = {150716}, source = "vendor"}-- Automated Gnomeregan Guardian
end

do -- 🏪 VENDOR NPC: 189226 (Cataloger Jakes) 188265 (Rae'ana)
DVD.ActiveItems[238975] = { decorID = 720, model3D = 4496829, requirement = { type = "renown", faction = "Dragonscale Expedition", level = 24 }, soldBy = {189226, 188265}, source = "vendor", noxp = true } -- Reliquary Telescope
DVD.ActiveItems[245283] = { decorID = 1177, model3D = 4239021, requirement = { type = "renown", faction = "Dragonscale Expedition", level = 16 }, soldBy = {189226, 188265}, source = "vendor", noxp = true } -- Blood Elven Candelabra
DVD.ActiveItems[245285] = { decorID = 716, model3D = 4239016, requirement = { type = "renown", faction = "Dragonscale Expedition", level = 16 }, soldBy = {189226, 188265}, source = "vendor"}-- Reliquary Storage Crate
DVD.ActiveItems[245286] = { decorID = 1181, model3D = 4239026, requirement = { type = "renown", faction = "Dragonscale Expedition", level = 10 }, soldBy = {189226, 188265}, source = "vendor"}-- Rectangular Sin'dorei Rug
DVD.ActiveItems[245287] = { decorID = 717, model3D = 4239027, requirement = { type = "renown", faction = "Dragonscale Expedition", level = 10 }, soldBy = {189226, 188265}, source = "vendor"}-- Long Sin'dorei Rug
DVD.ActiveItems[245288] = { decorID = 718, model3D = 4239028, requirement = { type = "renown", faction = "Dragonscale Expedition", level = 10 }, soldBy = {189226, 188265}, source = "vendor"}-- Circular Sin'dorei Rug
end

do -- 🏪 VENDOR NPC: 231396 (Sitch Lowdown)
DVD.ActiveItems[245307] = { decorID = 1268, model3D = 5721326, requirement = { type = "reputation", faction = "Darkfuse Solutions", rank = 3 }, soldBy = {231396}, source = "vendor"}-- Undermine Bookcase
DVD.ActiveItems[256327] = { decorID = 11127, model3D = 5689833, requirement = { type = "reputation", faction = "Darkfuse Solutions", rank = 2 }, soldBy = {231396}, source = "vendor", noxp = true } -- Open Rust-Plated Storage Crate
end

do -- 🏪 VENDOR NPC: 231405 (Boatswain Hardee)
DVD.ActiveItems[248758] = { decorID = 4560, model3D = 7152353, requirement = { type = "reputation", faction = "Blackwater Cartel", rank = 4 }, soldBy = {231405}, source = "vendor"}-- Relaxing Goblin Beach Chair with Cup Gripper
DVD.ActiveItems[255642] = { decorID = 10853, model3D = 6008895, requirement = { type = "reputation", faction = "Blackwater Cartel", rank = 3 }, soldBy = {231405}, source = "vendor"} -- Undermine Alleyway Sconce
end

do -- 🏪 VENDOR NPC: 231406 (Rocco Razzboom)
DVD.ActiveItems[245313] = { decorID = 1259, model3D = 5689816, requirement = { type = "reputation", faction = "Bilgewater Cartel", rank = 3 }, soldBy = {231406}, source = "vendor", noxp = true } -- Spring-Powered Undermine Chair
DVD.ActiveItems[255674] = { decorID = 10889, model3D = 5929384, requirement = { type = "reputation", faction = "Bilgewater Cartel", rank = 3 }, soldBy = {231406}, source = "vendor", noxp = true } -- Incontinental Table Lamp
end

do -- 🏪 VENDOR NPC: 231407 (Shredz the Scrapper)
DVD.ActiveItems[245311] = { decorID = 1269, model3D = 5721328, requirement = { type = "reputation", faction = "Venture Company", rank = 3 }, soldBy = {231407}, source = "vendor"}-- Undermine Wall Shelf
DVD.ActiveItems[255647] = { decorID = 10857, model3D = 6892785, requirement = { type = "reputation", faction = "Venture Company", rank = 4}, soldBy = {231407}, source = "vendor"} -- Spring-Powered Pointer
end

do -- 🏪 VENDOR NPC: 231408 (Lab Assistant Laszly)
DVD.ActiveItems[245321] = { decorID = 1265, model3D = 5689835, requirement = { type = "reputation", faction = "Steamwheedle Cartel", rank = 2 }, soldBy = {231408}, source = "vendor"}-- Rust-Plated Storage Barrel
DVD.ActiveItems[255641] = { decorID = 10852, model3D = 5657266, requirement = { type = "reputation", faction = "Steamwheedle Cartel", rank = 3 }, soldBy = {231408}, source = "vendor"}-- Undermine Mechanic's Hanging Lamp
end

do -- 🏪 VENDOR NPC: 240279 (Magovu) 276366 Amani Representative
DVD.ActiveItems[256924] = { decorID = 11324, model3D = 6125166, requirement = { type = "renown", faction = "Amani Tribe", level = 15 }, soldBy = {240279, 276366}, source = "vendor"}-- Hash'ey Heartbroth Cauldron
DVD.ActiveItems[256926] = { decorID = 11326, model3D = 6125778, requirement = { type = "renown", faction = "Amani Tribe", level = 15 }, soldBy = {240279, 276366}, source = "vendor"}-- Empty Amani Cauldron
DVD.ActiveItems[256927] = { decorID = 11327, model3D = 6212420, requirement = { type = "renown", faction = "Amani Tribe", level = 7 }, soldBy = {240279, 276366}, source = "vendor", noxp = true }-- Carved Idol of Nalorakk, Loa of War
DVD.ActiveItems[256933] = { decorID = 11333, model3D = 6866518, requirement = { type = "renown", faction = "Amani Tribe", level = 7 }, soldBy = {240279, 276366}, source = "vendor", noxp = true }-- Carved Idol of Jan'alai, Loa of Fire
DVD.ActiveItems[256934] = { decorID = 11334, model3D = 6994813, requirement = { type = "renown", faction = "Amani Tribe", level = 15 }, soldBy = {240279, 276366}, source = "vendor"}-- Boiling Amani Cauldron
DVD.ActiveItems[258290] = { decorID = 11936, model3D = 6212418, requirement = { type = "renown", faction = "Amani Tribe", level = 7 }, soldBy = {240279, 276366}, source = "vendor", noxp = true }-- Carved Idol of Halazzi, Loa of the Hunt
DVD.ActiveItems[258549] = { decorID = 12154, model3D = 6654785, requirement = { type = "renown", faction = "Amani Tribe", level = 11 }, soldBy = {240279, 276366}, source = "vendor", noxp = true }-- Burning Amani Pinecone
DVD.ActiveItems[260202] = { decorID = 14204, model3D = 6866516, requirement = { type = "renown", faction = "Amani Tribe", level = 18 }, soldBy = {240279, 276366}, source = "vendor"}-- Visage of Akil'zon, Loa of Victory
DVD.ActiveItems[260514] = { decorID = 14350, model3D = 6866514, requirement = { type = "renown", faction = "Amani Tribe", level = 18 }, soldBy = {240279, 276366}, source = "vendor"}-- Visage of Nalorakk, Loa of War
DVD.ActiveItems[260515] = { decorID = 14351, model3D = 6866515, requirement = { type = "renown", faction = "Amani Tribe", level = 18 }, soldBy = {240279, 276366}, source = "vendor"} -- Visage of Halazzi, Loa of the Hunt
DVD.ActiveItems[260516] = { decorID = 14352, model3D = 6866517, requirement = { type = "renown", faction = "Amani Tribe", level = 18 }, soldBy = {240279, 276366}, source = "vendor"} -- Visage of Jan'alai, Loa of Fire
DVD.ActiveItems[263318] = { decorID = 15158, model3D = 6075565, requirement = { type = "renown", faction = "Amani Tribe", level = 3 }, soldBy = {240279, 276366}, source = "vendor"} -- Simple Amani Basket
DVD.ActiveItems[263320] = { decorID = 15160, model3D = 6075567, requirement = { type = "renown", faction = "Amani Tribe", level = 3 }, soldBy = {240279, 276366}, source = "vendor"} -- Rope-Bound Amani Basket
DVD.ActiveItems[264333] = { decorID = 15571, model3D = 6153813, requirement = { type = "renown", faction = "Amani Tribe", level = 11 }, soldBy = {240279, 276366}, source = "vendor", noxp = true }-- Amani Incense Burner
DVD.ActiveItems[264350] = { decorID = 15596, model3D = 6212419, requirement = { type = "renown", faction = "Amani Tribe", level = 7 }, soldBy = {240279, 276366}, source = "vendor", noxp = true }-- Carved Idol of Akil'zon, Loa of Victory
end

do -- 🏪 VENDOR NPC: 240838 (Caeris Fairdawn) 276365 Silvermoon Court Representative
DVD.ActiveItems[245290] = { decorID = 1198, model3D = 4235680, requirement = { type = "renown", faction = "Silvermoon Court", level = 7 }, soldBy = {240838, 276365}, source = "vendor"}-- Long Silvermoon Table
DVD.ActiveItems[245941] = { decorID = 1896, model3D = 6075053, requirement = { type = "renown", faction = "Silvermoon Court", level = 18 }, soldBy = {240838, 276365}, source = "vendor"}-- Silvermoon Sanctum Focus
DVD.ActiveItems[245985] = { decorID = 1901, model3D = 6005281, requirement = { type = "renown", faction = "Silvermoon Court", level = 15 }, soldBy = {240838, 276365}, source = "vendor"}-- Floating Azure Lantern
DVD.ActiveItems[249559] = { decorID = 5564, model3D = 6684012, requirement = { type = "renown", faction = "Silvermoon Court", level = 18 }, soldBy = {240838, 276365}, source = "vendor"}-- Reverent Sin'dorei Statue
DVD.ActiveItems[256040] = { decorID = 10944, model3D = 6005270, requirement = { type = "renown", faction = "Silvermoon Court", level = 7 }, soldBy = {240838, 276365}, source = "vendor"}-- Silvermoon Gemmed Chair
DVD.ActiveItems[257421] = { decorID = 11502, model3D = 6023435, requirement = { type = "renown", faction = "Silvermoon Court", level = 15 }, soldBy = {240838, 276365}, source = "vendor"}-- Bejeweled Silvermoon Chandelier
DVD.ActiveItems[257422] = { decorID = 11503, model3D = 6005271, requirement = { type = "renown", faction = "Silvermoon Court", level = 7 }, soldBy = {240838, 276365}, source = "vendor"}-- Gilded Sunfury Chair
DVD.ActiveItems[263205] = { decorID = 14971, model3D = 6024549, requirement = { type = "renown", faction = "Silvermoon Court", level = 3 }, soldBy = {240838, 276365}, source = "vendor"}-- Crimson Silvermoon Runner
DVD.ActiveItems[263206] = { decorID = 14972, model3D = 6024550, requirement = { type = "renown", faction = "Silvermoon Court", level = 3 }, soldBy = {240838, 276365}, source = "vendor"}-- Plum Eversong Rug
DVD.ActiveItems[263223] = { decorID = 14985, model3D = 6209639, requirement = { type = "renown", faction = "Silvermoon Court", level = 3 }, soldBy = {240838, 276365}, source = "vendor"}-- Gilded Sky-Blue Drapery
DVD.ActiveItems[263228] = { decorID = 15059, model3D = 6005266, requirement = { type = "renown", faction = "Silvermoon Court", level = 7 }, soldBy = {240838, 276365}, source = "vendor"}-- Grand Lightwood Table
DVD.ActiveItems[263229] = { decorID = 15060, model3D = 6005268, requirement = { type = "renown", faction = "Silvermoon Court", level = 7 }, soldBy = {240838, 276365}, source = "vendor"}-- Ornate Lightwood Table
DVD.ActiveItems[263232] = { decorID = 15063, model3D = 6050883, requirement = { type = "renown", faction = "Silvermoon Court", level = 11 }, soldBy = {240838, 276365}, source = "vendor"}-- Floating Spire Shelf
DVD.ActiveItems[263234] = { decorID = 15065, model3D = 6050886, requirement = { type = "renown", faction = "Silvermoon Court", level = 11 }, soldBy = {240838, 276365}, source = "vendor"}-- Turning Silvermoon Archives
DVD.ActiveItems[264264] = { decorID = 15499, model3D = 6388933, requirement = { type = "renown", faction = "Silvermoon Court", level = 15 }, soldBy = {240838, 276365}, source = "vendor"}-- Gilded Vigil Post
DVD.ActiveItems[264265] = { decorID = 15500, model3D = 6402434, requirement = { type = "renown", faction = "Silvermoon Court", level = 15 }, soldBy = {240838, 276365}, source = "vendor"}-- Sanctified Flame Lantern	
end

do -- 🏪 VENDOR NPC: 240852 (Lars Bronsmaelt)
DVD.ActiveItems[245293] = { decorID = 763, model3D = 5533958, requirement = { type = "renown", faction = "Flame's Radiance", level = 8 }, soldBy = {240852}, source = "vendor"}-- Collection of Arathi Scripture
end

do -- 🏪 VENDOR NPC: 242723 (Apprentice Diell)
DVD.ActiveItems[263224] = { decorID = 14995, model3D = 6998409, requirement = { type = "subfaction", faction = "Magisters", tier = 5 }, soldBy = {242723}, source = "vendor"}-- Gentle Floating Planter
DVD.ActiveItems[263225] = { decorID = 15013, model3D = 7237277, requirement = { type = "subfaction", faction = "Magisters", tier = 3 }, soldBy = {242723}, source = "vendor"}-- Sunlit Glass Mirror
end

do -- 🏪 VENDOR NPC: 242724 (Ranger Allorn)
DVD.ActiveItems[263212] = { decorID = 14978, model3D = 6050842, requirement = { type = "subfaction", faction = "Farstriders", tier = 3 }, soldBy = {242724}, source = "vendor"} -- Farstrider's Comfy Cushion
DVD.ActiveItems[263216] = { decorID = 14979, model3D = 6050856, requirement = { type = "subfaction", faction = "Farstriders", tier = 5 }, soldBy = {242724}, source = "vendor"} -- Gilded Lightwood Wardrobe
end

do -- 🏪 VENDOR NPC: 242725 (Armorer Goldcrest)
DVD.ActiveItems[263203] = { decorID = 14970, model3D = 6005301, requirement = { type = "subfaction", faction = "Blood Knights", tier = 3 }, soldBy = {242725}, source = "vendor"}-- Rack of Silvermoon Arms
end

do -- 🏪 VENDOR NPC: 242726 (Neriv)
DVD.ActiveItems[246692] = { decorID = 2459, model3D = 7033299, requirement = { type = "subfaction", faction = "Shades of the Row", tier = 5 }, soldBy = {242726}, source = "vendor"}-- Murder Row Wine Decanter
DVD.ActiveItems[250772] = { decorID = 7782, model3D = 6197997, requirement = { type = "subfaction", faction = "Shades of the Row", tier = 3 }, soldBy = {242726}, source = "vendor"} -- Crimson Lightwood Privacy Screen	
end

do -- 🏪 VENDOR NPC: 248328 (Void Researcher Anomander) 276364 Singularity representative
DVD.ActiveItems[248964] = { decorID = 5132, model3D = 6885568, requirement = { type = "renown", faction = "The Singularity", level =  3 }, soldBy = {248328, 276364}, source = "vendor"} -- Cosmic Void Table
DVD.ActiveItems[262462] = { decorID = 14592, model3D = 6700986, requirement = { type = "renown", faction = "The Singularity", level = 8 }, soldBy = {248328, 276364}, source = "vendor"} -- Dark Void Inkwell
DVD.ActiveItems[262463] = { decorID = 14593, model3D = 6700988, requirement = { type = "renown", faction = "The Singularity", level = 12 }, soldBy = {248328, 276364}, source = "vendor"} --Cosmic Void Ashwell
DVD.ActiveItems[262466] = { decorID = 14596, model3D = 6700998, requirement = { type = "renown", faction = "The Singularity", level = 8 }, soldBy = {248328, 276364}, source = "vendor"}-- Void Elf Table
DVD.ActiveItems[262473] = { decorID = 14603, model3D = 7412673, requirement = { type = "renown", faction = "The Singularity", level = 5 }, soldBy = {248328, 276364}, source = "vendor"}-- Cosmic Chalice
DVD.ActiveItems[262607] = { decorID = 14632, model3D = 6701000, requirement = { type = "renown", faction = "The Singularity", level = 3 }, soldBy = {248328, 276364}, source = "vendor"}-- Void Elf Throne
DVD.ActiveItems[262609] = { decorID = 14634, model3D = 6701006, requirement = { type = "renown", faction = "The Singularity", level = 12 }, soldBy = {248328, 276364}, source = "vendor"}-- Void Elf Floating Lantern
DVD.ActiveItems[263499] = { decorID = 15260, model3D = 6701009, requirement = { type = "renown", faction = "The Singularity", level = 5 }, soldBy = {248328, 276364}, source = "vendor"}-- Sturdy Void Elf Trunk
DVD.ActiveItems[264337] = { decorID = 15575, model3D = 6210899, requirement = { type = "renown", faction = "The Singularity", level = 18 }, soldBy = {248328, 276364}, source = "vendor"}-- Cosmic Void Training Dummy
DVD.ActiveItems[264339] = { decorID = 15578, model3D = 6224354, requirement = { type = "renown", faction = "The Singularity", level = 18 }, soldBy = {248328, 276364}, source = "vendor"}-- Cosmic Void Summoning Crystal
DVD.ActiveItems[264341] = { decorID = 15581, model3D = 6391991, requirement = { type = "renown", faction = "The Singularity", level = 18 }, soldBy = {248328, 276364}, source = "vendor"}-- Cosmic Void Crate
DVD.ActiveItems[264344] = { decorID = 15584, model3D = 7141588, requirement = { type = "renown", faction = "The Singularity", level = 8 }, soldBy = {248328, 276364}, source = "vendor"}-- Cosmic Void Orb
DVD.ActiveItems[264351] = { decorID = 15597, model3D = 6700981, requirement = { type = "renown", faction = "The Singularity", level = 12 }, soldBy = {248328, 276364}, source = "vendor"} -- Ornate Cosmic Banner
DVD.ActiveItems[264509] = { decorID = 15769, model3D = 6701015, requirement = { type = "renown", faction = "The Singularity", level = 5 }, soldBy = {248328, 276364}, source = "vendor"}-- Void Elf Barrel
end

do -- 🏪 VENDOR NPC: 251921 (Arcanist Peroleth)
DVD.ActiveItems[245478] = { decorID = 941, model3D = 2503603, requirement = { type = "reputation", faction = "The Honorbound", rank = 3 }, soldBy = {251921}, source = "vendor"}-- Lordaeron Sconce
DVD.ActiveItems[245479] = { decorID = 942, model3D = 2510482, requirement = { type = "reputation", faction = "The Honorbound", rank = 4 }, soldBy = {251921}, source = "vendor"}-- Blightfire Sconce
DVD.ActiveItems[245480] = { decorID = 945, model3D = 2622608, requirement = { type = "reputation", faction = "The Honorbound", rank = 3 }, soldBy = {251921}, source = "vendor"}-- Lordaeron Torch
DVD.ActiveItems[245481] = { decorID = 946, model3D = 2622609, requirement = { type = "reputation", faction = "The Honorbound", rank = 4 }, soldBy = {251921}, source = "vendor"}-- Blightfire Torch
end

do -- 🏪 VENDOR NPC: 252313 (Caspian)
DVD.ActiveItems[252394] = { decorID = 9043, model3D = 1602487, requirement = { type = "reputation", faction = "Storm's Wake", rank = 4 }, soldBy = {252313}, source = "vendor"}-- Bowhull Bookcase
DVD.ActiveItems[252396] = { decorID = 9045, model3D = 1711709, requirement = { type = "reputation", faction = "Storm's Wake", rank = 2 }, soldBy = {252313}, source = "vendor"}-- Admiralty's Copper Lantern
DVD.ActiveItems[252398] = { decorID = 9047, model3D = 1800789, requirement = { type = "reputation", faction = "Storm's Wake", rank = 3 }, soldBy = {252313}, source = "vendor"}-- Stormsong Water Pump
DVD.ActiveItems[252652] = { decorID = 9139, model3D = 1801975, requirement = { type = "reputation", faction = "Storm's Wake", rank = 4 }, soldBy = {252313}, source = "vendor"}-- Copper Stormsong Well
end

do -- 🏪 VENDOR NPC: 252326 (T'lama)
DVD.ActiveItems[256919] = { decorID = 11319, model3D = 668856, requirement = { type = "reputation", faction = "Zandalari Empire", rank = 4}, soldBy = {252326}, source = "vendor"}-- Zandalari War Chandelier
DVD.ActiveItems[257399] = { decorID = 11489, model3D = 668854, requirement = { type = "reputation", faction = "Zandalari Empire", rank = 4 }, soldBy = {252326}, source = "vendor"}-- Zandalari War Brazier	
DVD.ActiveItems[245521] = { decorID = 1189, model3D = 792633, requirement = { type = "reputation", faction = "Zandalari Empire", rank = 2 }, soldBy = {252326}, source = "vendor"}-- Stone Zandalari Lamp
DVD.ActiveItems[243113] = { decorID = 1180, model3D = 1590846, requirement = { type = "reputation", faction = "Zandalari Empire", rank = 3 }, soldBy = {252326}, source = "vendor"}-- Blue Dazar'alor Rug
DVD.ActiveItems[243130] = { decorID = 1197, model3D = 1597757, requirement = { type = "reputation", faction = "Zandalari Empire", rank = 3 }, soldBy = {252326}, source = "vendor"}-- Zandalari Weapon Rack
end

do -- 🏪 VENDOR NPC: 253067 (Silvrath) 193015 (Unatos)
DVD.ActiveItems[256169] = { decorID = 10963, model3D = 4195090, requirement = { type = "renown", faction = "Valdrakken Accord", level = 3 }, soldBy = {193015, 253067}, source = "vendor"}-- Valdrakken Oven
DVD.ActiveItems[248112] = { decorID = 4168, model3D = 4204643, requirement = { type = "renown", faction = "Valdrakken Accord", level = 6 }, soldBy = {193015, 253067}, source = "vendor"} -- Valdrakken Garden Fountain
DVD.ActiveItems[248103] = { decorID = 4159, model3D = 3883454, requirement = { type = "renown", faction = "Valdrakken Accord", level = 14 }, soldBy = {193015, 253067}, source = "vendor"}-- Draconic Stone Table
DVD.ActiveItems[248652] = { decorID = 4478, model3D = 7141931, requirement = { type = "renown", faction = "Valdrakken Accord", level = 20 }, soldBy = {193015, 253067}, source = "vendor"}-- Dragon's Grand Mirror
end

do -- 🏪 VENDOR NPC: 253227 (Breana Bitterbrand) 49386 (Craw MacGraw)
DVD.ActiveItems[246108] = { decorID = 1998, model3D = 6436349, requirement = { type = "reputation", faction = "Wildhammer Clan", rank = 3 }, soldBy = {253227, 49386}, source = "vendor"}-- Embellished Dwarven Tome
DVD.ActiveItems[246425] = { decorID = 2242, model3D = 197563, requirement = { type = "reputation", faction = "Wildhammer Clan", rank = 2 }, soldBy = {253227, 49386}, source = "vendor"}-- Round Dwarven Table
end

do -- 🏪 VENDOR NPC: 253235 (Dedric Sleetshaper) 50309 (Captain Stonehelm)
DVD.ActiveItems[246426] = { decorID = 2243, model3D = 197568, requirement = { type = "reputation", faction = "Ironforge", rank = 3 }, soldBy = {253235, 50309}, source = "vendor"}-- Ornate Ironforge Table
DVD.ActiveItems[246490] = { decorID = 2333, model3D = 7014379, requirement = { type = "reputation", faction = "Ironforge", rank = 2 }, soldBy = {253235, 50309}, source = "vendor", noxp = true } -- Ironforge Fencepost
DVD.ActiveItems[246491] = { decorID = 2334, model3D = 7014380, requirement = { type = "reputation", faction = "Ironforge", rank = 2 }, soldBy = {253235, 50309}, source = "vendor", noxp = true } -- Ironforge Fence
DVD.ActiveItems[252010] = { decorID = 8982, model3D = 7296322, requirement = { type = "reputation", faction = "Ironforge", rank = 3 }, soldBy = {253235, 50309}, source = "vendor"}-- Ornate Ironforge Bench
DVD.ActiveItems[256333] = { decorID = 11133, model3D = 7385424, requirement = { type = "reputation", faction = "Ironforge", rank = 4 }, soldBy = {253235, 50309}, source = "vendor"} -- Ornate Dwarven Wardrobe
end

do -- 🏪 VENDOR NPC: 253387 (Selfira Ambergrove) 106901 (Sylvia Hartshorn)
DVD.ActiveItems[238859] = { decorID = 675, model3D = 1108747, requirement = { type = "reputation", faction = "Dreamweavers", rank = 5 }, soldBy = {253387, 106901}, source = "vendor"}-- Cenarion Privacy Screen
DVD.ActiveItems[238860] = { decorID = 676, model3D = 1108751, soldBy = {253387}, source = "vendor" } -- Deluxe Val'sharah Bed
DVD.ActiveItems[238861] = { decorID = 677, model3D = 1108813, requirement = { type = "reputation", faction = "Dreamweavers", rank = 3 }, soldBy = {253387, 106901}, source = "vendor"}-- Cenarion Rectangular Rug
DVD.ActiveItems[245261] = { decorID = 1695, model3D = 1244321, requirement = { type = "reputation", faction = "Dreamweavers", rank = 4 }, soldBy = {253387, 106901}, source = "vendor"}-- Kaldorei Washbasin
DVD.ActiveItems[251494] = { decorID = 8195, model3D = 1096752, requirement = { type = "reputation", faction = "Dreamweavers", rank = 2 }, soldBy = {253387, 106901}, source = "vendor"}-- Moon-Blessed Barrel
DVD.ActiveItems[264168] = { decorID = 15453, model3D = 7504767, requirement = { type = "reputation", faction = "Dreamweavers", rank = 3 }, soldBy = {253387, 106901}, source = "vendor"} -- Cenarion Round Rug	
end

do -- 🏪 VENDOR NPC: 255495 (Rae'ana)
DVD.ActiveItems[273159] = {decorID = 22143, model3D = 7761091, requirement = { type = "renown", faction = "Ritual Sites", level = 3 }, soldBy = {255495}, source = "vendor"} -- Void Elf Scribe's Desk
DVD.ActiveItems[273135] = {decorID = 22181, model3D = 7761099, requirement = { type = "renown", faction = "Ritual Sites", level = 3 }, soldBy = {255495}, source = "vendor"} -- Void Elf Floating Desk
DVD.ActiveItems[273142] = {decorID = 22182, model3D = 7815448, requirement = { type = "renown", faction = "Ritual Sites", level = 3 }, soldBy = {255495}, source = "vendor"}-- Runic Parchment
DVD.ActiveItems[273157] = {decorID = 22183, model3D = 7815449, requirement = { type = "renown", faction = "Ritual Sites", level = 3 }, soldBy = {255495}, source = "vendor"} -- Voidflame Candle
DVD.ActiveItems[273147] = {decorID = 22388, model3D = 7761093, requirement = { type = "renown", faction = "Ritual Sites", level = 3 }, soldBy = {255495}, source = "vendor"} -- Void Inkwell
DVD.ActiveItems[271158] = {decorID = 21598, model3D = 5975183, requirement = { type = "renown", faction = "Ritual Sites", level = 7 }, soldBy = {255495}, source = "vendor"} -- Dark Obelisk
end

do -- 🏪 VENDOR NPC: 258328 (Thraxadar)
DVD.ActiveItems[247785] = { decorID = 3922, model3D = 6210877, requirement = { type = "reputation", faction = "Slayer's Duellum", rank = 4 }, soldBy = {258328}, source = "vendor"}-- Galactic Void-Scarred Banner
DVD.ActiveItems[264253] = { decorID = 15488, model3D = 6210879, requirement = { type = "reputation", faction = "Slayer's Duellum", rank = 2 }, soldBy = {258328}, source = "vendor"}-- Galactic Void-Scarred Barricade
DVD.ActiveItems[264345] = { decorID = 15585, model3D = 7141590, requirement = { type = "reputation", faction = "Slayer's Duellum", rank = 3 }, soldBy = {258328}, source = "vendor"}-- Galactic Commander's Orb
end

do -- 🏪 VENDOR NPC: 112716 (Rasil Fireborne)
DVD.ActiveItems[246851] = { decorID = 2517, model3D = 1453482, soldBy = {112716}, source = "vendor"} -- "Raising Your Eyes" Painting
end

do -- 🏪 VENDOR NPC: 257598 (Second Mate Sluggs)
DVD.ActiveItems[277921] = { decorID = 25297, model3D = 1659545, requirement = { type = "reputation", faction = "Captain Tokka", rank = 5 }, soldBy = {257598}, source =  "vendor"} -- Traditional Tortollan Tent
DVD.ActiveItems[277923] = { decorID = 25299, model3D = 1661562, requirement = { type = "reputation", faction = "Captain Tokka", rank = 2 }, soldBy = {257598}, source =  "vendor"} -- Aged Tortollan Scroll Case
DVD.ActiveItems[277925] = { decorID = 25300, model3D = 1661570, requirement = { type = "reputation", faction = "Captain Tokka", rank = 4 }, soldBy = {257598}, source =  "vendor"} -- Blue Tortollan Signpost
DVD.ActiveItems[277927] = { decorID = 25336, model3D = 328308, requirement = { type = "reputation", faction = "Captain Tokka", rank = 2 }, soldBy = {257598}, source =  "vendor"} -- Yellowed Kelp Pile
DVD.ActiveItems[277929] = { decorID = 26196, model3D = 575405, requirement = { type = "reputation", faction = "Captain Tokka", rank = 4 }, soldBy = {257598}, source =  "vendor"} -- Rustic Fishing Rack
DVD.ActiveItems[277931] = { decorID = 26197, model3D = 1316187, requirement = { type = "reputation", faction = "Captain Tokka", rank = 3 }, soldBy = {257598}, source =  "vendor"} -- Hanging Yellowed Kelp
end

do -- 🏪 VENDOR NPC: 268228 (Jan'sari the Watchful) 276363 Zuljarra forces representative
DVD.ActiveItems[249765] = { decorID = 5648, model3D = 6212425, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 3 }, source =  "vendor"} -- Amani Supply Sack
DVD.ActiveItems[263316] = { decorID = 15156, model3D = 6075563, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 3 }, source =  "vendor"} -- Amani Storage Crate
DVD.ActiveItems[264331] = { decorID = 15569, model3D = 6075581, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 3 }, source =  "vendor"} -- Amani Wayfarer's Torch
DVD.ActiveItems[269778] = { decorID = 21324, model3D = 7277204, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 7 }, source =  "vendor"} -- Stitched Blisterfang Bag
DVD.ActiveItems[269779] = { decorID = 21325, model3D = 7277205, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 7 }, source =  "vendor"} -- Fanged Scaleskin Pouch
DVD.ActiveItems[277280] = { decorID = 26097, model3D = 7277196, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 7 }, source =  "vendor"} -- Vilescar Weapon Rack
DVD.ActiveItems[277271] = { decorID = 23874, model3D = 7277200, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 11 }, source =  "vendor"} -- Wrapped Scaleskin Urn
DVD.ActiveItems[277273] = { decorID = 23875, model3D = 7277201, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 11 }, source =  "vendor"} -- Cracked Vilescar Urn
DVD.ActiveItems[277275] = { decorID = 23876, model3D = 7277202, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 11 }, source =  "vendor"} -- Charmed Blisterfang Urn
DVD.ActiveItems[276457] = { decorID = 25294, model3D = 6356232, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 15 }, source =  "vendor"} -- Amani Worship Candle
DVD.ActiveItems[276459] = { decorID = 25295, model3D = 6356233, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 15 }, source =  "vendor"} -- Amani Ritual Candles
DVD.ActiveItems[264271] = { decorID = 15506, model3D = 7211478, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 15 }, source =  "vendor"} -- Amani Ritual Totem
DVD.ActiveItems[277323] = { decorID = 23873, model3D = 7277163, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 18 }, source =  "vendor"} -- sealed Serpentine Reliquary
DVD.ActiveItems[271177] = { decorID = 21617, model3D = 7277164, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 18 }, source =  "vendor"} -- Opened Serpentine Reliquary
DVD.ActiveItems[267377] = { decorID = 18900, model3D = 7277152, soldBy = {268228, 276363}, requirement = { type = "renown", faction = "Zul'jarra's Forces", level = 18 }, source =  "vendor"} -- Ula'tek Ritual Monolith
end

do -- 🏪 VENDOR NPC: 258181 (Construct Ali'a)
DVD.ActiveItems[250868] = { decorID = 7832, model3D = 7259016,  soldBy = {258181}, requirement = { type = "renown", faction = "Prey", level = 10 }, source =  "vendor"} -- Crimson Crystal Column
DVD.ActiveItems[250870] = { decorID = 7834, model3D = 7259018,  soldBy = {258181}, requirement = { type = "renown", faction = "Prey", level = 5 }, source =  "vendor"} -- Crimson Crystal Fragment
DVD.ActiveItems[253449] = { decorID = 1136, model3D = 6212401,  soldBy = {258181}, requirement = { type = "renown", faction = "Prey", level = 5 }, source =  "vendor"} -- Bound Silvermoon Drapes
DVD.ActiveItems[278123] = { decorID = 25286, model3D = 6005280,  soldBy = {258181}, requirement = { type = "renown", faction = "Prey", level = 1 }, source =  "vendor"} -- Sturdy Silvermoon Crate Lid
DVD.ActiveItems[278126] = { decorID = 25289, model3D = 6050864,  soldBy = {258181}, requirement = { type = "renown", faction = "Prey", level = 2 }, source =  "vendor"} -- Mysterious Sin'dorei Candlestick
DVD.ActiveItems[278130] = { decorID = 25274, model3D = 4496833,  soldBy = {258181}, requirement = { type = "renown", faction = "Prey", level = 3 }, source =  "vendor"} -- Gilded Silvermoon Compass
DVD.ActiveItems[278134] = { decorID = 25284, model3D = 6005278,  soldBy = {258181}, requirement = { type = "renown", faction = "Prey", level = 4 }, source =  "vendor"} -- Sturdy Silvermoon Crate
DVD.ActiveItems[278145] = { decorID = 25288, model3D = 6026040,  soldBy = {258181}, requirement = { type = "renown", faction = "Prey", level = 6 }, source =  "vendor"} -- Stonecarved Sin'dorei Jar
DVD.ActiveItems[278148] = { decorID = 25287, model3D = 6009493,  soldBy = {258181}, requirement = { type = "renown", faction = "Prey", level = 7 }, source =  "vendor"} -- Adorned Sin'dorei Satchel
DVD.ActiveItems[278151] = { decorID = 25279, model3D = 6005299,  soldBy = {258181}, requirement = { type = "renown", faction = "Prey", level = 9 }, source =  "vendor"} -- Hanging Blood Knights Shield
end

do -- 🏪 VENDOR NPC: 258181 (Construct Ali'a)
DVD.ActiveItems[265794] = { decorID = 17518, model3D = 7302391, soldBy = {258181}, source = "vendor" } -- Preyseeker's Plinth
DVD.ActiveItems[265795] = { decorID = 17519, model3D = 7302392, soldBy = {258181}, source = "vendor" } -- Preyseeker's Ornate Plinth
end

do--	🏪 VENDOR NPC: 85932 Vindicator Nuurem Council of Exarchs QuarterMaster
DVD.ActiveItems[285179] = { decorID = 30255, model3D = 8344060, soldBy = {85932}, source = "vendor" } -- Ritual Embaari Arch
end

do--	🏪 VENDOR NPC: 156822 Mistress Mihaela Court of Harvesters Quartermaster
DVD.ActiveItems[284562] = { decorID = 28343, model3D = 3257686, soldBy = {156822}, source = "vendor" } -- Nathrian Window
DVD.ActiveItems[284570] = { decorID = 28341, model3D = 3257685, soldBy = {156822}, source = "vendor" } -- Small Darkhaven Window
DVD.ActiveItems[284558] = { decorID = 28531, model3D = 2981871, soldBy = {156822}, source = "vendor" } -- Sinner's Gibbet
DVD.ActiveItems[284560] = { decorID = 28532, model3D = 2981872, soldBy = {156822}, source = "vendor" } -- Revendreth Sinner's Prison
end

do--	🏪 VENDOR NPC: 158556 Aithlyn Wild Hunt Quartermaster 
DVD.ActiveItems[283265] = { decorID = 28547, model3D = 3038709, soldBy = {158556}, source = "vendor" } -- Fae Lantern Blossom
DVD.ActiveItems[283376] = { decorID = 28538, model3D = 3025782, soldBy = {158556}, source = "vendor" } -- Leaning Wildgrove Tree
DVD.ActiveItems[283345] = { decorID = 28539, model3D = 3033637, soldBy = {158556}, source = "vendor" } -- Hanging Wildseed
DVD.ActiveItems[283271] = { decorID = 28634, model3D = 3095233, soldBy = {158556}, source = "vendor" } -- Blooming Celestial Dreamleaf
DVD.ActiveItems[283275] = { decorID = 28565, model3D = 3113681, soldBy = {158556}, source = "vendor" } -- Small Shimmering Moonvine
DVD.ActiveItems[283283] = { decorID = 28570, model3D = 3204231, soldBy = {158556}, source = "vendor" } -- Fae Moonbough Cocoon
DVD.ActiveItems[283370] = { decorID = 28543, model3D = 3036150, soldBy = {158556}, source = "vendor" } -- Fae Moonbough Gate

end

do--	🏪 VENDOR NPC: 160470 Adjutant Nikos Ascended quartermaster
DVD.ActiveItems[284538] = { decorID = 28579, model3D = 3862269, soldBy = {160470}, source = "vendor" } -- Anima-Powered Kyrian Oven
DVD.ActiveItems[284550] = { decorID = 28578, model3D = 3755695, soldBy = {160470}, source = "vendor" } -- Ornate Kyrian Glass Platform
end

do--	🏪 VENDOR NPC: 173003 Nalcorn Talsen Undying Army quartermaster
DVD.ActiveItems[284498] = { decorID = 28559, model3D = 3058263, soldBy = {173003}, source = "vendor" } -- Maldraxxi Anima Crystal
DVD.ActiveItems[284506] = { decorID = 28546, model3D = 3036652, soldBy = {173003}, source = "vendor" } -- Suspended Lich Scroll
end

do--	🏪 VENDOR NPC: 266188 Estella Archtender Aquir Research Enclave Faction , requirement = { type = "renown", faction = "The Singularity", level = 5 }
DVD.ActiveItems[275873] = { decorID = 25305, model3D = 3026077, soldBy = {266188}, source = "vendor" } -- Dormant Brood Egg
DVD.ActiveItems[275869] = { decorID = 25303, model3D = 3022829, soldBy = {266188}, source = "vendor" } -- Nourished Brood Eggs
DVD.ActiveItems[275879] = { decorID = 25306, model3D = 3028253, soldBy = {266188}, source = "vendor" } -- Dormant Brood Egg Cluster
DVD.ActiveItems[275867] = { decorID = 25302, model3D = 3022828, soldBy = {266188}, source = "vendor" } -- Nourished Brood Egg Cluster
DVD.ActiveItems[275871] = { decorID = 25304, model3D = 3026076, soldBy = {266188}, source = "vendor" } -- Dormant Clutch of Brood Eggs
DVD.ActiveItems[275865] = { decorID = 25301, model3D = 3022827, soldBy = {266188}, source = "vendor" } -- Nourished Clutch of Brood Eggs

end

do -- 	🏪 VENDOR NPC: 49877 (Captain Lancy Revshon) and 955 Sergeant De Vries 
DVD.ActiveItems[284223] = { decorID = 27217, model3D = 189908, soldBy = {49877, 955}, source = "vendor" } -- "Pride of Stormwind" Statue

end

do--	🏪 VENDOR NPC: 127120 Vindicator Jaelaana Army of Light Emissary
DVD.ActiveItems[282156] = { decorID = 28445, model3D = 1687905, soldBy = {127120}, source = "vendor" } -- Reinforced Empyrium Tile
DVD.ActiveItems[282130] = { decorID = 28432, model3D = 1608754, soldBy = {127120}, source = "vendor" } -- Standing Argunite Lamp
DVD.ActiveItems[282128] = { decorID = 28431, model3D = 1608447, soldBy = {127120}, source = "vendor" } -- Argunite Sconce
DVD.ActiveItems[282142] = { decorID = 28438, model3D = 1616780, soldBy = {127120}, source = "vendor" } -- Gleaming Lightforged Grindstone
DVD.ActiveItems[282134] = { decorID = 28434, model3D = 1616776, soldBy = {127120}, source = "vendor" } -- Argunite Crystal Storage
DVD.ActiveItems[282146] = { decorID = 28440, model3D = 1684201, soldBy = {127120}, source = "vendor" } -- Lightforged Control Console
DVD.ActiveItems[282122] = { decorID = 28428, model3D = 1608202, soldBy = {127120}, source = "vendor" } -- Gilded Stonework Altar
DVD.ActiveItems[282111] = { decorID = 27824, model3D = 1608204, soldBy = {127120}, source = "vendor" } -- Hanging Lightforged Standard
end

do--	🏪 VENDOR NPC: 135804 Hoarder Jena  Voldunai Emissary
DVD.ActiveItems[283365] = { decorID = 27255, model3D = 893038, soldBy = {135804}, source = "vendor" } -- Caravan Smith's Anvil
DVD.ActiveItems[283289] = { decorID = 28471, model3D = 1674747, soldBy = {135804}, source = "vendor" } -- Nomad's Steel Lantern
DVD.ActiveItems[283323] = { decorID = 28466, model3D = 1674742, soldBy = {135804}, source = "vendor" } -- Nomad's Wooden Lamppost
DVD.ActiveItems[283317] = { decorID = 28481, model3D = 1675015, soldBy = {135804}, source = "vendor" } -- Reinforced Nomad's Makeshift Barricade
DVD.ActiveItems[283305] = { decorID = 28465, model3D = 1674725, soldBy = {135804}, source = "vendor" } -- Fortified Nomad's Makeshift Barricade
DVD.ActiveItems[283279] = { decorID = 28464, model3D = 1674724, soldBy = {135804}, source = "vendor" } -- Damaged Nomad's Makeshift Barricade
DVD.ActiveItems[283297] = { decorID = 28508, model3D = 2012204, soldBy = {135804}, source = "vendor" } -- Vulpera Postbox
DVD.ActiveItems[283319] = { decorID = 28498, model3D = 1859160, soldBy = {135804}, source = "vendor" } -- Vacant Buzzard Roost
DVD.ActiveItems[283277] = { decorID = 28463, model3D = 1674720, soldBy = {135804}, source = "vendor" } -- Wooden Vulpera Caravan
end

do--	🏪 VENDOR NPC: 188623 Samia Inkling  Sabellian Quartermaster
DVD.ActiveItems[284579] = { decorID = 28111, model3D = 3920792, soldBy = {188623}, source = "vendor" } -- Obsidian Lava Pool
end


end


end)(...);

-- ------------------------------------------------------------
-- SECTION: Data/ActiveItems_Achievements.lua
-- ------------------------------------------------------------
(function(...)
-- ============================================================
-- Decor Vendor Data
-- Expansions/ActiveItems.lua
-- Combined ActiveItems database
--minInterface = 120007
-- ============================================================
-- Total Compiled Items: 2121
--1442 sold by

local addonName, DVD = ...

DVD.ActiveItems = DVD.ActiveItems or {}

do -- 🏪 VENDOR NPC: 2483 (Jacquilina Dramet)
DVD.ActiveItems[248808] = { decorID = 4841, model3D = 6924248, soldBy = {2483}, source = "achievement", noxp = true } -- Nesingwary Mounted Elk Head
end

do -- 🏪 VENDOR NPC: 23995 (Axle)
DVD.ActiveItems[244852] = { decorID = 1674, model3D = 6927099, soldBy = {23995}, source = "achievement", noxp = true } -- Head of the Broodmother
end

do -- 🏪 VENDOR NPC: 28038 (Purser Boulian)
DVD.ActiveItems[248807] = { decorID = 4839, model3D = 6924247, soldBy = {28038}, source = "achievement", noxp = true } -- Nesingwary Mounted Shoveltusk Head
end

do -- 🏪 VENDOR NPC: 45417 (Fiona) 142115 (Fiona)
DVD.ActiveItems[248796] = { decorID = 4813, model3D = 660974, soldBy = {45417, 142115}, source = "achievement", noxp = true } -- Goldshire Food Cart
end

do -- 🏪 VENDOR NPC: 62088 (Lali the Assistant)
DVD.ActiveItems[245332] = { decorID = 767, model3D = 6717972, soldBy = {62088}, source = "achievement", noxp = true } -- Tome of Silvermoon Intrigue
DVD.ActiveItems[257351] = { decorID = 11453, model3D = 1354768, soldBy = {62088}, source = "achievement", noxp = true } -- Tale of the Penultimate Lich King
DVD.ActiveItems[257354] = { decorID = 11456, model3D = 5916218, soldBy = {62088}, source = "achievement", noxp = true } -- Scroll of K'aresh's Fall
DVD.ActiveItems[257355] = { decorID = 11457, model3D = 5916220, soldBy = {62088}, source = "achievement", noxp = true } -- Tome of the Survivor
DVD.ActiveItems[271971] = { decorID = 21857, model3D = 8123480, soldBy = {62088}, source = "achievement", noxp = true } -- Tome of Kings
end

do -- 🏪 VENDOR NPC: 87775 (Ruuan the Seer)
DVD.ActiveItems[258740] = { decorID = 12200, model3D = 965917, soldBy = {87775}, source = "achievement" } -- Glorious Pendant of Rukhmar
end

do -- 🏪 VENDOR NPC: 105333 (Val'zuun) Legion Remix 
DVD.ActiveItems[250307] = { decorID = 7610, model3D = 7150661, soldBy = {105333}, source = "achievement", noxp = true } -- Tome of the Corrupt
DVD.ActiveItems[250402] = { decorID = 7620, model3D = 1102771, soldBy = {105333}, source = "achievement", noxp = true } -- Vrykul Lord's Throne
DVD.ActiveItems[250403] = { decorID = 7621, model3D = 1310272, soldBy = {105333}, source = "achievement", noxp = true } -- Legion's Holo-Communicator
DVD.ActiveItems[250404] = { decorID = 7622, model3D = 7216246, soldBy = {105333}, source = "achievement" } -- Hanging Felsteel Chain
DVD.ActiveItems[250405] = { decorID = 7623, model3D = 7216248, soldBy = {105333}, source = "achievement", noxp = true } -- Legion's Fel Torch
DVD.ActiveItems[250406] = { decorID = 7624, model3D = 7216249, soldBy = {105333}, source = "achievement", noxp = true } -- Corruption Pit
DVD.ActiveItems[250407] = { decorID = 7625, model3D = 7240009, soldBy = {105333}, source = "achievement", noxp = true } -- Legion's Fel Brazier
DVD.ActiveItems[250622] = { decorID = 7658, model3D = 7240011, soldBy = {105333}, source = "achievement" } -- Vertical Felsteel Chain
DVD.ActiveItems[250689] = { decorID = 7686, model3D = 1308148, soldBy = {105333}, source = "achievement", noxp = true } -- Legion Torture Rack
DVD.ActiveItems[250690] = { decorID = 7687, model3D = 1338587, soldBy = {105333}, source = "achievement", noxp = true } -- Eredar Lord's Fel Torch
DVD.ActiveItems[250693] = { decorID = 7690, model3D = 7150660, soldBy = {105333}, source = "achievement", noxp = true } -- Altar of the Corrupted Flames
DVD.ActiveItems[251778] = { decorID = 8810, model3D = 1119129, soldBy = {105333}, source = "achievement", noxp = true } -- Sentinel's Moonwing Gaze
DVD.ActiveItems[251779] = { decorID = 8811, model3D = 7216247, soldBy = {105333}, source = "achievement" } -- Fel Fountain
DVD.ActiveItems[252753] = { decorID = 9165, model3D = 1349995, soldBy = {105333}, source = "achievement", noxp = true } -- Demonic Storage Chest
DVD.ActiveItems[256677] = { decorID = 11278, model3D = 1307161, soldBy = {105333}, source = "achievement", noxp = true } -- Large Legion Candle
DVD.ActiveItems[256678] = { decorID = 11279, model3D = 1307162, soldBy = {105333}, source = "achievement", noxp = true } -- Small Legion Candle
DVD.ActiveItems[258299] = { decorID = 11942, model3D = 7240010, soldBy = {105333}, source = "achievement", noxp = true } -- Hanging Felsteel Cage
end

do -- 🏪 VENDOR NPC: 108017 (Torv Dubstomp)
DVD.ActiveItems[245460] = { decorID = 1307, model3D = 1402222, soldBy = {108017}, source = "achievement", noxp = true } -- Skyhorn Storage Chest
DVD.ActiveItems[256913] = { decorID = 11315, model3D = 1319084, soldBy = {108017}, source = "achievement", noxp = true } -- Tauren Jeweler's Roller
DVD.ActiveItems[257721] = { decorID = 11751, model3D = 1255415, soldBy = {108017}, source = "achievement", noxp = true } -- Skyhorn Arrow Kite
end

do -- 🏪 VENDOR NPC: 108537 (Crafty Palu)
DVD.ActiveItems[258223] = { decorID = 11909, model3D = 1095305, soldBy = {108537}, source = "achievement", noxp = true } -- Murloc's Wind Chimes
end

do -- 🏪 VENDOR NPC: 112401 (Meridelle Lightspark)
DVD.ActiveItems[250790] = { decorID = 7822, model3D = 7240006, soldBy = {112401}, source = "achievement", noxp = true } -- Replica Altar of Light and Shadow
DVD.ActiveItems[250791] = { decorID = 7823, model3D = 7240007, soldBy = {112401}, source = "achievement" } -- Replica Word of the Conclave
DVD.ActiveItems[250792] = { decorID = 7824, model3D = 7240008, soldBy = {112401}, source = "achievement" } -- Scroll of the Conclave
DVD.ActiveItems[251636] = { decorID = 8768, model3D = 1339273, soldBy = {112401}, source = "achievement" } -- Netherlight Command Map
end

do -- 🏪 VENDOR NPC: 148924 (Provisioner Mukra)

DVD.ActiveItems[245476] = { decorID = 937, model3D = 2481224, soldBy = {148924}, source = "achievement", noxp = true } -- Large Forsaken War Tent
end

do -- 🏪 VENDOR NPC: 152194 (MOTHER)
DVD.ActiveItems[247667] = { decorID = 3837, model3D = 1934697, soldBy = {152194}, source = "achievement" } -- MOTHER's Titanic Brazier
DVD.ActiveItems[247668] = { decorID = 3838, model3D = 3074885, soldBy = {152194}, source = "achievement" } -- N'Zoth's Captured Eye
end

do -- 🏪 VENDOR NPC: 162804 (Ve'nari)
DVD.ActiveItems[248125] = { decorID = 4181, model3D = 7134869, soldBy = {162804}, source = "achievement", noxp = true } -- Portal to Damnation
end

do -- 🏪 VENDOR NPC: 199605 (Evantkis)
DVD.ActiveItems[248124] = { decorID = 4180, model3D = 7134811, soldBy = {199605}, source = "achievement", noxp = true } -- The Great Hoard
end

do -- 🏪 VENDOR NPC: 209220 (Ironus Coldsteel)
DVD.ActiveItems[248105] = { decorID = 4161, model3D = 3886996, soldBy = {209220}, source = "achievement", noxp = true } -- Valdrakken Sconce
end

do -- 🏪 VENDOR NPC: 218202 (Thripps)
DVD.ActiveItems[246866] = { decorID = 2532, model3D = 5007024, soldBy = {218202}, source = "achievement", noxp = true } -- Kaheti Scribe's Records
end

do -- 🏪 VENDOR NPC: 219318 (Jorid)
DVD.ActiveItems[246867] = { decorID = 2533, model3D = 5464689, soldBy = {219318}, source = "achievement", noxp = true } -- Tome of Earthen Directives
end

do -- 🏪 VENDOR NPC: 216888 (Samantha Buckley) 211065 (Marie Allen)
DVD.ActiveItems[245520] = { decorID = 857, model3D = 304638, soldBy = {216888, 211065}, source = "achievement", noxp = true } -- Gilnean Celebration Keg
end

do -- 🏪 VENDOR NPC: 241451 (Eriden)
DVD.ActiveItems[263998] = { decorID = 15403, model3D = 6049335, soldBy = {241451}, source = "achievement" } -- Midnight Blacksmith's Shop Sign
end

do -- 🏪 VENDOR NPC: 241453 (Yatheon)
DVD.ActiveItems[264001] = { decorID = 15406, model3D = 6049339, soldBy = {241453}, source = "achievement" } -- Midnight Engineer's Shop Sign
end

do -- 🏪 VENDOR NPC: 243350 (Lyna)
DVD.ActiveItems[264000] = { decorID = 15405, model3D = 6049337, soldBy = {243350}, source = "achievement" } -- Midnight Enchanter's Shop Sign
end

do -- 🏪 VENDOR NPC: 243353 (Deynna)
DVD.ActiveItems[264174] = { decorID = 15459, model3D = 6049357, soldBy = {243353}, source = "achievement" } -- Midnight Tailor's Shop Sign
end

do -- 🏪 VENDOR NPC: 243359 (Melaris)
DVD.ActiveItems[263997] = { decorID = 15402, model3D = 6049331, soldBy = {243359}, source = "achievement" } -- Midnight Alchemist's Shop Sign
end

do -- 🏪 VENDOR NPC: 243555 (Lelorian)
DVD.ActiveItems[264004] = { decorID = 15409, model3D = 6049345, soldBy = {243555}, source = "achievement" } -- Midnight Scribe's Shop Sign
end

do -- 🏪 VENDOR NPC: 252345 (Pearl Barlow)
DVD.ActiveItems[245271] = { decorID = 1704, model3D = 6905476, soldBy = {252345}, source = "achievement", noxp = true } -- Old Salt's Fireplace
DVD.ActiveItems[252653] = { decorID = 9140, model3D = 7301003, soldBy = {252345}, source = "achievement", noxp = true } -- Tiragarde Treasure Chest
DVD.ActiveItems[252654] = { decorID = 9141, model3D = 7301012, soldBy = {252345}, source = "achievement", noxp = true } -- Proudmoore Green Drape

end

do -- 🏪 VENDOR NPC: 235621 (Ando the Gat)
DVD.ActiveItems[245302] = { decorID = 1121, model3D = 5933736, soldBy = {235621}, source = "achievement" } -- Gallagio L.U.C.K. Spinner
end

do -- 🏪 VENDOR NPC: 251911 (Stacks Topskimmer) 231409 (Smaks Topskimmer)
DVD.ActiveItems[245324] = { decorID = 1271, model3D = 5788117, soldBy = {251911}, source = "achievement", noxp = true } -- Rocket-Powered Fountain
DVD.ActiveItems[257353] = { decorID = 11455, model3D = 5160932, soldBy = {251911}, source = "achievement", noxp = true } -- Drained Dark Heart of Galakrond
end

do -- 🏪 VENDOR NPC: 252910 (Garnett)
DVD.ActiveItems[252757] = { decorID = 9169, model3D = 5389584, soldBy = {252910}, source = "achievement", noxp = true } -- Boulder Springs Recliner
DVD.ActiveItems[253023] = { decorID = 9181, model3D = 4904552, soldBy = {252910}, source = "achievement", noxp = true } -- Rambleshire Resting Platform
DVD.ActiveItems[253037] = { decorID = 9185, model3D = 4906427, soldBy = {252910}, source = "achievement", noxp = true } -- Dornogal Brazier
DVD.ActiveItems[253163] = { decorID = 9237, model3D = 4896167, soldBy = {252910}, source = "achievement", noxp = true } -- Fallside Storage Tent
DVD.ActiveItems[253038] = { decorID = 9186, model3D = 5140152, soldBy = {252910}, source = "quest", noxp = true } -- Dornogal Hanging Lantern
DVD.ActiveItems[252756] = { decorID = 9168, model3D = 5335168, soldBy = {252910}, source = "quest", noxp = true } -- Stonelight Countertop
DVD.ActiveItems[253034] = { decorID = 9182, model3D = 4860713, soldBy = {252910}, source = "quest", noxp = true } -- Fallside Lantern
end

do -- 🏪 VENDOR NPC: 252969 (Jocenna)
DVD.ActiveItems[245448] = { decorID = 752, model3D = 1399648, soldBy = {252969}, source = "achievement", noxp = true } -- "Night on the Jeweled Estate" Painting
DVD.ActiveItems[247843] = { decorID = 3982, model3D = 1361683, soldBy = {252969}, source = "achievement", noxp = true } -- Deluxe Suramar Sleeper
end

do -- 🏪 VENDOR NPC: 253086 (Jolinth)
DVD.ActiveItems[248656] = { decorID = 4482, model3D = 7141936, soldBy = {253086}, source = "achievement", noxp = true } -- Dragon's Hoard Chest
end

do -- 🏪 VENDOR NPC: 254606 (Joruh) 254603 (Riica) 219217 (Velerd)
DVD.ActiveItems[247727] = { decorID = 3867, model3D = 414219, soldBy = {254606}, source = "achievement" } -- Iron Dragonmaw Gate
DVD.ActiveItems[247740] = { decorID = 3880, model3D = 603539, soldBy = {254603, 254606}, source = "achievement" } -- Kotmogu Pedestal
DVD.ActiveItems[247741] = { decorID = 3881, model3D = 604187, soldBy = {254603, 254606}, source = "achievement" } -- Kotmogu Orb of Power
DVD.ActiveItems[247744] = { decorID = 3884, model3D = 2353834, soldBy = {254603}, source = "achievement" } -- Alliance Dueling Flag
DVD.ActiveItems[247745] = { decorID = 3885, model3D = 2353835, soldBy = {254606}, source = "achievement", noxp = true } -- Horde Dueling Flag
DVD.ActiveItems[247746] = { decorID = 3886, model3D = 2490318, soldBy = {254603}, source = "achievement" } -- Silverwing Sentinels Flag
DVD.ActiveItems[247747] = { decorID = 3887, model3D = 2490319, soldBy = {254606}, source = "achievement" } -- Warsong Outriders Flag
DVD.ActiveItems[247750] = { decorID = 3890, model3D = 5770750, soldBy = {254603, 254606, 219217}, source = "achievement" } -- Deephaul Crystal
DVD.ActiveItems[247756] = { decorID = 3893, model3D = 199687, soldBy = {254603, 254606}, source = "achievement", noxp = true } -- Challenger's Dueling Flag
DVD.ActiveItems[247757] = { decorID = 3894, model3D = 200268, soldBy = {254603}, source = "achievement" } -- Alliance Battlefield Banner
DVD.ActiveItems[247758] = { decorID = 3895, model3D = 200273, soldBy = {254603}, source = "achievement" } -- Fortified Alliance Banner
DVD.ActiveItems[247759] = { decorID = 3896, model3D = 200276, soldBy = {254606}, source = "achievement" } -- Horde Battlefield Banner
DVD.ActiveItems[247760] = { decorID = 3897, model3D = 200281, soldBy = {254606}, source = "achievement" } -- Fortified Horde Banner
DVD.ActiveItems[247761] = { decorID = 3898, model3D = 200283, soldBy = {254603, 254606}, source = "achievement", noxp = true } -- Uncontested Battlefield Banner
DVD.ActiveItems[247762] = { decorID = 3899, model3D = 200301, soldBy = {254603, 254606}, source = "achievement" } -- Netherstorm Battlefield Flag
DVD.ActiveItems[247763] = { decorID = 3900, model3D = 200305, soldBy = {254603, 254606}, source = "achievement" } -- Berserker's Empowerment
DVD.ActiveItems[247765] = { decorID = 3902, model3D = 200308, soldBy = {254603, 254606}, source = "achievement" } -- Healer's Empowerment
DVD.ActiveItems[247766] = { decorID = 3903, model3D = 200309, soldBy = {254603, 254606}, source = "achievement" } -- Runner's Empowerment
DVD.ActiveItems[247768] = { decorID = 3905, model3D = 660744, soldBy = {254603, 254606}, source = "achievement" } -- Guardian's Empowerment
DVD.ActiveItems[247769] = { decorID = 3906, model3D = 1586378, soldBy = {254603, 254606}, source = "achievement" } -- Chaotic Empowerment
DVD.ActiveItems[247770] = { decorID = 3907, model3D = 1588459, soldBy = {254603, 254606}, source = "achievement" } -- Mysterious Empowerment
DVD.ActiveItems[253170] = { decorID = 9244, model3D = 5278833, soldBy = {254603, 254606, 219217}, source = "achievement" } -- Earthen Contender's Target
DVD.ActiveItems[256896] = { decorID = 11296, model3D = 304027, soldBy = {254603, 254606}, source = "achievement", noxp = true } -- Smoke Lamppost
end

do -- 🏪 VENDOR NPC: 254944 (Tajaka Sawtusk)
DVD.ActiveItems[256925] = { decorID = 11325, model3D = 6125173, soldBy = {254944}, source = "achievement"} -- Amani Spearhunter's Spit
DVD.ActiveItems[264335] = { decorID = 15573, model3D = 6163851, soldBy = {254944}, source = "achievement"} -- Colossal Amani Stone Visage

end

do -- 🏪 VENDOR NPC: 255095 (Kuvahn)
DVD.ActiveItems[264173] = { decorID = 15458, model3D = 6049356, soldBy = {255095}, source = "achievement"} -- Midnight Skinner's Shop Sign
end

do -- 🏪 VENDOR NPC: 255098 (Jan'zel)
DVD.ActiveItems[264006] = { decorID = 15411, model3D = 6049354, soldBy = {255098}, source = "achievement" } -- Midnight Leatherworker's Shop Sign
end

do -- 🏪 VENDOR NPC: 255114 (Maku)
DVD.ActiveItems[264259] = { decorID = 15494, model3D = 6252866, soldBy = {255114}, source = "achievement", noxp = true } -- On'ohia's Call
DVD.ActiveItems[264266] = { decorID = 15501, model3D = 6718307, soldBy = {255114}, source = "achievement", noxp = true } -- Lightbloom Moss Mound
DVD.ActiveItems[265792] = { decorID = 17516, model3D = 6851751, soldBy = {255114}, source = "achievement", noxp = true } -- Fungarian Vine Fence
end

do -- 🏪 VENDOR NPC: 256026 (Irodalmin)
DVD.ActiveItems[264003] = { decorID = 15408, model3D = 6049344, soldBy = {256026}, source = "achievement", noxp = true } -- Midnight Herbalist's Shop Sign
end


do -- 🏪 VENDOR NPC: 257914 (Quelis)
DVD.ActiveItems[263999] = { decorID = 15404, model3D = 6049336, soldBy = {257914}, source = "achievement" } -- Midnight Cook's Shop Sign
end

do -- 🏪 VENDOR NPC: 258480 (Amwa'ana)
DVD.ActiveItems[264005] = { decorID = 15410, model3D = 6049346, soldBy = {258480}, source = "achievement" } -- Midnight Jewelcrafter's Shop Sign
end

do -- 🏪 VENDOR NPC: 258507 (Mowaia)
DVD.ActiveItems[264002] = { decorID = 15407, model3D = 6049340, soldBy = {258507}, source = "achievement" } -- Midnight Fisher's Shop Sign
end

do -- 🏪 VENDOR NPC: 258540 (Hawli)
DVD.ActiveItems[264172] = { decorID = 15457, model3D = 6049355, soldBy = {258540}, source = "achievement", noxp = true } -- Midnight Miner's Shop Sign
end

do -- 🏪 VENDOR NPC: 259864 (Sathren Azuredawn)
DVD.ActiveItems[251909] = { decorID = 8872, model3D = 6050866, soldBy = {259864}, source = "achievement", noxp = true } -- Eversong Feast Platter
DVD.ActiveItems[254773] = { decorID = 10542, model3D = 7241260, soldBy = {259864}, source = "achievement", noxp = true } -- "Eversong Lantern" Painting
DVD.ActiveItems[257367] = { decorID = 11470, model3D = 7338839, soldBy = {259864}, source = "achievement", noxp = true } -- Silvermoon Energy Focus

end

do -- 🏪 VENDOR NPC: 259922 (Void Researcher Aemely)
DVD.ActiveItems[264493] = { decorID = 15757, model3D = 6391989, soldBy = {259922}, source = "achievement", noxp = true } -- Opened Domanaar Storage Crate
DVD.ActiveItems[264656] = { decorID = 15890, model3D = 6700992, soldBy = {259922}, source = "achievement", noxp = true } -- Void Elf Weapon Rack
end

do -- 🏪 VENDOR NPC: 265581 (Zuronar)
DVD.ActiveItems[276321] = { decorID = 25564, model3D = 7115733, soldBy = {265581}, source = "achievement"} -- Luminant Defender's Golden Barricade
DVD.ActiveItems[276318] = { decorID = 25565, model3D = 7115754, soldBy = {265581}, source = "achievement"} -- Luminant Soldier's War Banner
DVD.ActiveItems[267211] = { decorID = 18802, model3D = 7319865, soldBy = {265581}, source = "achievement"} -- Luminant Scout's Golden Fence
DVD.ActiveItems[276316] = { decorID = 25566, model3D = 7320163, soldBy = {265581}, source = "achievement" } -- Lightveil's Transport Pad
DVD.ActiveItems[276429] = { decorID = 25665, model3D = 1662222, soldBy = {265581}, source = "achievement" } -- Grand Artificer's Lightforged Console
DVD.ActiveItems[276432] = { decorID = 25664, model3D = 1590817, soldBy = {265581}, source = "achievement" } -- De-Powered Lightforged Siegebreaker
end

do -- 🏪 VENDOR NPC: 270399 (Firetender Zab'ni)
DVD.ActiveItems[263873] = { decorID = 15283, model3D = 6075561, soldBy = {270399}, source = "achievement"} -- Amani Forge
DVD.ActiveItems[248962] = { decorID = 5130, model3D = 6163853, soldBy = {270399}, source =  "achievement"} -- Mysterious Voodoo Mask
end



do -- 🏪 VENDOR NPC: 103693 (Outfitter Reynolds)
DVD.ActiveItems[248011] = { decorID = 4042, model3D = 1315073, soldBy = {103693}, source = "achievement", noxp = true } -- Trueshot Skeletal Dragon Head
DVD.ActiveItems[250125] = { decorID = 5890, model3D = 1276980, soldBy = {103693}, source = "achievement", noxp = true } -- Replica Altar of the Eternal Hunt
DVD.ActiveItems[250126] = { decorID = 5891, model3D = 7233609, soldBy = {103693}, source = "achievement" } -- Unseen Path Archer's Gallery
DVD.ActiveItems[250127] = { decorID = 5892, model3D = 7233610, soldBy = {103693}, source = "achievement", noxp = true } -- Replica Tales of the Hunt
end

do -- 🏪 VENDOR NPC: 112434 (Gigi Gigavoid)
DVD.ActiveItems[248940] = { decorID = 5117, model3D = 1277582, soldBy = {112434}, source = "achievement", noxp = true } -- Replica Felblood Altar
DVD.ActiveItems[248960] = { decorID = 5128, model3D = 6877678, soldBy = {112434}, source = "achievement", noxp = true } -- Dreadscar Dais
DVD.ActiveItems[256907] = { decorID = 11307, model3D = 1125315, soldBy = {112434}, source = "achievement", noxp = true } -- Replica Tome of Blighted Implements
DVD.ActiveItems[264242] = { decorID = 15477, model3D = 7506478, soldBy = {112434}, source = "achievement" } -- Dreadscar Battle Planning Map
end

do -- 🏪 VENDOR NPC: 112407 (Falara Nightsong) 93550 (Quartermaster Ozorg)
DVD.ActiveItems[249690] = { decorID = 5575, model3D = 6892689, soldBy = {112407, 93550}, source = "achievement", noxp = true } -- Replica Tome of Fel Secrets
end

do -- 🏪 VENDOR NPC: 112407 (Falara Nightsong)
DVD.ActiveItems[249457] = { decorID = 5525, model3D = 1260635, soldBy = {112407}, source = "achievement", noxp = true } -- Replica Cursed Forge of the Nathrezim
DVD.ActiveItems[249459] = { decorID = 5527, model3D = 1301086, soldBy = {112407}, source = "achievement", noxp = true } -- Illidari Glaiverest
DVD.ActiveItems[249518] = { decorID = 5555, model3D = 1321783, soldBy = {112407}, source = "achievement" } -- Fel Hammer Scouting Map
end

do -- 🏪 VENDOR NPC: 93550 (Quartermaster Ozorg)
DVD.ActiveItems[250112] = { decorID = 5879, model3D = 1338446, soldBy = {93550}, source = "achievement" } -- Ebon Blade Planning Map
DVD.ActiveItems[250115] = { decorID = 5882, model3D = 1355367, soldBy = {93550}, source = "achievement", noxp = true } -- Ebon Blade Weapon Rack
DVD.ActiveItems[250123] = { decorID = 5888, model3D = 6892693, soldBy = {93550}, source = "achievement", noxp = true } -- Replica Acherus Soul Forge
DVD.ActiveItems[260584] = { decorID = 14361, model3D = 7474233, soldBy = {93550}, source = "achievement", noxp = true } -- Replica Libram of the Dead
end

do -- 🏪 VENDOR NPC: 112338 (Caydori Brightstar)
DVD.ActiveItems[248942] = { decorID = 5119, model3D = 1323662, soldBy = {112338}, source = "achievement" } -- Five Dawns Planning Table
DVD.ActiveItems[248958] = { decorID = 5126, model3D = 6877675, soldBy = {112338}, source = "achievement" } -- Monastery Gong
DVD.ActiveItems[256679] = { decorID = 11280, model3D = 1324675, soldBy = {112338}, source = "achievement" } -- Replica Chronicle of Ages
DVD.ActiveItems[262619] = { decorID = 14644, model3D = 7483166, soldBy = {112338}, source = "achievement" } -- Replica Forge of the Roaring Mountain
end

do -- 🏪 VENDOR NPC: 100196 (Eadric the Pure)
DVD.ActiveItems[250230] = { decorID = 7571, model3D = 1247929, soldBy = {100196}, source = "achievement", noxp = true } -- Replica Altar of Ancient Kings
DVD.ActiveItems[250233] = { decorID = 7574, model3D = 1267045, soldBy = {100196}, source = "achievement" } -- Replica Libram of Ancient Kings
DVD.ActiveItems[250234] = { decorID = 7575, model3D = 1267052, soldBy = {100196}, source = "achievement", noxp = true } -- Sanctum of Light Candelabra
DVD.ActiveItems[250236] = { decorID = 7577, model3D = 1270418, soldBy = {100196}, source = "achievement" } -- Silver Hand Weapon Rack
end

do -- 🏪 VENDOR NPC: 112323 (Amurra Thistledew)
DVD.ActiveItems[250111] = { decorID = 5878, model3D = 1324674, soldBy = {112323}, source = "achievement", noxp = true } -- Replica Tome of the Ancients
DVD.ActiveItems[250134] = { decorID = 5898, model3D = 7233615, soldBy = {112323}, source = "achievement", noxp = true } -- Seed of Ages Cutting
DVD.ActiveItems[251013] = { decorID = 7873, model3D = 7233616, soldBy = {112323}, source = "achievement" } -- Cenarion Arch
DVD.ActiveItems[260581] = { decorID = 14358, model3D = 1108732, soldBy = {112323}, source = "achievement", noxp = true } -- Brazier of Elune
end

do -- 🏪 VENDOR NPC: 112318 (Flamesmith Lanying) 105986 (Kelsey Steelspark)
DVD.ActiveItems[257403] = { decorID = 11493, model3D = 366699, soldBy = {112318, 105986}, source = "achievement", noxp = true } -- Maelstrom Lava Lamp
end

do -- 🏪 VENDOR NPC: 112318 (Flamesmith Lanying) 
DVD.ActiveItems[250914] = { decorID = 7837, model3D = 1279203, soldBy = {112318}, source = "achievement" } -- Elemental Altar of the Maelstrom
DVD.ActiveItems[250915] = { decorID = 7838, model3D = 1323611, soldBy = {112318}, source = "achievement" } -- Replica Words of Wind and Earth
DVD.ActiveItems[251014] = { decorID = 7874, model3D = 7262794, soldBy = {112318}, source = "achievement" } -- Earthen Ring Scouting Map
end

do -- 🏪 VENDOR NPC: 105986 (Kelsey Steelspark)
DVD.ActiveItems[260776] = { decorID = 14461, model3D = 1345395, soldBy = {105986}, source = "achievement", noxp = true } -- Uncrowned Market Stall
DVD.ActiveItems[250786] = { decorID = 7818, model3D = 1305549, soldBy = {105986}, source = "achievement" } -- Uncrowned Planning Table
DVD.ActiveItems[250787] = { decorID = 7819, model3D = 1337146, soldBy = {105986}, source = "achievement" } -- Replica Crucible of the Uncrowned
DVD.ActiveItems[250788] = { decorID = 7820, model3D = 1338498, soldBy = {105986}, source = "achievement", noxp = true } -- Stolen Copy of the Blood Ledger
end

do -- 🏪 VENDOR NPC: 112392 (Quartermaster Durnolf)
DVD.ActiveItems[249458] = { decorID = 5526, model3D = 1300920, soldBy = {112392}, source = "achievement" } -- Replica Forge of Odyn
DVD.ActiveItems[249461] = { decorID = 5529, model3D = 1450335, soldBy = {112392}, source = "achievement" } -- Skyhold War Table
DVD.ActiveItems[249466] = { decorID = 5534, model3D = 7155606, soldBy = {112392}, source = "achievement", noxp = true } -- Valarjar Shield Wall
DVD.ActiveItems[257396] = { decorID = 11486, model3D = 1325991, soldBy = {112392}, source = "achievement", noxp = true } -- Replica Saga of the Valarjar
end

do -- 🏪 VENDOR NPC: 112440 (Jackson Watkins)
DVD.ActiveItems[245429] = { decorID = 750, model3D = 964976, soldBy = {112440}, source = "achievement", noxp = true } -- Tirisgarde Book Tempest
DVD.ActiveItems[250131] = { decorID = 5895, model3D = 1315074, soldBy = {112440}, source = "achievement" } -- Tirisgarde War Map
DVD.ActiveItems[250306] = { decorID = 7609, model3D = 1311397, soldBy = {112440}, source = "achievement", noxp = true } -- Conjured Altar of the Guardian
DVD.ActiveItems[256674] = { decorID = 11275, model3D = 965217, soldBy = {112440}, source = "achievement", noxp = true } -- Conjured Archive of the Tirisgarde
end

do -- 🏪 VENDOR NPC: 251921 (Arcanist Peroleth)
DVD.ActiveItems[241062] = { decorID = 944, model3D = 2620664, soldBy = {251921}, source = "achievement", noxp = true } -- Lordaeron Rectangular Rug
DVD.ActiveItems[245463] = { decorID = 838, model3D = 2341255, soldBy = {251921}, source = "achievement", noxp = true } -- Lordaeron Banded Barrel
DVD.ActiveItems[245467] = { decorID = 837, model3D = 2341251, soldBy = {251921}, source = "achievement", noxp = true } -- Lordaeron Banded Crate
DVD.ActiveItems[245483] = { decorID = 933, model3D = 2351848, soldBy = {251921}, source = "achievement", noxp = true } -- Lordaeron Spiked Weapon Rack
end

do -- 🏪 VENDOR NPC: 252326 (T'lama)
DVD.ActiveItems[244325] = { decorID = 1417, model3D = 6877808, soldBy = {252326}, source = "achievement", noxp = true } -- Zuldazar Cook's Griddle
DVD.ActiveItems[244326] = { decorID = 1418, model3D = 6877810, soldBy = {252326}, source = "achievement", noxp = true } -- Zandalari Wall Shelf
DVD.ActiveItems[245487] = { decorID = 1175, model3D = 1597477, soldBy = {252326}, source = "achievement", noxp = true } -- Bookcase of Gonk
DVD.ActiveItems[245490] = { decorID = 1191, model3D = 1696757, soldBy = {252326}, source = "achievement", noxp = true } -- Dazar'alor Forge
DVD.ActiveItems[245494] = { decorID = 1185, model3D = 1922339, soldBy = {252326}, source = "achievement", noxp = true } -- Idol of Pa'ku, Master of Winds
DVD.ActiveItems[245497] = { decorID = 1188, model3D = 2432865, soldBy = {252326}, source = "achievement", noxp = true } -- Golden Loa's Altar
DVD.ActiveItems[245522] = { decorID = 1183, model3D = 7555186, soldBy = {252326}, source = "achievement", noxp = true } -- Grand Mask of Bwonsamdi, Loa of Graves
end

do -- 🏪 VENDOR NPC: 253067 (Silvrath) 193015 (Unatos)
DVD.ActiveItems[248104] = { decorID = 4160, model3D = 3883455, soldBy = {253067}, source = "achievement" } -- Pentagonal Stone Table
end

do -- 🏪 VENDOR NPC: 253235 (Dedric Sleetshaper) 50309 (Captain Stonehelm)
DVD.ActiveItems[245426] = { decorID = 1216, model3D = 1018949, soldBy = {253235}, source = "achievement" } -- Dark Iron Brazier
DVD.ActiveItems[256425] = { decorID = 11160, model3D = 7385422, soldBy = {253235}, source = "achievement", noxp = true } -- Shadowforge Stone Chair
end

do -- 🏪 VENDOR NPC: 253387 (Selfira Ambergrove) 106901 (Sylvia Hartshorn)
DVD.ActiveItems[245697] = { decorID = 1881, model3D = 1108752, soldBy = {253387}, source = "achievement", noxp = true } -- Shala'nir Feather Bed
DVD.ActiveItems[245703] = { decorID = 1887, model3D = 1349622, soldBy = {253387}, source = "achievement", noxp = true } -- Kaldorei Treasure Trove
end

do -- 🏪 VENDOR NPC: 255495 (Rae'ana)
DVD.ActiveItems[276083] = { decorID = 25307, model3D = 7940395, soldBy = {255495}, source = "achievement" } -- Sunstrider Omnium Simulacrum
end

do -- 🏪 VENDOR NPC: 258181 (Construct Ali'a)
DVD.ActiveItems[278369] = { decorID = 22145, model3D = 7808626, soldBy = {258181}, source =  "achievement"} -- Preyhunter's Scaled Effigy
DVD.ActiveItems[278372] = { decorID = 22146, model3D = 7808627, soldBy = {258181}, source =  "achievement"} -- Preyhunter's Fanged Effigy
DVD.ActiveItems[278376] = { decorID = 22148, model3D = 7808630, soldBy = {258181}, source =  "achievement"} -- Preyhunter's Terror Effigy
DVD.ActiveItems[278380] = { decorID = 24891, model3D = 7808629, soldBy = {258181}, source =  "achievement"} -- Preyhunter's Terror Bust
end

do -- 🏪 VENDOR NPC: 258181 (Construct Ali'a)
DVD.ActiveItems[265681] = { decorID = 17439, model3D = 7430522, soldBy = {258181}, source = "achievement" } -- Preyseeker's Magister Effigy
DVD.ActiveItems[265682] = { decorID = 17440, model3D = 7430523, soldBy = {258181}, source = "achievement" } -- Preyseeker's Tinker Effigy
DVD.ActiveItems[265683] = { decorID = 17441, model3D = 7430525, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Ethereal Effigy
DVD.ActiveItems[265684] = { decorID = 17442, model3D = 7430526, soldBy = {258181}, source = "achievement" } -- Preyseeker's Breaker Effigy
DVD.ActiveItems[265685] = { decorID = 17443, model3D = 7430527, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Amani Effigy
DVD.ActiveItems[265686] = { decorID = 17444, model3D = 7430529, soldBy = {258181}, source = "achievement" } -- Preyseeker's Rutaani Effigy
DVD.ActiveItems[265687] = { decorID = 17446, model3D = 7430530, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Vindicator Effigy
DVD.ActiveItems[265688] = { decorID = 17447, model3D = 7430531, soldBy = {258181}, source = "achievement" } -- Preyseeker's Consul Effigy
DVD.ActiveItems[265689] = { decorID = 17449, model3D = 7430532, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Executor Effigy
DVD.ActiveItems[265690] = { decorID = 17450, model3D = 7430533, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Knight-Errant Effigy
DVD.ActiveItems[265691] = { decorID = 17452, model3D = 7430534, soldBy = {258181}, source = "achievement" } -- Preyseeker's Wretched Effigy
DVD.ActiveItems[265692] = { decorID = 17453, model3D = 7430535, soldBy = {258181}, source = "achievement" } -- Preyseeker's Thornspeaker Effigy
DVD.ActiveItems[265694] = { decorID = 17454, model3D = 7430536, soldBy = {258181}, source = "achievement" } -- Preyseeker's Twilight Effigy
DVD.ActiveItems[265696] = { decorID = 17455, model3D = 7450031, soldBy = {258181}, source = "achievement" } -- Preyseeker's Magister Bust
DVD.ActiveItems[265697] = { decorID = 17456, model3D = 7450032, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Tinker Bust
DVD.ActiveItems[265698] = { decorID = 17457, model3D = 7450034, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Ethereal Bust
DVD.ActiveItems[265699] = { decorID = 17458, model3D = 7450035, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Breaker Bust
DVD.ActiveItems[265700] = { decorID = 17459, model3D = 7450036, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Amani Bust
DVD.ActiveItems[265701] = { decorID = 17460, model3D = 7450038, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Rutaani Bust
DVD.ActiveItems[265702] = { decorID = 17462, model3D = 7450039, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Vindicator Bust
DVD.ActiveItems[265703] = { decorID = 17464, model3D = 7450040, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Consul Bust
DVD.ActiveItems[265704] = { decorID = 17465, model3D = 7450041, soldBy = {258181}, source = "achievement" } -- Preyseeker's Executor Bust
DVD.ActiveItems[265705] = { decorID = 17467, model3D = 7450042, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Knight-Errant Bust
DVD.ActiveItems[265706] = { decorID = 17469, model3D = 7450043, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Wretched Bust
DVD.ActiveItems[265707] = { decorID = 17472, model3D = 7450044, soldBy = {258181}, source = "achievement" } -- Preyseeker's Thornspeaker Bust
DVD.ActiveItems[265708] = { decorID = 17474, model3D = 7450045, soldBy = {258181}, source = "achievement" } -- Preyseeker's Twilight Bust
DVD.ActiveItems[265796] = { decorID = 17520, model3D = 7430524, soldBy = {258181}, source = "achievement" } -- Preyseeker's Ren'dorei Effigy
DVD.ActiveItems[265797] = { decorID = 17521, model3D = 7430528, soldBy = {258181}, source = "achievement" } -- Preyseeker's Farstrider Effigy
DVD.ActiveItems[265798] = { decorID = 17522, model3D = 7450033, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Ren'dorei Bust
DVD.ActiveItems[265799] = { decorID = 17523, model3D = 7450037, soldBy = {258181}, source = "achievement", noxp = true } -- Preyseeker's Farstrider Bust
end

do -- 🏪 VENDOR NPC: 150716 (Stolen Royal Vendorbot)
DVD.ActiveItems[246479] = { decorID = 2322, model3D = 999909, soldBy = {150716}, source = "achievement" } -- Gnomish T.O.O.L.B.O.X.
DVD.ActiveItems[246483] = { decorID = 2326, model3D = 2745098, soldBy = {150716}, source = "achievement", noxp = true } -- Redundant Reclamation Rig
DVD.ActiveItems[246598] = { decorID = 2430, model3D = 1842466, soldBy = {150716}, source = "achievement" } -- Screw-Sealed Stembarrel
DVD.ActiveItems[246603] = { decorID = 2435, model3D = 2068146, soldBy = {150716}, source = "achievement", noxp = true } -- Gnomish Cog Stack
end

do -- 🏪 VENDOR NPC: 256828 (Dennia Silvertongue)  261231 (Tuuran)  261262 (Gabbi)
DVD.ActiveItems[281107] = { decorID = 28350, model3D = 8198437, soldBy = {256828, 261231, 261262}, source = "achievement",  noxp = true } -- BlizzCon Doormat
DVD.ActiveItems[260785] = { decorID = 14467, model3D = 7476464, soldBy = {256828, 261231, 261262}, source = "achievement", noxp = true } -- Miniature Replica Dark Portal
end

do -- 🏪 VENDOR NPC: 262880  272751 (Skull of Er'inye)
DVD.ActiveItems[279922] = { decorID = 25292, model3D = 7277155, soldBy = {272751}, source =  "achievement"} --Altar of Corrosion
end

do -- 🏪 VENDOR NPC: 256828 (Dennia Silvertongue)  261231 (Tuuran)  261262 (Gabbi)   GOAL 
DVD.ActiveItems[274731] = { decorID = 23706, model3D = 7845475, soldBy = { 256828, 261231, 261262}, source = "achievement", noxp = true } -- Prized Orb of Azeroth
DVD.ActiveItems[274734] = { decorID = 24193, model3D = 7845476, soldBy = { 256828, 261231, 261262}, source = "achievement", noxp = true } -- Framed Horde Pride
DVD.ActiveItems[274736] = { decorID = 24194, model3D = 7845477, soldBy = { 256828, 261231, 261262}, source = "achievement", noxp = true } -- Framed Alliance Pride
end

do--	🏪 VENDOR NPC: 274668 Curator IIlaris Bastion 
DVD.ActiveItems[284546] = { decorID = 28569, model3D = 3189119, soldBy = {274668}, source = "achievement" } -- Runic Kyrian Reliquary
end

do--Achievements
DVD.ActiveItems[282287] = { decorID = 26013, model3D = 1246563, source = "achievement" } -- Scarecrow Pepe
end

do--	🏪 VENDOR NPC: 175419 Lunelle Ardenweld
DVD.ActiveItems[283262] = { decorID = 28572, model3D = 3229538, soldBy = {175419}, source = "achievement"} -- Restored Night Fae Sigil
end

do--	🏪 VENDOR NPC: 127518 Adjutant Vortus argus
DVD.ActiveItems[282162] = { decorID = 28448, model3D = 1861600, soldBy = {127518}, source = "achievement"} -- Ceremonial Lightforged Standard
DVD.ActiveItems[281682] = { decorID = 27608, model3D = 1573324, soldBy = {127518}, source = "achievement" } -- Shielded Lightforged Pylon
end






















































end)(...);

-- ------------------------------------------------------------
-- SECTION: Data/ActiveItems_Promo.lua
-- ------------------------------------------------------------
(function(...)
-- ============================================================
-- Decor Vendor Data
-- Expansions/ActiveItems_Housing.lua
--minInterface = 120007
-- ============================================================
-- Total Compiled Items: 2121
--135 sources 
--97 sold by
local addonName, DVD = ...

DVD.ActiveItems = DVD.ActiveItems or {}

do -- 🏪 VENDOR NPC: 264056 (Disguised Decor Duel Vendor)
DVD.ActiveItems[268457] = { decorID = 19763, model3D = 7649379, soldBy = {264056}, source = "vendor" } -- Sin'dorei Tiffin-Style Lamp
DVD.ActiveItems[269613] = { decorID = 21079, model3D = 7705433, soldBy = {264056}, source = "vendor" } -- Sin'dorei Covered Cookpot
DVD.ActiveItems[269614] = { decorID = 21080, model3D = 7707246, soldBy = {264056}, source = "vendor" } -- Sin'dorei Open Cookpot
DVD.ActiveItems[269636] = { decorID = 21101, model3D = 7707245, soldBy = {264056}, source = "vendor" } -- Sin'dorei Cookpot Lid
DVD.ActiveItems[269641] = { decorID = 21106, model3D = 7705434, soldBy = {264056}, source = "vendor" } -- Sin'dorei Display Case
DVD.ActiveItems[271162] = { decorID = 21602, model3D = 7736337, soldBy = {264056}, source = "vendor" } -- Sin'dorei Garden Swing
DVD.ActiveItems[272441] = { decorID = 22006, model3D = 943646, soldBy = {264056}, source = "vendor" } -- Small Lumber Pile
DVD.ActiveItems[272442] = { decorID = 22007, model3D = 943678, soldBy = {264056}, source = "vendor" } -- Empty Wooden Toolbox
DVD.ActiveItems[272443] = { decorID = 22008, model3D = 1387976, soldBy = {264056}, source = "vendor" } -- Suramar Arcfruit Bowl
DVD.ActiveItems[272444] = { decorID = 22009, model3D = 5281476, soldBy = {264056}, source = "vendor" } -- Small Decorative Dornogal Opal
DVD.ActiveItems[272445] = { decorID = 22010, model3D = 5281479, soldBy = {264056}, source = "vendor" } -- Decorative Dornogal Opal
DVD.ActiveItems[272446] = { decorID = 22011, model3D = 5281480, soldBy = {264056}, source = "vendor" } -- Large Decorative Dornogal Opal
end

do -- 🏪 VENDOR NPC: 250982 (Dethelin) Pre Midnight Event Vendor
DVD.ActiveItems[245284] = { decorID = 714, model3D = 4235683, soldBy = {250982}, source = "vendor", noxp = true } -- Silvermoon Wooden Chair
DVD.ActiveItems[245330] = { decorID = 1236, model3D = 6431404, soldBy = {250982}, source = "vendor", noxp = true } -- Enchanted Blood Elven Candelabra
DVD.ActiveItems[251997] = { decorID = 1227, model3D = 6025947, soldBy = {250982}, source = "vendor", noxp = true } -- Sin'dorei Winged Chaise
end

do-- 🏪 VENDOR NPC: 256828 (Dennia Silvertongue) Midnight Pre Purchase
DVD.ActiveItems[244668] = { decorID = 1458, model3D = 6905005, soldBy = {256828}, source = "vendor",  noxp = true } -- Light-Infused Fountain
DVD.ActiveItems[245939] = { decorID = 1894, model3D = 6905006, soldBy = {256828}, source = "vendor",  noxp = true } -- Void-Corrupted Fountain
DVD.ActiveItems[246414] = { decorID = 2231, model3D = 7011540, soldBy = {256828}, source = "vendor",  noxp = true } -- Light-Infused Rotunda
DVD.ActiveItems[248809] = { decorID = 4843, model3D = 7011541, soldBy = {256828}, source = "vendor",  noxp = true } -- Void-Corrupted Rotunda
DVD.ActiveItems[252666] = { decorID = 9149, model3D = 7301966, soldBy = {256828}, source = "vendor",  noxp = true } -- "The High Exarch" Painting
DVD.ActiveItems[252667] = { decorID = 9150, model3D = 7301967, soldBy = {256828}, source = "vendor",  noxp = true } -- "The Ranger of the Void" Painting
DVD.ActiveItems[252668] = { decorID = 9151, model3D = 7301968, soldBy = {256828}, source = "vendor",  noxp = true } -- "The Harbinger" Painting
DVD.ActiveItems[252669] = { decorID = 9152, model3D = 7301965, soldBy = {256828}, source = "vendor",  noxp = true } -- "The Redeemer" Painting
end

do -- 🏪 VENDOR NPC: 256828 (Dennia Silvertongue)  261231 (Tuuran)  261262 (Gabbi) Twitch Promos
DVD.ActiveItems[263298] = { decorID = 15148, model3D = 7493566, noxp = true, soldBy = {256828, 261231, 261262}, sources = {"vendor", "promo"}}-- Cuddly Alliance Blue Grrgle
DVD.ActiveItems[263299] = { decorID = 15149, model3D = 7493568, noxp = true, soldBy = {256828, 261231, 261262}, sources = {"vendor", "promo"}}-- Cuddly Horde Red Grrgle
DVD.ActiveItems[263301] = { decorID = 15151, model3D = 7493973, noxp = true, soldBy = {256828, 261231, 261262}, sources = {"vendor", "promo"}}-- Cuddly Green Grrgle
DVD.ActiveItems[265394] = { decorID = 16818, model3D = 7531449, noxp = true, soldBy = {256828, 261231, 261262}, sources = {"vendor", "promo"}}-- Cuddly Pearl Grrgle
DVD.ActiveItems[265545] = { decorID = 16965, model3D = 7525444, noxp = true, soldBy = {256828, 261231, 261262}, sources = {"vendor", "promo"}}-- Cuddly Void Grrgle	
DVD.ActiveItems[265389] = { decorID = 16813, model3D = 7525412, noxp = true, soldBy = {256828, 261231, 261262}, sources = {"vendor", "promo"}}-- Cuddly Cotton Candy Grrgle
DVD.ActiveItems[263303] = { decorID = 15153, model3D = 7493975, noxp = true, soldBy = {256828, 261231, 261262}, sources = {"vendor", "promo"}}  -- Cuddly Blue Grrgle
DVD.ActiveItems[264689] = { decorID = 16036, model3D = 7516149, noxp = true, soldBy = {256828, 261231, 261262}, sources = {"vendor", "promo"} } -- Cuddly Sapphire Grrgle


DVD.ActiveItems[263294] = { decorID = 15144, model3D = 7493557, noxp = true, soldBy = {256828, 261231, 261262}, sources = {"vendor", "promo"} } -- Cuddly Gold-Colored Grrgle
DVD.ActiveItems[263241] = { decorID = 15072, model3D = 7493558, noxp = true, soldBy = {256828, 261231, 261262}, sources = {"vendor", "promo"}} -- Cuddly Seafoam Grrgle

end

do -- 🏪 VENDOR NPC: 256828 (Dennia Silvertongue)  261231 (Tuuran)  261262 (Gabbi) Collabs
DVD.ActiveItems[264281] = { decorID = 15553, model3D = 7497316, soldBy = {256828, 261231, 261262}, source = "expiredcollab", noxp = true, note = "Pinterest Collab" } -- Preserved Gift of Gilneas
DVD.ActiveItems[264282] = { decorID = 15554, model3D = 7501256, soldBy = {256828, 261231, 261262}, source = "expiredcollab", noxp = true, note = "Pinterest Collab" } -- Bluebird's Golden Cage
DVD.ActiveItems[264283] = { decorID = 15555, model3D = 7501257, soldBy = {256828, 261231, 261262}, source = "expiredcollab", noxp = true, note = "Pinterest Collab" } -- Backboard and Hoop Playset
DVD.ActiveItems[264396] = { decorID = 15668, model3D = 7476057, soldBy = {256828, 261231, 261262}, source = "expiredcollab", noxp = true, note = "Zillow Collab" } -- Naturally Elegant Doormat
DVD.ActiveItems[264397] = { decorID = 15669, model3D = 7476058, soldBy = {256828, 261231, 261262}, source = "expiredcollab", noxp = true, note = "Zillow Collab" } -- Simply Adorned Vase and Flowers

DVD.ActiveItems[263383] = { decorID = 15229, model3D = 7483958, soldBy = {256828, 261231, 261262}, source = "expiredcollab", noxp = true, note = "Fanta Collab" } -- Corked Bottle of Liquid Mystery
DVD.ActiveItems[264279] = { decorID = 15551, model3D = 7493773, soldBy = {256828, 261231, 261262}, source = "expiredcollab", noxp = true, note = "Fanta Collab" } -- Tall Corked Bottle of Liquid Mystery
DVD.ActiveItems[264280] = { decorID = 15552, model3D = 7493774, soldBy = {256828, 261231, 261262}, source = "expiredcollab", noxp = true, note = "Fanta Collab" } -- Short Corked Bottle of Liquid Mystery
DVD.ActiveItems[264278] = { decorID = 15550, model3D = 7483941, soldBy = {256828, 261231, 261262}, source = "expiredcollab", noxp = true, note = "Fanta Collab" } -- Sturdy Portable Ice Chest
end

do -- 🏪 VENDOR NPC: 256828 (Dennia Silvertongue) 261231 (Tuuran) 261262 (Gabbi) Diablo 4 Preorder
DVD.ActiveItems[256764] = { decorID = 11287, model3D = 7324189, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary's Horadric Cube
DVD.ActiveItems[259055] = { decorID = 12247, model3D = 7388891, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Hatred's Wolfpelt Rug
DVD.ActiveItems[259056] = { decorID = 12248, model3D = 7388893, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Prime Evil's Chest
DVD.ActiveItems[259057] = { decorID = 12249, model3D = 7388894, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary's Chess Match
DVD.ActiveItems[259058] = { decorID = 12250, model3D = 7388920, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary's Chess Board
DVD.ActiveItems[259059] = { decorID = 12251, model3D = 7433392, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary Chess Dark Bishop
DVD.ActiveItems[259060] = { decorID = 12252, model3D = 7433393, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary Chess Dark Rook
DVD.ActiveItems[259061] = { decorID = 12253, model3D = 7433395, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary Chess Dark Queen
DVD.ActiveItems[259062] = { decorID = 12254, model3D = 7433396, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary Chess Dark Pawn
DVD.ActiveItems[259063] = { decorID = 12255, model3D = 7433397, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary Chess Dark Knight
DVD.ActiveItems[259064] = { decorID = 12256, model3D = 7433398, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary Chess Dark King
DVD.ActiveItems[259065] = { decorID = 12257, model3D = 7433399, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary Chess Light Bishop
DVD.ActiveItems[259066] = { decorID = 12258, model3D = 7433400, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary Chess Light Rook
DVD.ActiveItems[259067] = { decorID = 12259, model3D = 7433401, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary Chess Light Queen
DVD.ActiveItems[259068] = { decorID = 12260, model3D = 7433402, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary Chess Light Pawn
DVD.ActiveItems[259069] = { decorID = 12261, model3D = 7433403, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary Chess Light Knight
DVD.ActiveItems[259070] = { decorID = 12262, model3D = 7433404, soldBy = {256828, 261231, 261262}, source = "vendor",  noxp = true } -- Sanctuary Chess Light King
end

do-- 🏪 VENDOR NPC: 256828 (Dennia Silvertongue) 261231 (Tuuran) 261262 (Gabbi) Roofuse Charity
DVD.ActiveItems[259046] = { decorID = 12246, model3D = 7413969, soldBy = {256828, 261231, 261262}, source = "pastcharity", noxp = true } -- Paw Pal Bed
DVD.ActiveItems[259093] = { decorID = 12264, model3D = 7414328, soldBy = {256828, 261231, 261262}, source = "pastcharity", noxp = true } -- Paw Pal Dog House Frame
DVD.ActiveItems[259044] = { decorID = 12244, model3D = 7410979, soldBy = {256828, 261231, 261262}, source = "pastcharity", noxp = true } -- Paw Pal Water Dish
DVD.ActiveItems[259045] = { decorID = 12245, model3D = 7410980, soldBy = {256828, 261231, 261262}, source = "pastcharity", noxp = true } -- Paw Pal Bed and Blanket
DVD.ActiveItems[259094] = { decorID = 12265, model3D = 7414331, soldBy = {256828, 261231, 261262}, source = "pastcharity", noxp = true } -- Paw Pal Dog House Elwynn Roof
DVD.ActiveItems[264275] = { decorID = 15547, model3D = 7414329, soldBy = {256828, 261231, 261262}, source = "pastcharity", noxp = true } -- Paw Pal Dog House Durotar Roof
DVD.ActiveItems[264276] = { decorID = 15548, model3D = 7414330, soldBy = {256828, 261231, 261262}, source = "pastcharity", noxp = true } -- Paw Pal Dog House Eversong Roof
DVD.ActiveItems[264277] = { decorID = 15549, model3D = 7414332, soldBy = {256828, 261231, 261262}, source = "pastcharity", noxp = true } -- Paw Pal Dog House Shadowglen Roof
end

do-- 🏪 VENDOR NPC: 256828 (Dennia Silvertongue) 261231 (Tuuran) 261262 (Gabbi) Blizzcon 2026
DVD.ActiveItems[276873] = { decorID = 25936, model3D = 7958104, soldBy = {256828, 261231, 261262}, source = "expireddecor",  noxp = true }--Perch of the Dawnfire Phoenix,
end

do--🏪 VENDOR NPC: 256828 (Dennia Silvertongue) 261231 (Tuuran) 261262 (Gabbi) Warcraft Forever Collection
DVD.ActiveItems[268339] = { decorID = 19690, model3D = 7643999, soldBy = {256828, 261231, 261262}, source = "forever",  noxp = true, note = "Part of the Forever Epic Collection" } -- Shen'dorei Standard
DVD.ActiveItems[268340] = { decorID = 19691, model3D = 7644000, soldBy = {256828, 261231, 261262}, source = "forever",  noxp = true, note = "Part of the Forever Epic Collection" } -- Zephras Drapery 
DVD.ActiveItems[268722] = { decorID = 20166, model3D = 7644001, soldBy = {256828, 261231, 261262}, source = "forever",  noxp = true, note = "Part of the Forever Epic Collection" } -- Handmade Shen'dorei Pillow
DVD.ActiveItems[268338] = { decorID = 19689, model3D = 7643998, soldBy = {256828, 261231, 261262}, source = "forever",  noxp = true, note = "Part of the Forever Epic Collection" } -- Windshaper's Chimes 
DVD.ActiveItems[268337] = { decorID = 19688, model3D = 7643997, soldBy = {256828, 261231, 261262}, source = "forever",  noxp = true, note = "Part of the Forever Epic Collection" } -- Windwell 

DVD.ActiveItems[280554] = { decorID = 27076, model3D = 8033790, soldBy = {256828, 261231, 261262}, source = "forever",  noxp = true, note = "Part of the Forever Collection Only" } -- Boardcraft Forsaken Figurine 
DVD.ActiveItems[280556] = { decorID = 27077, model3D = 8033791, soldBy = {256828, 261231, 261262}, source = "forever",  noxp = true, note = "Part of the Forever Collection Only" } -- Boardcraft Human Figurine 
end

do--rEXXAR pACK
	DVD.ActiveItems[281372] = { decorID = 26890, model3D = 7951690, noxp = true,  source = "rexxar"} --Zhevraskin Rug

end

do--Grimtide Pack
DVD.ActiveItems[286002] = { decorID = 30834, model3D = 8179198, noxp = true, source = "grimtideshop" } -- Nighttime Grimtide Window
DVD.ActiveItems[285105] = { decorID = 28718, model3D = 8197888, noxp = true, source = "grimtideshop" } -- Grimtide Grand Table
DVD.ActiveItems[285107] = { decorID = 27977, model3D = 8186694, noxp = true, source = "grimtideshop" } -- Grimtide Side Table
DVD.ActiveItems[285109] = { decorID = 27914, model3D = 8179197, noxp = true, source = "grimtideshop" } -- Grimtide Dining Chair
DVD.ActiveItems[285114] = { decorID = 29506, model3D = 8197890, noxp = true, source = "grimtideshop" } -- Grimtide Couch
DVD.ActiveItems[285116] = { decorID = 27976, model3D = 8186693, noxp = true, source = "grimtideshop" } -- Small Grimtide Rug
DVD.ActiveItems[285118] = { decorID = 27975, model3D = 8186692, noxp = true, source = "grimtideshop" } -- Grimtide Rug
DVD.ActiveItems[285120] = { decorID = 27913, model3D = 8179196, noxp = true, source = "grimtideshop" } -- Grimtide Coffee Table
DVD.ActiveItems[285122] = { decorID = 29099, model3D = 8197893, noxp = true, source = "grimtideshop" } -- Grimtide Grand Piano
DVD.ActiveItems[285124] = { decorID = 29507, model3D = 8197894, noxp = true, source = "grimtideshop" } -- Grimtide Tentacle
DVD.ActiveItems[285126] = { decorID = 28403, model3D = 8197895, noxp = true, source = "grimtideshop" } -- Grimtide Display Anchor
DVD.ActiveItems[285128] = { decorID = 28404, model3D = 8197896, noxp = true, source = "grimtideshop" } -- Grimtide Enchanted Candles
DVD.ActiveItems[286004] = { decorID = 30835, model3D = 8179199, noxp = true, source = "grimtideshop" } -- Daytime Grimtide Window
DVD.ActiveItems[285142] = { decorID = 29976, model3D = 8293394, noxp = true, source = "grimtideshop" } -- Grimtide Enchanted Candle
DVD.ActiveItems[285134] = { decorID = 29509, model3D = 8197899, noxp = true, source = "grimtideshop" } -- Grimtide Candelabra
DVD.ActiveItems[285130] = { decorID = 29525, model3D = 8197897, noxp = true, source = "grimtideshop" } -- Grimtide Chandelier
DVD.ActiveItems[285132] = { decorID = 29508, model3D = 8197898, noxp = true, source = "grimtideshop" } -- Grimtide Sconce
DVD.ActiveItems[285136] = { decorID = 29100, model3D = 8197900, noxp = true, source = "grimtideshop" } -- Grimtide Bookcase
DVD.ActiveItems[285138] = { decorID = 27915, model3D = 8179200, noxp = true, source = "grimtideshop" } -- Grimtide Floor Hatch
DVD.ActiveItems[285140] = { decorID = 29978, model3D = 8293396, noxp = true, source = "grimtideshop" } -- Grimtide Tall Enchanted Candle
DVD.ActiveItems[285144] = { decorID = 29977, model3D = 8293395, noxp = true, source = "grimtideshop" } -- Grimtide Small Enchanted Candle
end

do -- colorful egg 3	
	DVD.ActiveItems[250794] = { decorID = 7826, model3D = 7096213, noxp = true,  source = "shop"} --"Colorful Shroomic Egg"
	DVD.ActiveItems[250795] = { decorID = 7827, model3D = 7096214, noxp = true,  source = "shop"} --"Colorful Dotted Egg"
	DVD.ActiveItems[250796] = { decorID = 7828, model3D = 7096215, noxp = true,  source = "shop"} --"Colorful Striped Egg"	
end

do --doormats 2	
	DVD.ActiveItems[260727] = { decorID = 14432, model3D = 7476387, noxp = true, source = "shop"} -- "Alliance Doormat", 					
	DVD.ActiveItems[260728] = { decorID = 14433, model3D = 7476388, noxp = true, source = "shop"} -- "Horde Doormat", 
end

do --plusgies 2	
	DVD.ActiveItems[263052] = { decorID = 14838, model3D = 7484415, noxp = true, source = "shop"} -- "Beloved Lion Plushie", 				
	DVD.ActiveItems[263053] = { decorID = 14839, model3D = 7484418, noxp = true, source = "shop"} -- "Beloved Wolf Plushie", 
end

do --lush 13
	DVD.ActiveItems[250793] = { decorID = 7825, model3D = 7096208, noxp = true,  source = "lushshop"} --"Lush Garden Trellis"
	DVD.ActiveItems[252419] = { decorID = 9065, model3D = 7096209, noxp = true,  source = "lushshop"} --"Lush Garden Fungal Basin"
	DVD.ActiveItems[258294] = { decorID = 11940, model3D = 7096211, noxp = true,  source = "lushshop"} --"Lush Garden Gnome-Like Statue"
	DVD.ActiveItems[258567] = { decorID = 12171, model3D = 7096212, noxp = true,  source = "lushshop"} --"Lush Garden Fungal Chair"
	DVD.ActiveItems[253546] = { decorID = 9443, model3D = 7096210, noxp = true,  source = "lushshop"} --"Lush Garden Butterfly Sconce"
	DVD.ActiveItems[258888] = { decorID = 12223, model3D = 7096216, noxp = true, source = "lushshop"} -- "Lush Garden Fungal Fountain", 		
	DVD.ActiveItems[264692] = { decorID = 16039, model3D = 7297702, noxp = true, source = "lushshop"} -- "Lush Garden Window", 					
	DVD.ActiveItems[266070] = { decorID = 17749, model3D = 7448147, noxp = true,  source = "lushshop"} --"Lush Garden Fungal Table",
	DVD.ActiveItems[266162] = { decorID = 17792, model3D = 7297701, noxp = true,  source = "lushshop"} --"Lush Garden Hedge",
	DVD.ActiveItems[266163] = { decorID = 17793, model3D = 7297703, noxp = true,  source = "lushshop"} --"Lush Garden Fungal Planter",
	DVD.ActiveItems[266164] = { decorID = 17794, model3D = 7297705, noxp = true,  source = "lushshop"} --"Lush Garden Fungal Picnic",	
	DVD.ActiveItems[267203] = { decorID = 18794, model3D = 7297700, noxp = true,  source = "lushshop"} --"Lush Garden Stable",
	DVD.ActiveItems[268550] = { decorID = 19848, model3D = 7297706, noxp = true,  source = "lushshop"} --"Lush Garden Rug",	
end

do --DND
	DVD.ActiveItems[285216] = { decorID = 29999, model3D = 8294024, soldBy = {256828, 261231, 261262}, noxp = true,  source = "expiredcollab", note = "Part of the Dungeons and Dragons Pre-Purchase" } --"Shifty Chest"

end

do --spring blossom	18
	DVD.ActiveItems[250797] = { decorID = 7829, model3D = 7096217, noxp = true,  source = "blossomshop"} --"Spring Blossom Ceiling Light"
	DVD.ActiveItems[250798] = { decorID = 7830, model3D = 7096220, noxp = true,  source = "blossomshop"} --"Spring Blossom Shelf"	
	DVD.ActiveItems[253547] = { decorID = 9444, model3D = 7096227, noxp = true,  source = "blossomshop"} --"Spring Blossom Wreath"
	DVD.ActiveItems[254417] = { decorID = 10356, model3D = 7096218, noxp = true,  source = "blossomshop"} --"Spring Blossom Hanging Chair"
	DVD.ActiveItems[258568] = { decorID = 12172, model3D = 7096219, noxp = true, source = "blossomshop"} -- "Spring Blossom Window", 				
	DVD.ActiveItems[258569] = { decorID = 12173, model3D = 7096221, noxp = true, source = "blossomshop"} -- "Spring Blossom Gazebo", 	
	DVD.ActiveItems[263290] = { decorID = 15140, model3D = 7469298, noxp = true, source = "blossomshop"} -- "Spring Blossom Tree", 				
	DVD.ActiveItems[263291] = { decorID = 15141, model3D = 7469299, noxp = true, source = "blossomshop"} -- "Spring Blossom Tree Pond", 	
	DVD.ActiveItems[265555] = { decorID = 16974, model3D = 7297709, noxp = true, source = "blossomshop"} -- "Spring Blossom Stepping Stone", 		
	DVD.ActiveItems[265556] = { decorID = 16975, model3D = 7297711, noxp = true, source = "blossomshop"} -- "Spring Blossom Privacy Screen", 		
	DVD.ActiveItems[265557] = { decorID = 16976, model3D = 7484800, noxp = true, source = "blossomshop"} -- "Spring Blossom Stepping Stone Duo",	
	DVD.ActiveItems[265558] = { decorID = 16977, model3D = 7484801, noxp = true, source = "blossomshop"} -- "Spring Blossom Stepping Stone Trio", 	
	DVD.ActiveItems[265559] = { decorID = 16978, model3D = 7484802, noxp = true, source = "blossomshop"} --"Spring Blossom Stepping Stone Collection"
	DVD.ActiveItems[266068] = { decorID = 17747, model3D = 7297712, noxp = true,  source = "blossomshop"} --"Spring Blossom Tea Set",
	DVD.ActiveItems[266069] = { decorID = 17748, model3D = 7448146, noxp = true,  source = "blossomshop"} --"Spring Blossom Table",
	DVD.ActiveItems[266165] = { decorID = 17795, model3D = 7297708, noxp = true,  source = "blossomshop"} --"Spring Blossom Lantern",
	DVD.ActiveItems[266166] = { decorID = 17796, model3D = 7297710, noxp = true,  source = "blossomshop"} --"Spring Blossom Tranquility Garden",
	DVD.ActiveItems[266167] = { decorID = 17797, model3D = 7484798, noxp = true,  source = "blossomshop"} --"Spring Blossom Pond",
end

do--broken assets
    DVD.ActiveItems[236675] = { decorID = 527, model3D = 6426475, noxp = true, soldBy = {255325, 255203}, source = "vendor", skip3DPreview = true }
    DVD.ActiveItems[245392] = { decorID = 533, model3D = 6431819, noxp = true, soldBy = {255325, 255203}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[236676] = { decorID = 528, model3D = 6426478, noxp = true, soldBy = {255325, 255203}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[236677] = { decorID = 529, model3D = 6426477, noxp = true, soldBy = {255325, 255203}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[236678] = { decorID = 530, model3D = 6426476, noxp = true, soldBy = {255325, 255203}, source = "vendor", skip3DPreview = true}		
    DVD.ActiveItems[245393] = { decorID = 534, model3D = 6431822, noxp = true, soldBy = {255278, 255222, 255325, 255203}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[245394] = { decorID = 535, model3D = 6431820, noxp = true, soldBy = {255278, 255222, 255325, 255203}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[245395] = { decorID = 536, model3D = 6431823, noxp = true, soldBy = {255278, 255222, 255325, 255203}, source = "vendor", skip3DPreview = true}		
    DVD.ActiveItems[236653] = { decorID = 522, model3D = 6426640, noxp = true, soldBy = {255278, 255222}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[236654] = { decorID = 523, model3D = 6426638, noxp = true, soldBy = {255278, 255222}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[236655] = { decorID = 524, model3D = 6426639, noxp = true, soldBy = {255278, 255222}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[236666] = { decorID = 525, model3D = 6429362, noxp = true, soldBy = {255278, 255222}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[236667] = { decorID = 526, model3D = 6429361, noxp = true, soldBy = {255278, 255222}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[245575] = { decorID = 1770, model3D = 6892458, noxp = true, soldBy = {255216, 255298}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[245576] = { decorID = 1771, model3D = 6892456, noxp = true, soldBy = {255216, 255298}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[245578] = { decorID = 1772, model3D = 6892457, noxp = true, soldBy = {255216, 255298}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[245579] = { decorID = 1773, model3D = 6892459, noxp = true, soldBy = {255216, 255298}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[245581] = { decorID = 1774, model3D = 6892371, noxp = true, soldBy = {255216, 255298}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[245582] = { decorID = 1775, model3D = 6892374, noxp = true, soldBy = {255216, 255298}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[245583] = { decorID = 1776, model3D = 6892373, noxp = true, soldBy = {255216, 255298}, source = "vendor", skip3DPreview = true}
    DVD.ActiveItems[245649] = { decorID = 1844, model3D = 6892372, noxp = true, soldBy = {255216, 255298}, source = "vendor", skip3DPreview = true}
end

end)(...);

-- ------------------------------------------------------------
-- SECTION: Data/ActiveItems_Professions.lua
-- ------------------------------------------------------------
(function(...)
-- ============================================================
-- Decor Vendor Data
-- Expansions/ActiveItems_12_1.lua
-- Patch 12.1 ActiveItems
-- ============================================================

local addonName, DVD = ...

DVD.ActiveItems = DVD.ActiveItems or {}


do --Professions
DVD.ActiveItems[246596] = { decorID = 2428, model3D = 1841734 } -- Gnomish Fence
DVD.ActiveItems[246595] = { decorID = 2427, model3D = 1841733 } -- Gnomish Fencepost
DVD.ActiveItems[246485] = { decorID = 2328, model3D = 2851774 } -- Mechagnome Sustenance Distributor
DVD.ActiveItems[246606] = { decorID = 2438, model3D = 2967733 } -- Mechagon Armory Rack
DVD.ActiveItems[246482] = { decorID = 2325, model3D = 1841735 } -- Mechanical Gnomish Lamppost
DVD.ActiveItems[246597] = { decorID = 2429, model3D = 1842225 } -- Perpetual Motion Crate
DVD.ActiveItems[257100] = { decorID = 11438, model3D = 7658442 } -- Apothecary's Worktable
DVD.ActiveItems[257041] = { decorID = 11376, model3D = 243479 } -- Stoppered Black Potion
DVD.ActiveItems[264709] = { decorID = 16086, model3D = 198443 } -- Stranglekelp Sack
DVD.ActiveItems[264706] = { decorID = 16083, model3D = 192707 } -- Shadow Council Torch
DVD.ActiveItems[239214] = { decorID = 829, model3D = 5929346 } -- Well-Lit Incontinental Couch
DVD.ActiveItems[239170] = { decorID = 759, model3D = 5203802 } -- Dornic Mine and Cheese Platter
DVD.ActiveItems[242948] = { decorID = 1119, model3D = 4871092 } -- Loch Modan Bearskin Rug
DVD.ActiveItems[243090] = { decorID = 1157, model3D = 6854359 } -- Sturdy Haranir Chair
DVD.ActiveItems[243101] = { decorID = 1168, model3D = 1590845 } -- Red Dazar'alor Rug
DVD.ActiveItems[243327] = { decorID = 1273, model3D = 5793046 } -- Zhevra-Stripe Rug
DVD.ActiveItems[243336] = { decorID = 1282, model3D = 6711675 } -- Elder Rise Rug
DVD.ActiveItems[244313] = { decorID = 1405, model3D = 969529 } -- Orcish Fence
DVD.ActiveItems[244314] = { decorID = 1406, model3D = 979341 } -- Frostwall Architect's Table
DVD.ActiveItems[244317] = { decorID = 1409, model3D = 986851 } -- Orcish Banded Barrel
DVD.ActiveItems[244318] = { decorID = 1410, model3D = 987248 } -- Wine Barrel
DVD.ActiveItems[244319] = { decorID = 1411, model3D = 987255 } -- Wooden Shipping Crate
DVD.ActiveItems[244323] = { decorID = 1415, model3D = 1013304 } -- Orcish Sleeping Cot
DVD.ActiveItems[245305] = { decorID = 1275, model3D = 5793097} -- Undermine Bean Bag Chair
DVD.ActiveItems[245312] = { decorID = 1260, model3D = 5689818 } -- Rusting Bolted Bench
DVD.ActiveItems[245323] = { decorID = 1270, model3D = 5788112 } -- Shredderwheel Storage Chest
DVD.ActiveItems[245326] = { decorID = 765, model3D = 5650143 } -- Kaheti Predator's Assortment
DVD.ActiveItems[245396] = { decorID = 1219, model3D = 6749303 } -- Suramar Dresser
DVD.ActiveItems[245406] = { decorID = 1242, model3D = 6711672 } -- Tauren Leather Fence
DVD.ActiveItems[245407] = { decorID = 1243, model3D = 6711673 } -- Tauren Fencepost
DVD.ActiveItems[245408] = { decorID = 1314, model3D = 6877807 } -- Tauren Soup Pot
DVD.ActiveItems[245412] = { decorID = 1241, model3D = 6653373 } -- Zandalari Ritual Drum
DVD.ActiveItems[245414] = { decorID = 1200, model3D = 6653375 } -- Zandalari Skullfire Lamp
DVD.ActiveItems[245415] = { decorID = 1313, model3D = 6877806 } -- Zuldazar Fence
DVD.ActiveItems[245416] = { decorID = 1312, model3D = 6877805 } -- Zuldazar Fencepost
DVD.ActiveItems[245418] = { decorID = 1311, model3D = 6877804 } -- Zanchuli Tapestry
DVD.ActiveItems[245421] = { decorID = 929, model3D = 979920 } -- Karabor Bed
DVD.ActiveItems[245428] = { decorID = 749, model3D = 960868 } -- Hungry Human's Platter
DVD.ActiveItems[245432] = { decorID = 1321, model3D = 1005469 } -- Blackrock Bunkbed
DVD.ActiveItems[245436] = { decorID = 1325, model3D = 1005512 } -- Blackrock Weapon Rack
DVD.ActiveItems[245441] = { decorID = 1351, model3D = 969535 } -- Orcish Fencepost
DVD.ActiveItems[245459] = { decorID = 1308, model3D = 1402225 } -- Tauren Storage Chest
DVD.ActiveItems[245484] = { decorID = 755, model3D = 1852909 } -- Boralus-Style Lobster Platter
DVD.ActiveItems[245496] = { decorID = 1161, model3D = 1929218 } -- Small Mask of Bwonsamdi, Loa of Graves
DVD.ActiveItems[245499] = { decorID = 1217, model3D = 1597475 } -- Gilded Zandalari Table
DVD.ActiveItems[245502] = { decorID = 854, model3D = 189415 } -- Brill Coffin
DVD.ActiveItems[245503] = { decorID = 922, model3D = 189416 } -- Brill Coffin Lid
DVD.ActiveItems[245509] = { decorID = 1194, model3D = 518523 } -- Pandaren Stone Wall
DVD.ActiveItems[245513] = { decorID = 1169, model3D = 538547 } -- Square Pandaren Table
DVD.ActiveItems[245514] = { decorID = 1187, model3D = 538827 } -- Pandaren Wooden Table
DVD.ActiveItems[245517] = { decorID = 855, model3D = 304249 } -- Gilnean Cauldron
DVD.ActiveItems[245534] = { decorID = 1725, model3D = 6711645 } -- Frostwall Elevated Brazier
DVD.ActiveItems[245557] = { decorID = 1746, model3D = 6924249 } -- Shaded Suramar Window
DVD.ActiveItems[245559] = { decorID = 1748, model3D = 6924251 } -- Octagonal Ochre Window
DVD.ActiveItems[245600] = { decorID = 1791, model3D = 6905311 } -- Frostwall Forge
DVD.ActiveItems[245601] = { decorID = 1792, model3D = 6905328 } -- Ancestral Signal Brazier
DVD.ActiveItems[245602] = { decorID = 1793, model3D = 6930893 } -- Gilnean Problem Solver
DVD.ActiveItems[245618] = { decorID = 1827, model3D = 305226 } -- Surwich Expedition Tent
DVD.ActiveItems[245621] = { decorID = 1830, model3D = 322293 } -- Gilnean Wooden Table
DVD.ActiveItems[245622] = { decorID = 1831, model3D = 322355 } -- Gilnean Wall Shelf
DVD.ActiveItems[245623] = { decorID = 1832, model3D = 322635 } -- Gilnean Rocking Chair
DVD.ActiveItems[246066] = { decorID = 1984, model3D = 6914980 } -- Schmancy Goblin String Lights
DVD.ActiveItems[246111] = { decorID = 2001, model3D = 6995868 } -- Shadowforge Sconce
DVD.ActiveItems[246410] = { decorID = 2227, model3D = 197212 } -- Dark Iron Table Saw
DVD.ActiveItems[246413] = { decorID = 2230, model3D = 379433 } -- Blackrock Lamppost
DVD.ActiveItems[246420] = { decorID = 2237, model3D = 197288 } -- Kharanos Bookcase
DVD.ActiveItems[246423] = { decorID = 2240, model3D = 197555 } -- Wooden Ironforge Table
DVD.ActiveItems[246460] = { decorID = 2301, model3D = 6427295 } -- Ambient Aethercharged Crystal
DVD.ActiveItems[246486] = { decorID = 2329, model3D = 6699744 } -- Gnomish Tesla Mega-Coil
DVD.ActiveItems[246488] = { decorID = 2331, model3D = 7014376 } -- Ironforge Chandelier
DVD.ActiveItems[246489] = { decorID = 2332, model3D = 7014377 } -- Steel Ironforge Emblem
DVD.ActiveItems[246500] = { decorID = 2340, model3D = 2765483 } -- Mechagon Miniature Artificial Sun
DVD.ActiveItems[246604] = { decorID = 2436, model3D = 2816738 } -- Deactivated Atomic Recalibrator
DVD.ActiveItems[246685] = { decorID = 2452, model3D = 197968 } -- Dwarven District Banner
DVD.ActiveItems[246700] = { decorID = 2465, model3D = 197653 } -- Gnomish Steam-Powered Bed
DVD.ActiveItems[246705] = { decorID = 2468, model3D = 3870812 } -- Caramel Mint Noodle Dish
DVD.ActiveItems[246708] = { decorID = 2471, model3D = 5203791 } -- Dornic Sliced Mineloaf
DVD.ActiveItems[246709] = { decorID = 2472, model3D = 5203794 } -- Earthen Hospitality Cheese-Like Brick
DVD.ActiveItems[247220] = { decorID = 2591, model3D = 643880 } -- Mushan Dumpling Stack
DVD.ActiveItems[247222] = { decorID = 2593, model3D = 7109343 } -- Drake Kebab Platter
DVD.ActiveItems[247224] = { decorID = 2595, model3D = 7109345 } -- Valdrakken Blossomfruit Platter
DVD.ActiveItems[247225] = { decorID = 2596, model3D = 7109346 } -- Bruffalon Rib Platter
DVD.ActiveItems[247661] = { decorID = 3831, model3D = 520142 } -- Pandaren Signal Brazier
DVD.ActiveItems[247669] = { decorID = 3839, model3D = 6854354 } -- Lorewalker's Bookcase
DVD.ActiveItems[247728] = { decorID = 3868, model3D = 519133 } -- Pandaren Stone Post
DVD.ActiveItems[247731] = { decorID = 3871, model3D = 525038 } -- Hanging Paper Lanterns
DVD.ActiveItems[247733] = { decorID = 3873, model3D = 526861 } -- Halfhill Cookpot
DVD.ActiveItems[247735] = { decorID = 3875, model3D = 7508792 } -- Lucky Traveler's Bench
DVD.ActiveItems[247736] = { decorID = 3876, model3D = 530128 } -- Jade Temple Dragon Fountain
DVD.ActiveItems[247738] = { decorID = 3878, model3D = 575033 } -- Pandaren Meander Rug
DVD.ActiveItems[247752] = { decorID = 3892, model3D = 6431405 } -- Pandaren Fireplace
DVD.ActiveItems[247767] = { decorID = 3904, model3D = 579248 } -- Wise Pandaren's Bed
DVD.ActiveItems[247856] = { decorID = 3994, model3D = 531405 } -- Serenity Peak Tent
DVD.ActiveItems[247909] = { decorID = 4023, model3D = 1360361 } -- Suramar Fencepost
DVD.ActiveItems[247916] = { decorID = 4030, model3D = 1361711 } -- Covered Square Suramar Table
DVD.ActiveItems[247918] = { decorID = 4032, model3D = 1368700 } -- Nightborne Jeweler's Table
DVD.ActiveItems[247920] = { decorID = 4034, model3D = 1378307 } -- Circular Shal'dorei Rug
DVD.ActiveItems[247922] = { decorID = 4036, model3D = 1408526 } -- Suramar Fence
DVD.ActiveItems[247923] = { decorID = 4037, model3D = 1408528 } -- Suramar Containment Cell
DVD.ActiveItems[247925] = { decorID = 4039, model3D = 1445014 } -- Suramar Storage Crate
DVD.ActiveItems[248010] = { decorID = 4041, model3D = 1373509 } -- Shal'dorei Open-Air Tent
DVD.ActiveItems[248106] = { decorID = 4162, model3D = 3917374 } -- Valdrakken Banded Barrel
DVD.ActiveItems[248107] = { decorID = 4163, model3D = 3917382 } -- Valdrakken Storage Crate
DVD.ActiveItems[248108] = { decorID = 4164, model3D = 3917383 } -- Long Valdrakken Storage Crate
DVD.ActiveItems[248109] = { decorID = 4165, model3D = 3952852 } -- Valdrakken Fence
DVD.ActiveItems[248110] = { decorID = 4166, model3D = 3952853 } -- Valdrakken Fencepost
DVD.ActiveItems[248111] = { decorID = 4167, model3D = 4204641 } -- Verdant Valdrakken Vase
DVD.ActiveItems[248113] = { decorID = 4169, model3D = 4222966 } -- Thaldraszus Telescope
DVD.ActiveItems[248114] = { decorID = 4170, model3D = 4237314 } -- Draconic Nesting Bed
DVD.ActiveItems[248118] = { decorID = 4174, model3D = 4317323 } -- Literature of the Blue Dragonflight
DVD.ActiveItems[248119] = { decorID = 4175, model3D = 4317324 } -- Literature of the Green Dragonflight
DVD.ActiveItems[248120] = { decorID = 4176, model3D = 4317325 } -- Literature of the Red Dragonflight
DVD.ActiveItems[248121] = { decorID = 4177, model3D = 4497614 } -- Draconic Circular Rug
DVD.ActiveItems[248654] = { decorID = 4480, model3D = 7141934 } -- Valdrakken Gilded Throne
DVD.ActiveItems[248657] = { decorID = 4483, model3D = 7141938 } -- Valdrakken Market Tent
DVD.ActiveItems[248965] = { decorID = 5133, model3D = 7152563 } -- Resplendent Highborne Statue
DVD.ActiveItems[249143] = { decorID = 5342, model3D = 7130714 } -- Smoke Sconce
DVD.ActiveItems[251482] = { decorID = 8191, model3D = 928023 } -- Draenei Stargazer's Telescope
DVD.ActiveItems[251495] = { decorID = 8196, model3D = 7273285 } -- Draenic Basin
DVD.ActiveItems[251546] = { decorID = 8237, model3D = 902328 } -- Argussian Circular Rug
DVD.ActiveItems[251550] = { decorID = 8241, model3D = 6436480 } -- Draenethyst Sconce
DVD.ActiveItems[251655] = { decorID = 8787, model3D = 7280505 } -- Draenethyst String Lights
DVD.ActiveItems[252035] = { decorID = 8983, model3D = 1602488 } -- Boralus Barrel
DVD.ActiveItems[252389] = { decorID = 9038, model3D = 1602479 } -- Proudmoore Shipping Crate
DVD.ActiveItems[252397] = { decorID = 9046, model3D = 1733921 } -- Brennadam Grinder
DVD.ActiveItems[252399] = { decorID = 9048, model3D = 1852119} -- Stormsong Stove
DVD.ActiveItems[252401] = { decorID = 9050, model3D = 1852949 } -- Boralus Bookshelf
DVD.ActiveItems[252755] = { decorID = 9167, model3D = 4902728 } -- Dornogal Framed Rug
DVD.ActiveItems[252758] = { decorID = 9170, model3D = 5389585 } -- Boulder Springs Hot Tub
DVD.ActiveItems[253022] = { decorID = 9180, model3D = 4902723 } -- Dornogal Bookcase
DVD.ActiveItems[253036] = { decorID = 9184, model3D = 4896176 } -- Freywold Table
DVD.ActiveItems[253039] = { decorID = 9187, model3D = 5149702 } -- Dornogal Hanging Sconce
DVD.ActiveItems[253164] = { decorID = 9238, model3D = 4896178 } -- Algari Fence
DVD.ActiveItems[253165] = { decorID = 9239, model3D = 4896180 } -- Algari Fencepost
DVD.ActiveItems[253167] = { decorID = 9241, model3D = 4906204 } -- Forgeground Market Bins
DVD.ActiveItems[253169] = { decorID = 9243, model3D = 5128194 } -- Meadery Storage Chest
DVD.ActiveItems[253171] = { decorID = 9245, model3D = 7262810 } -- Replica Awakening Machine Stasis Pod
DVD.ActiveItems[253250] = { decorID = 9266, model3D = 195048} -- Tirisfal Hollow Campfire
DVD.ActiveItems[253252] = { decorID = 9268, model3D = 5464693 } -- Replica Rumbling Wastes Drill Pod
DVD.ActiveItems[253253] = { decorID = 9269, model3D = 5636650 } -- Gundargaz Candelabra
DVD.ActiveItems[253457] = { decorID = 1142, model3D = 6856605 } -- Leather-Bound Haranir Wall Shelf
DVD.ActiveItems[253506] = { decorID = 1247, model3D = 6865595 } -- Rootbound Vat
DVD.ActiveItems[253508] = { decorID = 1328, model3D = 6330347 } -- Harandar Signpost
DVD.ActiveItems[256170] = { decorID = 10964, model3D = 4216958 } -- Draconic Scribe's Basin
DVD.ActiveItems[256171] = { decorID = 10965, model3D = 4326554 } -- Five Flights' Grimoire
DVD.ActiveItems[256356] = { decorID = 11138, model3D = 6024532 } -- Sunsmoke Censer
DVD.ActiveItems[256427] = { decorID = 11162, model3D = 3883456 } -- Wingrest Signal Brazier
DVD.ActiveItems[256430] = { decorID = 11165, model3D = 4695276 } -- Valdrakken Hanging Cauldron
DVD.ActiveItems[256680] = { decorID = 11281, model3D = 1363069 } -- Arcan'dor Cutting Fountain
DVD.ActiveItems[256681] = { decorID = 11282, model3D = 1363079 } -- Nightspire Fountain
DVD.ActiveItems[257035] = { decorID = 11370, model3D = 192356 } -- Bronze Banner of the Exiled
DVD.ActiveItems[257036] = { decorID = 11371, model3D = 192362 } -- Draenei Smith's Anvil
DVD.ActiveItems[257037] = { decorID = 11372, model3D = 192427 } -- Draenei Holo-Dais
DVD.ActiveItems[257038] = { decorID = 11373, model3D = 192433 } -- Draenei Holo-Path
DVD.ActiveItems[257039] = { decorID = 11374, model3D = 538413 } -- Draenei Crystal Forge
DVD.ActiveItems[257040] = { decorID = 11375, model3D = 242964 } -- Dalaran Runic Anvil
DVD.ActiveItems[257042] = { decorID = 11377, model3D = 304141 } -- Gilnean Pitchfork
DVD.ActiveItems[257043] = { decorID = 11378, model3D = 528627 } -- Pandaren Alchemist's Retort
DVD.ActiveItems[257044] = { decorID = 11379, model3D = 984595 } -- Orcish Felblood Cauldron
DVD.ActiveItems[257045] = { decorID = 11380, model3D = 1309272 } -- Starry Scrying Pool
DVD.ActiveItems[257046] = { decorID = 11381, model3D = 2026782 } -- Boralus Bottle Lamp
DVD.ActiveItems[257047] = { decorID = 11382, model3D = 2026876} -- Zandalari Bottle Shipment
DVD.ActiveItems[257048] = { decorID = 11383, model3D = 3022762 } -- Aspirant's Meditation Pool
DVD.ActiveItems[257049] = { decorID = 11384, model3D = 3153975} -- Bejeweled Venthyr Chalice
DVD.ActiveItems[257050] = { decorID = 11385, model3D = 3158888 } -- Veil-Secured Animacone
DVD.ActiveItems[257051] = { decorID = 11386, model3D = 3184576 } -- Sintallow Candles
DVD.ActiveItems[257052] = { decorID = 11387, model3D = 4240488 } -- Dragon's Elixir Bottle
DVD.ActiveItems[257053] = { decorID = 11388, model3D = 4495939 } -- Tapestry of the Five Flights
DVD.ActiveItems[257093] = { decorID = 11431, model3D = 538417 } -- Aldor Stellar Console
DVD.ActiveItems[257094] = { decorID = 11432, model3D = 243044 } -- Mark of the Mages' Eye
DVD.ActiveItems[257095] = { decorID = 11433, model3D = 317822 } -- Twilight Fire Canister
DVD.ActiveItems[257096] = { decorID = 11434, model3D = 522294 } -- Pandaren Table Lamp
DVD.ActiveItems[257097] = { decorID = 11435, model3D = 591464 } -- Intense Mogu Brazier
DVD.ActiveItems[257098] = { decorID = 11436, model3D = 3641039 } -- Venthyr Anima Bottle
DVD.ActiveItems[257101] = { decorID = 11439, model3D = 242720 } -- Stampwhistle's Postal Portal
DVD.ActiveItems[257102] = { decorID = 11440, model3D = 5201694 } -- Nerubian Alchemist's Retort
DVD.ActiveItems[257400] = { decorID = 11490, model3D = 1253405 } -- Highmountain Tanner's Frame
DVD.ActiveItems[257402] = { decorID = 11492, model3D = 314545 } -- "Unity of Thorns" Tapestry
DVD.ActiveItems[257404] = { decorID = 11494, model3D = 304698 } -- Pyrewood Glass Bottle
DVD.ActiveItems[257406] = { decorID = 11496, model3D = 311599 } -- Smoke Lamp
DVD.ActiveItems[257409] = { decorID = 11497, model3D = 311627 } -- Standing Smoke Lamp
DVD.ActiveItems[257420] = { decorID = 11501, model3D = 6023421 } -- Silvermoon Spire Fountain
DVD.ActiveItems[257689] = { decorID = 11718, model3D = 305999 } -- Small Gilnean Windmill
DVD.ActiveItems[257693] = { decorID = 11722, model3D = 195749 } -- Snowfall Tribe Scare-Totem
DVD.ActiveItems[257694] = { decorID = 11723, model3D = 304700 } -- Gilnean Green Potion
DVD.ActiveItems[257695] = { decorID = 11724, model3D = 305385 } -- Gilnean Postbox
DVD.ActiveItems[257696] = { decorID = 11725, model3D = 305396} -- Gilnean Map
DVD.ActiveItems[257725] = { decorID = 11755, model3D = 6711676 } -- Camp Narache Rug
DVD.ActiveItems[257806] = { decorID = 11779, model3D = 360034 } -- Scaled Twilight Mosaic
DVD.ActiveItems[258190] = { decorID = 11878, model3D = 191781 } -- Outland Mag'har Banner
DVD.ActiveItems[258191] = { decorID = 11879, model3D = 191839 } -- Arakkoa Decoy Scarecrow
DVD.ActiveItems[258192] = { decorID = 11880, model3D = 191859 } -- Talon King's Totem
DVD.ActiveItems[258193] = { decorID = 11881, model3D = 192441 } -- Draenei Holo-Projector Pedestal
DVD.ActiveItems[258194] = { decorID = 11882, model3D = 192446 } -- Tempest Keep Cryo-Pod
DVD.ActiveItems[258195] = { decorID = 11883, model3D = 192460 } -- Draenei Weaver's Loom
DVD.ActiveItems[258196] = { decorID = 11884, model3D = 192461 } -- Draenei Transmitter
DVD.ActiveItems[258197] = { decorID = 11885, model3D = 192468 } -- Crystal Signpost
DVD.ActiveItems[258198] = { decorID = 11886, model3D = 192515 } -- Gilded Draenei Round Table
DVD.ActiveItems[258199] = { decorID = 11887, model3D = 193332 } -- Aldor Bookcase
DVD.ActiveItems[258200] = { decorID = 11888, model3D = 193369 } -- Shattrath Sconce
DVD.ActiveItems[258201] = { decorID = 11889, model3D = 193371 } -- Shattrath Lamppost
DVD.ActiveItems[258202] = { decorID = 11890, model3D = 193745 } -- Grand Drape of the Exiles
DVD.ActiveItems[258203] = { decorID = 11891, model3D = 194464 } -- Silver Dalaran Bench
DVD.ActiveItems[258204] = { decorID = 11892, model3D = 194471 } -- Dalaran Post
DVD.ActiveItems[258205] = { decorID = 11893, model3D = 200015 } -- Wolvar Postbag
DVD.ActiveItems[258206] = { decorID = 11894, model3D = 242983 } -- Gilded Dalaran Banner
DVD.ActiveItems[258207] = { decorID = 11895, model3D = 242995 } -- Dalaran Scholar's Bookcase
DVD.ActiveItems[258208] = { decorID = 11896, model3D = 243016 } -- Kirin Tor Sun Chandelier
DVD.ActiveItems[258209] = { decorID = 11897, model3D = 243030 } -- Kirin Tor Crate
DVD.ActiveItems[258210] = { decorID = 11898, model3D = 243054 } -- Dalaran Street Sign
DVD.ActiveItems[258211] = { decorID = 11899, model3D = 243189 } -- Kirin Tor Glass Table
DVD.ActiveItems[258212] = { decorID = 11900, model3D = 243528 } -- San'layn Blood Orb
DVD.ActiveItems[258213] = { decorID = 11901, model3D = 243545 } -- Icecrown Plague Canister
DVD.ActiveItems[258214] = { decorID = 11902, model3D = 528655 } -- Pandaren Alchemist's Kit
DVD.ActiveItems[258215] = { decorID = 11903, model3D = 538411 } -- Halaa Bench
DVD.ActiveItems[258216] = { decorID = 11904, model3D = 666489 } -- Reconstructed Mogu Lightning Drill
DVD.ActiveItems[258224] = { decorID = 11910, model3D = 1319120 } -- Dalaran Display Shelves
DVD.ActiveItems[258225] = { decorID = 11911, model3D = 1355533 } -- Failed Failure Detection Pylon
DVD.ActiveItems[258226] = { decorID = 11912, model3D = 1355598 } -- Dalaran Auto-Hammer
DVD.ActiveItems[258227] = { decorID = 11913, model3D = 1396746 } -- Suramar Jeweler's Assortment
DVD.ActiveItems[258235] = { decorID = 11917, model3D = 3033118 } -- Aspiring Soul's Chair
DVD.ActiveItems[258237] = { decorID = 11918, model3D = 3036110 } -- Ardenweald Lamppost
DVD.ActiveItems[258238] = { decorID = 11919, model3D = 3036549 } -- Maldraxxian Crate
DVD.ActiveItems[258239] = { decorID = 11920, model3D = 3036651 } -- Tome of Maldraxxian Rituals
DVD.ActiveItems[258240] = { decorID = 11921, model3D = 3154869 } -- Kyrian Anima Barrel
DVD.ActiveItems[258242] = { decorID = 11922, model3D = 3158874 } -- Hollow Night Fae Shrine
DVD.ActiveItems[258244] = { decorID = 11923, model3D = 3246827 } -- Broker's Hex Table
DVD.ActiveItems[258245] = { decorID = 11924, model3D = 3507170 } -- Ardenweald Hanging Baskets
DVD.ActiveItems[258247] = { decorID = 11925, model3D = 3607336 } -- Large Revendreth Storage Crate
DVD.ActiveItems[258248] = { decorID = 11926, model3D = 3619351 } -- Margrave's Stitched Leather Rug
DVD.ActiveItems[258250] = { decorID = 11927, model3D = 3836261 } -- Cartel Ta Bookcase
DVD.ActiveItems[258252] = { decorID = 11928, model3D = 4005944 } -- Cartel Xy Capture Crate
DVD.ActiveItems[258253] = { decorID = 11929, model3D = 4420607 } -- Titanic Tyrhold Fountain
DVD.ActiveItems[258289] = { decorID = 11935, model3D = 200451 } -- Thunder Bluff Totem
DVD.ActiveItems[258298] = { decorID = 11941, model3D = 242974 } -- Kirin Tor Skyline Banner
DVD.ActiveItems[258302] = { decorID = 11945, model3D = 577662 } -- Pandaren Fishing Net
DVD.ActiveItems[258303] = { decorID = 11946, model3D = 903883} -- Beloved Elekk Plushie
DVD.ActiveItems[258557] = { decorID = 12161, model3D = 1282676} -- Beloved Raptor Plushie
DVD.ActiveItems[258558] = { decorID = 12162, model3D = 1830320 } -- Sandfury Diplomat's Banner
DVD.ActiveItems[258559] = { decorID = 12163, model3D = 2057302 } -- Tidesage's Totem
DVD.ActiveItems[258560] = { decorID = 12164, model3D = 2438950 } -- Drust Enchanter's Rod
DVD.ActiveItems[258561] = { decorID = 12165, model3D = 3051055 } -- Kyrian Aspirant's Rolled Cushion
DVD.ActiveItems[260699] = { decorID = 14380, model3D = 3038200 } -- Maldraxxian Runic Tablet
DVD.ActiveItems[262347] = { decorID = 14553, model3D = 538415 } -- Draenei Crystal Chandelier
DVD.ActiveItems[262352] = { decorID = 14555, model3D = 6700983 } -- Lush Telogrus Carpet
DVD.ActiveItems[262354] = { decorID = 14557, model3D = 6700987 } -- Riftstone
DVD.ActiveItems[262355] = { decorID = 14558, model3D = 6701005 } -- Entropic Illuminant
DVD.ActiveItems[262356] = { decorID = 14559, model3D = 6796712 } -- Haranir Preserving Agents
DVD.ActiveItems[262449] = { decorID = 14579, model3D = 6005302 } -- Embossed Sin'dorei Fur Rug
DVD.ActiveItems[262450] = { decorID = 14580, model3D = 6024551 } -- Ensorcelled Broom
DVD.ActiveItems[262451] = { decorID = 14581, model3D = 6033614 } -- Gilded Silvermoon Anvil
DVD.ActiveItems[262452] = { decorID = 14582, model3D = 6033619 } -- Masterwork Crafting Hammer
DVD.ActiveItems[262454] = { decorID = 14584, model3D = 6033623 } -- Shining Sin'dorei Hourglass
DVD.ActiveItems[262455] = { decorID = 14585, model3D = 6033624 } -- Font of Gleaming Water
DVD.ActiveItems[262456] = { decorID = 14586, model3D = 6209622 } -- Ornamental Silvermoon Hanger
DVD.ActiveItems[262457] = { decorID = 14587, model3D = 6209623 } -- Gilded Silvermoon Hanger
DVD.ActiveItems[262460] = { decorID = 14590, model3D = 6700980 } -- Ren'dorei Anvil
DVD.ActiveItems[262461] = { decorID = 14591, model3D = 6700985 } -- Tenebrous Ren'dorei Armillary
DVD.ActiveItems[262464] = { decorID = 14594, model3D = 6700989 } -- Floating Void-Touched Tome
DVD.ActiveItems[262465] = { decorID = 14595, model3D = 6700990 } -- Ren'dorei Stargazer
DVD.ActiveItems[262468] = { decorID = 14598, model3D = 6861008 } -- Ren'dorei Postal Repository
DVD.ActiveItems[262469] = { decorID = 14599, model3D = 6929052 } -- Brilliant Phoenix Harp
DVD.ActiveItems[262471] = { decorID = 14601, model3D = 7050760 } -- Bejeweled Sin'dorei Lyre
DVD.ActiveItems[262589] = { decorID = 14615, model3D = 5163362 } -- Simple Haranir Table
DVD.ActiveItems[262590] = { decorID = 14616, model3D = 4928309 } -- Rootflame Campfire
DVD.ActiveItems[262591] = { decorID = 14617, model3D = 6050843 } -- Luxurious Silvermoon Lounge Cushion
DVD.ActiveItems[262592] = { decorID = 14618, model3D = 6050852 } -- Plush Silvermoon Bed
DVD.ActiveItems[262593] = { decorID = 14619, model3D = 6050855 } -- Chic Silvermoon Pillow
DVD.ActiveItems[262594] = { decorID = 14620, model3D = 6050872 } -- Homely Sin'dorei Shelf
DVD.ActiveItems[262595] = { decorID = 14621, model3D = 6050877 } -- Homely Wall Shelves
DVD.ActiveItems[262597] = { decorID = 14622, model3D = 6074149 } -- Gilded Eversong Book
DVD.ActiveItems[262598] = { decorID = 14623, model3D = 6103388 } -- Opened Sin'dorei Scroll
DVD.ActiveItems[262599] = { decorID = 14624, model3D = 6209625 } -- Silvermoon Curtains
DVD.ActiveItems[262600] = { decorID = 14625, model3D = 6310375 } -- Stitched Haranir Rug
DVD.ActiveItems[262601] = { decorID = 14626, model3D = 6326918 } -- Wild Hanging Scroll
DVD.ActiveItems[262602] = { decorID = 14627, model3D = 6404236 } -- Ren'dorei Warp Orb
DVD.ActiveItems[262611] = { decorID = 14636, model3D = 6701013 } -- Voidstrider Saddlebag
DVD.ActiveItems[262612] = { decorID = 14637, model3D = 6701016 } -- Sturdy Ren'dorei Cask
DVD.ActiveItems[262613] = { decorID = 14638, model3D = 6715097 } -- Replica Haranir Mural
DVD.ActiveItems[262615] = { decorID = 14640, model3D = 6935637 } -- Sin'dorei Phoenix Quill
DVD.ActiveItems[262617] = { decorID = 14642, model3D = 6980931 } -- Ren'dorei Crafting Framework
DVD.ActiveItems[262618] = { decorID = 14643, model3D = 7119312 } -- Ren'dorei Void Projector
DVD.ActiveItems[262663] = { decorID = 14676, model3D = 2991599 } -- Kyrian Floating Lamp
DVD.ActiveItems[262789] = { decorID = 14730, model3D = 5661242 } -- Small Telogrus Lamp
DVD.ActiveItems[262790] = { decorID = 14731, model3D = 5915398 } -- Restful Bronze Bench
DVD.ActiveItems[263027] = { decorID = 14816, model3D = 203845 } -- Darkmaster's Mystical Brazier
DVD.ActiveItems[263034] = { decorID = 14820, model3D = 7476200 } -- Magnificent Towering Bookcase
DVD.ActiveItems[263049] = { decorID = 14835, model3D = 6210884 } -- Ren'dorei Lightpost
DVD.ActiveItems[264244] = { decorID = 15479, model3D = 5161738 } -- Plush Haranir Leather Pillow
DVD.ActiveItems[264676] = { decorID = 16012, model3D = 243143 } -- Dalaran Sewer Gate
DVD.ActiveItems[264677] = { decorID = 16013, model3D = 424389 } -- Rolled Scarab Rug
DVD.ActiveItems[264678] = { decorID = 16014, model3D = 2992361 } -- Aspirant's Ringed Banner
DVD.ActiveItems[264679] = { decorID = 16015, model3D = 4286997 } -- Valdrakken Wall Shelf
DVD.ActiveItems[264707] = { decorID = 16084, model3D = 197671 } -- Resizable All-Purpose Gear
DVD.ActiveItems[264708] = { decorID = 16085, model3D = 197708 } -- Home Defense Gadget
DVD.ActiveItems[264710] = { decorID = 16087, model3D = 243135 } -- Dalaran Sun Sconce
DVD.ActiveItems[264711] = { decorID = 16088, model3D = 244205 } -- Joybuzz's Joyful Wall of Trains
DVD.ActiveItems[264712] = { decorID = 16089, model3D = 306120 } -- Gilnean Spare Saddle
DVD.ActiveItems[264713] = { decorID = 16090, model3D = 3564033 } -- Heart of the Forest Banner
DVD.ActiveItems[264899] = { decorID = 16219, model3D = 191825 } -- Arakkoan Alchemist's Concoction
DVD.ActiveItems[264900] = { decorID = 16220, model3D = 191826 } -- Arakkoan Alchemist's Bottle
DVD.ActiveItems[265791] = { decorID = 17515, model3D = 4899958 } -- Haranir Canopy Bed
DVD.ActiveItems[246693] = { decorID = 2460, model3D = 7033362 } -- Self-Pouring Thalassian Sunwine
DVD.ActiveItems[262458] = { decorID = 14588, model3D = 6427291 } -- Animated Sin'dorei Pick
DVD.ActiveItems[262459] = { decorID = 14589, model3D = 6427292 } -- Animated Sin'dorei Hammer
DVD.ActiveItems[262470] = { decorID = 14600, model3D = 7009238 } -- Spellbound Tome of Thalassian Magics
DVD.ActiveItems[264705] = { decorID = 16082, model3D = 191966 } -- Glazed Sin'dorei Vial
DVD.ActiveItems[268038] = { decorID = 19229, model3D = 7009238 } -- Endless Codex of Blooming Light
DVD.ActiveItems[268039] = { decorID = 19231, model3D = 7009238 } -- Endless Codex of Nature's Grace
DVD.ActiveItems[268041] = { decorID = 19234, model3D = 7009238 } -- Endless Codex of the Voidtouched
end


-------------------------------------------------
-- 12.1 Profession Decor
-------------------------------------------------
do -- 📦 Professions
DVD.ActiveItems[279356] = { decorID = 26488, model3D = 2438984} -- Opalescent Amani Peridot
DVD.ActiveItems[279343] = { decorID = 26489, model3D = 2438985} -- Piercing Amani Lapis
DVD.ActiveItems[280762] = { decorID = 26490, model3D = 2438987} -- Roaring Amani Garnet
DVD.ActiveItems[280752] = { decorID = 26384, model3D = 7498518} -- "Cursed Gaze of Ula'tek" Mural
DVD.ActiveItems[280757] = { decorID = 26380, model3D = 6212409} -- Chiseled Amani Tablet
DVD.ActiveItems[279341] = { decorID = 26372, model3D = 1668078} -- Aetherlume Field Lamp
DVD.ActiveItems[279337] = { decorID = 26383, model3D = 6715093} -- Coiled Amani Hookshot
DVD.ActiveItems[279339] = { decorID = 26485, model3D = 1852970} -- Proudmoore Ship-in-a-Bottle
DVD.ActiveItems[279359] = { decorID = 26391, model3D = 7880108} -- Ersatz Venom Splatter
DVD.ActiveItems[266170] = { decorID = 17800, model3D = 7277141} -- Flat Snakeskin Canopy
DVD.ActiveItems[279346] = { decorID = 26378, model3D = 6125163} -- Stretched Snakeskin Rack
DVD.ActiveItems[279348] = { decorID = 26363, model3D = 1097621} -- Mounted Moby
DVD.ActiveItems[279329] = { decorID = 26382, model3D = 6212431} -- Amani Forgemaster's Rack
DVD.ActiveItems[275305] = { decorID = 26381, model3D = 6212428} -- Amani Forgemaster's Decorative Spear
DVD.ActiveItems[263709] = { decorID = 15266, model3D = 6125155} -- Amani Forgemaster's Workbench
DVD.ActiveItems[279335] = { decorID = 26496, model3D = 7143556} -- Enchanted Voidwell Fish
DVD.ActiveItems[279362] = { decorID = 5129, model3D = 6163852} -- Furious Tiki Mask
DVD.ActiveItems[279332] = {decorID = 26379, model3D = 6195676} -- Keen Hex Mask	
DVD.ActiveItems[279353] = { decorID = 26366, model3D = 1661560} -- Tortollan Slingsack
DVD.ActiveItems[279350] = { decorID = 26495, model3D = 5975145} -- Twilight's Blade Bedroll
end

-------------------------------------------------
-- 12.1.5 Profession Decor
-------------------------------------------------
do--Alchemy
DVD.ActiveItems[284552] = { decorID = 28566, model3D = 3154975, noxp = true, profession = "Shadowlands Alchemy" } -- Venthyr Alchemy Rack
end

do--Blacksmithing
DVD.ActiveItems[283260] = { decorID = 28574, model3D = 3429594, noxp = true, profession = "Shadowlands Blacksmithing" } -- Anima-Powered Anvil
DVD.ActiveItems[282124] = { decorID = 28429, model3D = 1608421, noxp = true, profession = "Legion Blacksmithing" } -- Gleaming Lightforge
DVD.ActiveItems[283303] = { decorID = 28633, model3D = 2013143, noxp = true, profession = "Battle for Azeroth Blacksmithing" } -- Nomad's Steel Forge
end

do--Enchanting
DVD.ActiveItems[282140] = { decorID = 28437, model3D = 1616779, noxp = true, profession = "Legion Enchanting" } -- Shimmering Lightforged Canister
DVD.ActiveItems[265331] = { decorID = 16754, model3D = 192430, noxp = true, profession = "Outland Enchanting" } -- Draenei Holo-Junction
end

do--Engineering
DVD.ActiveItems[282144] = { decorID = 28439, model3D = 1660051, noxp = true, profession = "Legion Engineering" } -- Lightforged Recall Beacon
DVD.ActiveItems[283291] = { decorID = 28472, model3D = 1674748, noxp = true, profession = "Battle for Azeroth Engineering" } -- Nomad's Campfire Grill
end

do--Inscription
DVD.ActiveItems[282190] = { decorID = 26015, model3D = 5019423, noxp = true, profession = "Midnight Inscription" } -- Apple Bobbing Bucket
DVD.ActiveItems[283321] = { decorID = 28457, model3D = 1624534, noxp = true, profession = "Battle for Azeroth Inscription" } -- Closed Vulpera Scroll
DVD.ActiveItems[282132] = { decorID = 28433, model3D = 1616728, noxp = true, profession = "Legion Inscription" } -- Eredath Artisan's Workbench
DVD.ActiveItems[283301] = { decorID = 28575, model3D = 3448138, noxp = true, profession = "Shadowlands Inscription" }-- Fae Moonbough Scroll
DVD.ActiveItems[284504] = { decorID = 28549, model3D = 3040291, noxp = true, profession = "Shadowlands Inscription" } -- Levitating Lich Library
end

do--Jewelcrafting still need
DVD.ActiveItems[282126] = { decorID = 28430, model3D = 1608443, noxp = true, profession = "Legion Jewelcrafting" } -- Hanging Argunite Lamp
end

do--Leatherworking
DVD.ActiveItems[284240] = { decorID = 26709, model3D = 5350798, noxp = true, profession = "Dragon Isles Leatherworking" } -- Beloved Ottuk Plushie
DVD.ActiveItems[284242] = { decorID = 26710, model3D = 5350799, noxp = true, profession = "Dragon Isles Leatherworking" } -- Beloved Ottuuuuuuk Plushie
end

do--Tailoring
DVD.ActiveItems[284238] = { decorID = 26479, model3D = 969758, noxp = true, profession = "Draenor Tailoring" } -- Beloved Murloc Plushie
DVD.ActiveItems[284246] = { decorID = 26711, model3D = 8096059, noxp = true, profession = "Classic Tailoring" } -- Beloved Plush Doll
DVD.ActiveItems[282158] = { decorID = 28446, model3D = 1695047, noxp = true, profession = "Legion Tailoring" } -- Decorative Lightweave Bolt
DVD.ActiveItems[284244] = { decorID = 27220, model3D = 4551444, noxp = true, profession = "Dragon Isles Tailoring" } -- Lillistrasza's Lucky Duck Plushie
DVD.ActiveItems[283299] = { decorID = 27609, model3D = 1591070, noxp = true, profession = "Battle for Azeroth Tailoring" } -- Nomad's Round Cushion
DVD.ActiveItems[282184] = { decorID = 26017, model3D = 5019429, noxp = true, profession = "Midnight Tailoring" } -- Spidery Witch Hat
end

end)(...);

-- ------------------------------------------------------------
-- SECTION: Data/ActiveItems_Drops.lua
-- ------------------------------------------------------------
(function(...)
-- ============================================================
-- Decor Vendor Data
-- Expansions/ActiveItems_12_1.lua
-- Patch 12.1 ActiveItems
--	[1] = "Classic", [2] = "The Burning Crusade", [3] = "Wrath of the Lich King",
--	[4] = "Cataclysm", [5] = "Mists of Pandaria", [6] = "Warlords of Draenor",
--	[7] = "Legion", [8] = "Battle for Azeroth", [9] = "Shadowlands",
--	[10] = "Dragonflight", [11] = "The War Within", [12] = "Midnight"
-- category = 121
-- ============================================================

local addonName, DVD = ...

DVD.ActiveItems = DVD.ActiveItems or {}

----------------------------------------------
--Drops
-----------------------------------------------

do -- 📦 decor specialities 253596 (The Last Architect Horde) 248854 (The Last Architect Alliance) 236861 (Cravitz Lorent Murder Row Dungeon 7
DVD.ActiveItems[253397] = { decorID = 9290, model3D = 6654743, soldBy = {253596, 248854}, source = "drop", category = "decor", note = "Rank 10 house to do weekly Curated Gift quest for a chance at the item"  } -- Revered Deepstone Table
DVD.ActiveItems[245539] = { decorID = 1730, model3D = 6930643, soldBy = {253596, 248854}, source = "drop", category = "decor", note = "Rank 10 house to do weekly Curated Gift quest for a chance at the item"  } -- Elegant Enchanted Vanity
DVD.ActiveItems[253481] = { decorID = 1154, model3D = 6036347, soldBy = {253596, 248854}, source = "drop", category = "decor", note = "Rank 10 house to do weekly Curated Gift quest for a chance at the item"  } -- Masterful Sin'dorei Gravestone
DVD.ActiveItems[249923] = { decorID = 5796, model3D = 7216049, soldBy = {253596, 248854}, source = "drop", category = "decor", note = "Rank 10 house to do weekly Curated Gift quest for a chance at the item" } -- Sin'dorei Golden Welcome
DVD.ActiveItems[254561] = { decorID = 10368, model3D = 6654718, soldBy = {253596, 248854}, source = "drop", category = "decor", note = "Rank 10 house to do weekly Curated Gift quest for a chance at the item"  } -- Ogre Champion's Prized Skull
DVD.ActiveItems[246958] = { decorID = 2587, model3D = 6225703, soldBy = {253596, 248854}, source = "drop", category = "decor", note = "Rank 10 house to do weekly Curated Gift quest for a chance at the item" } -- Mastercrafted Fungal Row Planter
DVD.ActiveItems[246857] = { decorID = 2523, model3D = 1600035, soldBy = {236861}, source = "drop", noxp = true, category = "decor" } -- "Shu'halo Perspective" Painting
end

do -- 📦 Dailies 5
DVD.ActiveItems[257928] = { decorID = 11814, model3D = 2929684, source = "drop", noxp = true, category = "daily" } -- Gnomeregan Recyli-Kiln
DVD.ActiveItems[246481] = { decorID = 2324, model3D = 1624683,  expansion = "Battle for Azeroth", zone = "Mechagon Island", source = "drop", category = "daily"}-- Retired Industrial Gnomegrabber
DVD.ActiveItems[246599] = { decorID = 2431, model3D = 1842467,  expansion = "Battle for Azeroth", zone = "Mechagon Island", source = "drop", category = "daily"}-- Self-Sealing Stembarrel
DVD.ActiveItems[246600] = { decorID = 2432, model3D = 1842492,  expansion = "Battle for Azeroth", zone = "Mechagon Island", source = "drop", category = "daily"}-- Small Mechanical Crate
DVD.ActiveItems[246602] = { decorID = 2434, model3D = 2067166,  expansion = "Battle for Azeroth", zone = "Mechagon Island", source = "drop", category = "daily"}-- Small H.O.M.E. Cog

end

do -- 📦 Midnight Delves and Coiled Isle Delves 18 complete
DVD.ActiveItems[267080] = { decorID = 18615, model3D = 6153830, expansion = "Midnight", zone = "Delves", source =  "delve", category = "delve"} -- Amani Blueflame Chandelier
DVD.ActiveItems[248963] = { decorID = 5131, model3D = 6163854, expansion = "Midnight", zone = "Delves", source =  "delve", category = "delve"} -- Spirit-Touched Amani Mask
DVD.ActiveItems[275855] = { decorID = 24889, model3D = 5869189, expansion = "Midnight", zone = "Delves", source =  "delve", category = "delve"} -- Zul'Aman Swamp Palm Sprout
DVD.ActiveItems[267009] = { decorID = 18485, model3D = 6212435, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"}-- Amani Training Dummy
DVD.ActiveItems[264329] = { decorID = 15567, model3D = 6075571, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"} -- Amani Dining Table
DVD.ActiveItems[264330] = { decorID = 15568, model3D = 6075573, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"}-- Amani Hanging Brazier
DVD.ActiveItems[264258] = { decorID = 15493, model3D = 6225683, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"}-- Blossoming Forge
DVD.ActiveItems[264342] = { decorID = 15582, model3D = 7136759, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"}-- Cosmic Void Cache
DVD.ActiveItems[251967] = { decorID = 8889, model3D = 6225689, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"}-- Fungarian Banner
DVD.ActiveItems[263036] = { decorID = 14822, model3D = 4732009, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"}-- Hanging Dawnflower
DVD.ActiveItems[263042] = { decorID = 14828, model3D = 6252874, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"}-- Rootlight Lamppost
DVD.ActiveItems[263233] = { decorID = 15064, model3D = 6050885, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"}-- Sin'dorei Spinning Library

DVD.ActiveItems[244350] = { decorID = 1433, model3D = 6904854, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"  } -- Shattered Amani Ritual Urn
DVD.ActiveItems[252044] = { decorID = 8992, model3D = 6212459, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"  } -- Amani Horn Cup
DVD.ActiveItems[264484] = { decorID = 15748, model3D = 6797442, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"  } -- Blue Amani Tapestry
DVD.ActiveItems[263321] = { decorID = 15161, model3D = 6075569, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"  } -- Frayed Amani Offering Basket
DVD.ActiveItems[284359] = { decorID = 25129, model3D = 7914429, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"  } -- Corroded Amani Sconce
DVD.ActiveItems[264256] = { decorID = 15491, model3D = 6212417, expansion = "Midnight", zone = "Delves", source = "delve", category = "delve"  } -- Wall-Mounted Amani Animal Trophy
end

do -- 📦 Dungeon Bosses 36
DVD.ActiveItems[284194] = { decorID = 25326, model3D = 1033500, expansion = "Warlords of Draenor", zone = "The Everbloom", source = "boss", category = "dungeon" } -- Everbloom Forest Floor
DVD.ActiveItems[264332] = { decorID = 15570, model3D = 6153808, expansion = "Midnight", zone = "Den of Nalorakk", source = "boss", category = "dungeon"}-- Amani Ritual Altar
DVD.ActiveItems[264717] = { decorID = 16094, model3D = 6195760, expansion = "Midnight", zone = "Maisara Caverns", source = "boss", category = "dungeon"}-- Amani Warding Hex
DVD.ActiveItems[241044] = { decorID = 926, model3D = 877007, expansion = "Legion", zone = "Seat of Triumvirate, Argus", source = "boss", category = "dungeon"}-- Argussian Crate
DVD.ActiveItems[246429] = { decorID = 2246, model3D = 197168, expansion = "Classic", zone = "Blackrock Depths", source = "boss", category = "dungeon"}-- Dark Iron Chandelier
DVD.ActiveItems[264338] = { decorID = 15576, model3D = 6210900, expansion = "Midnight", zone = "Nexus-Point Xenas", source = "boss", category = "dungeon"}-- Domanaar Control Console
DVD.ActiveItems[251331] = { decorID = 8178, model3D = 1025872, expansion = "Warlords of Draenor", zone = "Auchindoun", source = "boss", category = "dungeon"}-- Draenic Ottoman
DVD.ActiveItems[267007] = { decorID = 18483, model3D = 328250, expansion = "Wrath of the Lich King", zone = "Pit of Saron", source = "boss", category = "dungeon"}-- Eye of Acherus
DVD.ActiveItems[244655] = { decorID = 1445, model3D = 1379266, expansion = "Classic", zone = "Shadowfang Keep", source = "boss", category = "dungeon"}-- Gilnean Circular Rug
DVD.ActiveItems[255672] = { decorID = 10887, model3D = 2745099, expansion = "Battle for Azeroth", zone = "Mechagon", source = "boss", category = "dungeon"}-- Gnomish Tesla Tower
DVD.ActiveItems[278982] = { decorID = 26198, model3D = 1660581, expansion = "Battle for Azeroth", zone = "Temple of Sethraliss", source =  "boss", category = "dungeon"} -- Hatchery of Hissing Eggs
DVD.ActiveItems[245435] = { decorID = 1324, model3D = 1005505, expansion = "Classic", zone = "Upper Blackrock Spire", source = "boss", category = "dungeon"}-- Horde Battle Emblem
DVD.ActiveItems[263238] = { decorID = 15069, model3D = 7296096, expansion = "Midnight", zone = "Murder Row", source = "boss", category = "dungeon"}-- Illicit Long Table
DVD.ActiveItems[263230] = { decorID = 15061, model3D = 6050875, expansion = "Midnight", zone = "Magisters Terrace", source = "boss", category = "dungeon"}-- Magister's Bookshelf
DVD.ActiveItems[245560] = { decorID = 1749, model3D = 6924252, expansion = "The War Within", zone = "Cinderbrew Meadery", source = "boss", category = "dungeon"}-- Meadery Ochre Window
DVD.ActiveItems[238857] = { decorID = 673, model3D = 1096755, expansion = "Legion", zone = "Darkheart Thicket", source = "boss", category = "dungeon"}-- Moon-Blessed Storage Crate
DVD.ActiveItems[245434] = { decorID = 1323, model3D = 1005503, expansion = "Warlords of Draenor", zone = "Iron Docks", source = "boss", category = "dungeon"}-- Orgrimmar Sconce
DVD.ActiveItems[247913] = { decorID = 4027, model3D = 1361708, expansion = "Legion", zone = "Court of Stars", source = "boss", category = "dungeon"}-- Ornate Suramar Table
DVD.ActiveItems[245938] = { decorID = 1893, model3D = 5360239, expansion = "The War Within", zone = "Priory of the Sacred Flame", source = "boss", category = "dungeon"}-- Overgrown Arathi Trellis
DVD.ActiveItems[279211] = { decorID = 25293, model3D = 7277191, expansion = "Midnight", zone = "Altar of Fangs", source =  "boss", category = "dungeon"} -- Pillar of the Fanged Altar
DVD.ActiveItems[256354] = { decorID = 11137, model3D = 4420033, expansion = "Dragonflight", zone = "Neltharus", source = "boss", category = "dungeon"}-- Qalashi Goulash
DVD.ActiveItems[278245] = { decorID = 26208, model3D = 1981805, expansion = "Battle for Azeroth", zone = "Kings' Rest", source =  "boss", category = "dungeon"} -- Royal Attendant's Coffin
DVD.ActiveItems[256683] = { decorID = 11284, model3D = 6190527, expansion = "Midnight", zone = "Windrunner Spire", source = "boss", category = "dungeon"}-- Silvermoon Training Dummy
DVD.ActiveItems[258744] = { decorID = 12204, model3D = 971695, expansion = "Warlords of Draenor", zone = "Skyreach", source = "boss", category = "dungeon"}-- Skyreach Circular Table
DVD.ActiveItems[246421] = { decorID = 2238, model3D = 197304, expansion = "Battle for Azeroth", zone = "Freehold", source = "boss", category = "dungeon"}-- Stolen Ironforge Seat
DVD.ActiveItems[248332] = { decorID = 4401, model3D = 936398, expansion = "Classic", zone = "The Deadmines", source = "boss", category = "dungeon"}-- Stormwind Footlocker
DVD.ActiveItems[245451] = { decorID = 1232, model3D = 1313217, expansion = "Legion", zone = "Neltharions Lair", source = "boss", category = "dungeon"}-- Thunder Totem Brazier
DVD.ActiveItems[245681] = { decorID = 1880, model3D = 6980179, expansion = "Battle for Azeroth", zone = "Shrine of the Storm", source = "boss", category = "dungeon"}-- Tidesage's Fireplace
DVD.ActiveItems[246846] = { decorID = 2512, model3D = 534950, expansion = "Mists of Pandaria", zone = "Temple of the Jade Serpant", source = "boss", category = "dungeon"}-- Tome of Pandaren Wisdom   
DVD.ActiveItems[246865] = { decorID = 2531, model3D = 4335906, expansion = "Classic", zone = "Karazhan (Legion Version)", source = "boss", category = "dungeon"}-- Tome of Reliquary Insights
DVD.ActiveItems[260359] = { decorID = 14330, model3D = 6431406, expansion = "Dragonflight", zone = "Algeth'ar Academy", source = "boss", category = "dungeon"}-- Valdrakken Bookcase
DVD.ActiveItems[256428] = { decorID = 11163, model3D = 3883458, expansion = "Dragonflight", zone = "Ruby Life Pools", source = "boss", category = "dungeon"}-- Valdrakken Hanging Lamp
DVD.ActiveItems[253451] = { decorID = 1137, model3D = 6839738, expansion = "Midnight", zone = "The Blinding  Vale", source = "boss", category = "dungeon"}-- Veilroot Fountain
DVD.ActiveItems[264336] = { decorID = 15574, model3D = 6210883, expansion = "Midnight", zone = "Voidscar Arena", source = "boss", category = "dungeon"}-- Voidlight Brazier
DVD.ActiveItems[258268] = { decorID = 11934, model3D = 5503818, expansion = "The War Within", zone = "DarkFlame Cleft", source = "boss", category = "dungeon"}-- Waxmaster's Candle Rack
end

do -- 📦 Events 7
DVD.ActiveItems[264343] = { decorID = 15583, model3D = 7136761, source = "drop", category = "event"} -- Cosmic Void Gravitational Orb
DVD.ActiveItems[264483] = { decorID = 15747, model3D = 6701007, source = "drop", category = "event"} -- "Cosmic Void Campfire"
DVD.ActiveItems[245294] = { decorID = 764, model3D = 5647269, expansion = "The War Within", source = "drop", category = "event"}-- Councilward's Jeweled Goblet
DVD.ActiveItems[262608] = { decorID = 14633, model3D = 6701001, source = "drop", category = "event" } -- "Void Elf Stool"
DVD.ActiveItems[257724] = { decorID = 11754, model3D = 1313472, expansion = "Legion", zone = "Broken Isles", source = "drop", category = "event"}-- Bloodtotem Banner
DVD.ActiveItems[245320] = { decorID = 1261, model3D = 5689822, expansion = "The War Within", zone = "Khaz Algar", source = "drop", category = "event"}-- Very Reliable Undermine Lamppost	
DVD.ActiveItems[245315] = { decorID = 1272, model3D = 5788649, sourceAction = "Scraps Heaps", source = "treasure", category = "event"} --"Trashfire Barrel"
end

do -- 📦 Boss Raids 35
DVD.ActiveItems[281213] = { decorID = 25474, model3D = 7949197,   expansion = "Midnight", zone = "The Unbinding of Kith'ix", source = "boss", category = "raid" } -- Kith'ix's Seal
DVD.ActiveItems[279500] = { decorID = 27043, model3D = 8117703,   expansion = "Midnight", zone = "The Venomous Abyss", source =  "boss", category = "raid"} -- "Rage of the Shackled" Mural 
DVD.ActiveItems[264494] = { decorID = 15758, model3D = 6391990,  expansion = "Midnight", zone = "The VoidSpire", source = "boss", category = "raid"}-- Banded Domanaar Storage Crate
DVD.ActiveItems[264187] = { decorID = 15467, model3D = 7317243, expansion = "Midnight", zone = "March on Quel'Danas", source = "boss", category = "raid"}-- Blessed Phoenix Egg
DVD.ActiveItems[264492] = { decorID = 15756, model3D = 7960828,  expansion = "Midnight", zone = "March on Quel'Danas", source = "boss", category = "raid"}-- Chaotic Void Maw
DVD.ActiveItems[279112] = { decorID = 26487, model3D = 2433564,  expansion = "Midnight", zone = "The Tidebound Grotto", source =  "boss", category = "raid"} -- Clumped Asteroidea
DVD.ActiveItems[267008] = { decorID = 18484, model3D = 1959305,  expansion = "Battle for Azeroth", zone = "Crucible of Storms", source = "boss", category = "raid"} -- Crucible Votive Rack
DVD.ActiveItems[269269] = { decorID = 20632, model3D = 6224355, expansion = "Midnight", zone = "The VoidSpire", source = "boss", category = "raid"}-- Devouring Ritual Spire
DVD.ActiveItems[267645] = { decorID = 19197, model3D = 7633281, expansion = "Midnight", zone = "The Dreamrift", source = "boss", category = "raid"}-- Dreamrift Vanquisher's Argent Trophy
DVD.ActiveItems[266886] = { decorID = 18397, model3D = 7556293, expansion = "Midnight", zone = "The Dreamrift", source = "boss", category = "raid"}-- Dreamrift Vanquisher's Gleaming Trophy
DVD.ActiveItems[265950] = { decorID = 17629, model3D = 7550712, expansion = "Midnight", zone = "The Dreamrift", source = "boss", category = "raid"}-- Dreamrift Vanquisher's Aureate Trophy
DVD.ActiveItems[264246] = { decorID = 15481, model3D = 5746809, expansion = "Midnight", zone = "The Dreamrift", source = "boss", category = "raid"}-- Eerie Iridescent Riftshroom
DVD.ActiveItems[264716] = { decorID = 16093, model3D = 6153828,   expansion = "Midnight", zone = "The Venomous Abyss", source =  "boss", category = "raid"} -- Hexed Tomb Brazier  
DVD.ActiveItems[253242] = { decorID = 9263, model3D = 6905426,  expansion = "Mists of Pandaria", zone = "Siege of Orgrimmar", source = "boss", category = "raid"}-- Horde Warlord's Throne
DVD.ActiveItems[264497] = { decorID = 15761, model3D = 7136760,  expansion = "Midnight", zone = "The VoidSpire", source = "boss", category = "raid"}-- Imperator's Torment Crystal
DVD.ActiveItems[279118] = { decorID = 26374, model3D = 1992950,   expansion = "Midnight", zone = "The Venomous Abyss", source =  "boss", category = "raid"} -- Lost Explorers Mailbox 		
DVD.ActiveItems[247235] = { decorID = 2606, model3D = 6225707,   expansion = "Midnight", zone = "Sporefall", source = "boss", category = "raid"}-- Luminous Rotshroom	
DVD.ActiveItems[256682] = { decorID = 11283, model3D = 1405830,  expansion = "Legion", zone = "Nighthold", source = "boss", category = "raid"} -- Magistrix's Garden Fountain
DVD.ActiveItems[267646] = { decorID = 19198, model3D = 7633282,  expansion = "Midnight", zone = "March on Quel'Danas", source = "boss", category = "raid"}-- March on Quel'Danas Vanquisher's Argent Trophy
DVD.ActiveItems[266885] = { decorID = 18396, model3D = 7556292,  expansion = "Midnight", zone = "March on Quel'Danas", source = "boss", category = "raid"}-- March on Quel'Danas Vanquisher's Gleaming Trophy
DVD.ActiveItems[265949] = { decorID = 17628, model3D = 7550710,  expansion = "Midnight", zone = "March on Quel'Danas", source = "boss", category = "raid"}-- March on Quel'Danas Vanquisher's Aureate Trophy
DVD.ActiveItems[279131] = { decorID = 25812, model3D = 7277190,   expansion = "Midnight", zone = "The Venomous Abyss", source =  "boss", category = "raid"} -- Pillar of the Coiled Isle 	 
DVD.ActiveItems[279115] = { decorID = 26205, model3D = 7515872,   expansion = "Midnight", zone = "The Venomous Abyss", source =  "boss", category = "raid"} -- Soulcoiler's Ritual Candle	
DVD.ActiveItems[262957] = { decorID = 14806, model3D = 7115753,  expansion = "Midnight", zone = "The VoidSpire", source = "boss", category = "raid"}-- Tattered Vanguard Banner
DVD.ActiveItems[279125] = { decorID = 25131, model3D = 7930280,   expansion = "Midnight", zone = "The Venomous Abyss", source =  "boss", category = "raid"} -- The Venomous Abyss Aureate Trophy
DVD.ActiveItems[279129] = { decorID = 25132, model3D = 7930281,   expansion = "Midnight", zone = "The Venomous Abyss", source =  "boss", category = "raid" } -- The Venomous Abyss Gleaming Trophy
DVD.ActiveItems[279127] = { decorID = 25133, model3D = 7930282,   expansion = "Midnight", zone = "The Venomous Abyss", source =  "boss", category = "raid" } -- The Venomous Abyss Argent Trophy
DVD.ActiveItems[279122] = { decorID = 25813, model3D = 7277192,   expansion = "Midnight", zone = "The Venomous Abyss", source =  "boss", category = "raid"} -- Venom-Fanged Font 			 
DVD.ActiveItems[272361] = { decorID = 21952, model3D = 7277208,   expansion = "Midnight", zone = "The Venomous Abyss", source =  "boss", category = "raid"} -- Venomous Pyre
DVD.ActiveItems[244343] = { decorID = 1426, model3D = 6870560,   expansion = "Midnight", zone = "The Venomous Abyss", source =  "boss", category = "raid"} -- Vessel of the Howling Ossuary 
DVD.ActiveItems[264491] = { decorID = 15755, model3D = 6210896,  expansion = "Midnight", zone = "The VoidSpire", source = "boss", category = "raid"} -- Voidbound Holding Cell
DVD.ActiveItems[268049] = { decorID = 19252, model3D = 7633283, expansion = "Midnight", zone = "The VoidSpire", source = "boss", category = "raid"}-- Voidspire Vanquisher's Argent Trophy	
DVD.ActiveItems[266887] = { decorID = 18398, model3D = 7556294, expansion = "Midnight", zone = "The VoidSpire", source = "boss", category = "raid"}-- Voidspire Vanquisher's Gleaming Trophy
DVD.ActiveItems[265951] = { decorID = 17630, model3D = 7550713, expansion = "Midnight", zone = "The VoidSpire", source = "boss", category = "raid"}-- Voidspire Vanquisher's Aureate Trophy
DVD.ActiveItems[264498] = { decorID = 15762, model3D = 7302402,  expansion = "Midnight", zone = "The VoidSpire", source = "boss", category = "raid"} -- Voltaic Trigore Egg
end

do -- 📦 Darkshore and Ral'kala Rares 8 
DVD.ActiveItems[245462] = { decorID = 840, model3D = 2530077, expansion = "Battle for Azeroth", zone = "Darkshore Rares", category = "rare",   source = "drop"}-- Banshee Queen's Banner
DVD.ActiveItems[245627] = { decorID = 1836, model3D = 6938369, expansion = "Battle for Azeroth", zone = "Darkshore Rares", category = "rare",  source = "drop"} -- Elven Temple Brazier
DVD.ActiveItems[246110] = { decorID = 2000, model3D = 6980565, expansion = "Battle for Azeroth", zone = "Darkshore Rares", category = "rare",  source = "drop"}	-- Filigree Moon Sconce
DVD.ActiveItems[241066] = { decorID = 948, model3D = 6431408, expansion = "Battle for Azeroth", zone = "Darkshore Rares", category = "rare",  source = "drop"}-- Forsaken Spiked Brazier

DVD.ActiveItems[263874] = { decorID = 15284, model3D = 6153816, source = "drop", category = "rare"} -- Emerald-Encrusted Amani Ritual Skull
DVD.ActiveItems[278154] = { decorID = 25337, model3D = 2025842, source = "drop", category = "rare"} -- Hooked Net Trap
DVD.ActiveItems[278374] = { decorID = 22147, model3D = 7808628, source = "drop", category = "rare"} -- Preyhunter's Fanged Bust
DVD.ActiveItems[278378] = { decorID = 24890, model3D = 7808625, source = "drop", category = "rare"} -- Preyhunter's Scaled Bust
end

do -- 📦 Treasures  259864 (Sathren Azuredawn)10
DVD.ActiveItems[243106] = { decorID = 1173, model3D = 4381789, sourceAction = "Triple-Locked Safebox", soldBy = {259864}, source = "treasure", category = "treasure"}-- Gemmed Eversong Lantern	
DVD.ActiveItems[245282] = { decorID = 1195, model3D = 4478904, sourceAction = "Incomplete Book of Sonnets", soldBy = {259864}, source = "treasure", category = "treasure"}-- Silvermoon Library Bookcase
DVD.ActiveItems[263211] = { decorID = 14977, model3D = 6025940, sourceAction = "Gift of the Phoenix", soldBy = {259864}, source = "treasure", category = "treasure"} -- Gilded Eversong Cup
DVD.ActiveItems[251912] = { decorID = 8875, model3D = 6051298, sourceAction = "Stone Vat", soldBy = {259864}, source = "treasure", category = "treasure"}-- Goldenmist Grapes
DVD.ActiveItems[262467] = { decorID = 14597, model3D = 6700999, sourceAction = "Stellar Stash", source = "treasure", category = "treasure"} -- "Void Elf Round Table"
DVD.ActiveItems[264482] = { decorID = 15746, model3D = 6701004, sourceAction = "Malignant Chest", source = "treasure", category = "treasure"} -- "Void Elf Torch"
DVD.ActiveItems[245449] = {decorID = 674, model3D = 1096835, sourceAction = "Withered Army Training", source = "treasure", category = "treasure"}-- Ancient Elven Highback Chair
DVD.ActiveItems[248934] = { decorID = 5111, model3D = 629723, soldBy = {252312}, source = "treasure", noxp = true, category = "treasure" } -- Golden Cloud Serpent Treasure Chest
DVD.ActiveItems[262616] = { decorID = 14641, model3D = 6935640, sourceAction = "Forgotten Ink and Quill", source = "treasure", noxp = true, category = "treasure"} -- Lively Songwriter's Quill
DVD.ActiveItems[246416] = { decorID = 2233, model3D = 6326882, soldBy = {255114}, sourceAction = "Reliquary's Lost Paint Supplies", source = "treasure", noxp = true, category = "treasure" } -- Waterlogged Haranir Pigment Bowl
end


do--Gather Argus?
DVD.ActiveItems[282164] = { decorID = 28632, model3D = 1616725, source = "drop" } -- Eredath Worktable

end

-- DVD.ActiveItems[246960] = { decorID = 2589, model3D = 6225717, cam = {x=0.00, z=0.36, y=2.00, zf=2.4}, soldBy = {240407}, source = "vendor"} possibly removed


end)(...);

-- ------------------------------------------------------------
-- SECTION: Data/ActiveItems_Quests.lua
-- ------------------------------------------------------------
(function(...)
-- ============================================================
-- Decor Vendor Data
-- Expansions/ActiveItems.lua
-- Combined ActiveItems database
--minInterface = 120007
-- ============================================================
-- Total Compiled Items: 2121
--232 soldby

local addonName, DVD = ...

DVD.ActiveItems = DVD.ActiveItems or {}
--244





do -- 🏪 VENDOR NPC: 1465 (Drac Roughcut)
DVD.ActiveItems[246422] = { decorID = 2239, model3D = 197430, soldBy = {1465}, source = "quest", noxp = true } -- Thelsamar Hanging Lantern
end

do -- 🏪 VENDOR NPC: 2140 (Edwin Harly)
DVD.ActiveItems[257412] = { decorID = 11498, model3D = 304495, soldBy = {2140}, source = "quest", noxp = true } -- Stoppered Gilnean Barrel
end

do -- 🏪 VENDOR NPC: 14624 (Master Smith Burninate)
DVD.ActiveItems[245333] = { decorID = 1315, model3D = 6877809, soldBy = {14624}, source = "quest", noxp = true } -- Shadowforge Wooden Box
DVD.ActiveItems[246409] = { decorID = 2226, model3D = 197155, soldBy = {14624}, source = "quest", noxp = true } -- Shadowforge Grinding Wheel
end

do -- 🏪 VENDOR NPC: 25206 (Ahlurglgr)
DVD.ActiveItems[258220] = { decorID = 11906, model3D = 1091581, soldBy = {25206}, source = "quest", noxp = true } -- Murloc Driftwood Hut
end

do -- 🏪 VENDOR NPC: 27391 (Woodsman Drake)
DVD.ActiveItems[248622] = { decorID = 4448, model3D = 1048173, soldBy = {27391}, source = "quest", noxp = true } -- Wooden Outhouse
end

do -- 🏪 VENDOR NPC: 44114 (Wilkinson)
DVD.ActiveItems[245624] = { decorID = 1833, model3D = 464019, soldBy = {44114}, source = "quest", noxp = true } -- Waning Wood Fence
DVD.ActiveItems[256905] = { decorID = 11305, model3D = 322634, soldBy = {44114}, source = "quest", noxp = true } -- Small Gilnean Table
end

do -- 🏪 VENDOR NPC: 44337 (Maurice Essman)
DVD.ActiveItems[244777] = { decorID = 1481, model3D = 304416, soldBy = {44337}, source = "quest", noxp = true } -- Surwich Peddler's Wagon
end

do -- 🏪 VENDOR NPC: 48258 (Willard Harrington)
DVD.ActiveItems[256903] = { decorID = 11301, model3D = 304626, soldBy = {48258}, source = "quest", noxp = true } -- Gilnean Banded Crate

end

do -- 🏪 VENDOR NPC: 50304 (Captain Donald Adams)
DVD.ActiveItems[245504] = { decorID = 923, model3D = 397900, soldBy = {50304}, source = "quest", noxp = true } -- Lordaeron Fence
DVD.ActiveItems[245505] = { decorID = 924, model3D = 397901, soldBy = {50304}, source = "quest", noxp = true } -- Lordaeron Fencepost
end

do -- 🏪 VENDOR NPC: 50483 (Brave Tuho)
DVD.ActiveItems[243335] = { decorID = 1281, model3D = 6711674, soldBy = {50483}, source = "quest", noxp = true } -- Tauren Bluff Rug

end

do -- 🏪 VENDOR NPC: 59698 (Brother Furtrim)
DVD.ActiveItems[264349] = { decorID = 15595, model3D = 7508746, soldBy = {59698}, source = "quest", noxp = true } -- Kun-Lai Lacquered Rickshaw
end

do -- 🏪 VENDOR NPC: 64001 (Sage Lotusbloom Horde) 64032 (Sage Whiteheart Alliance)
DVD.ActiveItems[247729] = { decorID = 3869, model3D = 519135, soldBy = {64001, 64032}, source = "quest", noxp = true } -- Pandaren Stone Lamppost
DVD.ActiveItems[264362] = { decorID = 15605, model3D = 576300, soldBy = {64001, 64032}, source = "quest", noxp = true } -- Golden Pandaren Privacy Screen
end

do -- 🏪 VENDOR NPC: 78564 (Sergeant Crowler Alliance)
DVD.ActiveItems[248334] = { decorID = 4403, model3D = 7571145, soldBy = {78564}, source = "quest", noxp = true } -- Stormwind Wooden Bench
DVD.ActiveItems[248335] = { decorID = 4404, model3D = 953802, soldBy = {78564}, source = "quest", noxp = true } -- Stormwind Wooden Stool
DVD.ActiveItems[248660] = { decorID = 4485, model3D = 943720, soldBy = {78564}, source = "quest", noxp = true } -- Stormwind Workbench
DVD.ActiveItems[248661] = { decorID = 4486, model3D = 949629, soldBy = {78564}, source = "quest", noxp = true } -- Northshire Scribe's Desk
DVD.ActiveItems[248799] = { decorID = 4816, model3D = 950767, soldBy = {78564}, source = "quest", noxp = true } -- Wooden Storage Crate
DVD.ActiveItems[248800] = { decorID = 4818, model3D = 969975, soldBy = {78564}, source = "quest", noxp = true } -- Architect's Drafting Table
DVD.ActiveItems[248810] = { decorID = 4844, model3D = 7151868, soldBy = {78564}, source = "quest", noxp = true } -- Rough Wooden Chair
end

do -- 🏪 VENDOR NPC: 79774 (Sergeant Grimjaw Horde)
DVD.ActiveItems[244315] = { decorID = 1407, model3D = 979433, soldBy = {79774}, source = "quest", noxp = true } -- Orcish Warlord's Planning Table
DVD.ActiveItems[244320] = { decorID = 1412, model3D = 996200, soldBy = {79774}, source = "quest", noxp = true } -- Youngling's Courser Toys
DVD.ActiveItems[245438] = { decorID = 1318, model3D = 971699, soldBy = {79774}, source = "quest", noxp = true } -- Frostwolf Bookcase
end

do -- 🏪 VENDOR NPC: 85950 (Trader Caerel)
DVD.ActiveItems[245425] = { decorID = 928, model3D = 917996, soldBy = {85950}, source = "quest", noxp = true } -- Hanging Draenethyst Light
DVD.ActiveItems[251477] = { decorID = 8186, model3D = 875146, soldBy = {85950}, source = "quest", noxp = true } -- Draenic Wooden Table
DVD.ActiveItems[251478] = { decorID = 8187, model3D = 875150, soldBy = {85950}, source = "quest", noxp = true } -- Square Draenic Table
DVD.ActiveItems[251548] = { decorID = 8239, model3D = 916279, soldBy = {85950}, source = "quest", noxp = true } -- Draenic Fence
DVD.ActiveItems[251549] = { decorID = 8240, model3D = 944218, soldBy = {85950}, source = "quest", noxp = true } -- Emblem of the Naaru's Blessing
DVD.ActiveItems[251640] = { decorID = 8772, model3D = 942422, soldBy = {85950}, source = "quest", noxp = true } -- Draenic Forge
DVD.ActiveItems[251653] = { decorID = 8785, model3D = 7273283, soldBy = {85950}, source = "quest", noxp = true } -- Draenethyst Lamppost
DVD.ActiveItems[251654] = { decorID = 8786, model3D = 7273284, soldBy = {85950}, source = "quest", noxp = true } -- Large Karabor Fountain
end

do -- 🏪 VENDOR NPC: 87775 (Ruuan the Seer)
DVD.ActiveItems[258741] = { decorID = 12201, model3D = 968336, soldBy = {87775}, source = "quest", noxp = true } -- Writings of Reshad the Outcast
DVD.ActiveItems[258745] = { decorID = 12205, model3D = 7277023, soldBy = {87775}, source = "quest", noxp = true } -- High Arakkoan Library Shelf
DVD.ActiveItems[258748] = { decorID = 12208, model3D = 7277026, soldBy = {87775}, source = "quest", noxp = true } -- "Rising Glory of Rukhmar" Statue
DVD.ActiveItems[258749] = { decorID = 12209, model3D = 1113349, soldBy = {87775}, source = "quest", noxp = true } -- Uncorrupted Eye of Terokk
end

do -- 🏪 VENDOR NPC: 88126 (Maybell Maclure-Stonefield)
DVD.ActiveItems[253527] = { decorID = 9424, model3D = 936454, soldBy = {88126}, source = "quest", noxp = true } -- Goldshire Wardrobe
end

do -- 🏪 VENDOR NPC: 89939 (Berazus)
DVD.ActiveItems[246864] = { decorID = 2530, model3D = 4298560, soldBy = {89939}, source = "quest", noxp = true } -- Tome of the Lost Dragon
end

do -- 🏪 VENDOR NPC: 108017 (Torv Dubstomp)
DVD.ActiveItems[245405] = { decorID = 1251, model3D = 6711671, soldBy = {108017}, source = "quest", noxp = true } -- Large Highmountain Drum
DVD.ActiveItems[245409] = { decorID = 1309, model3D = 6877680, soldBy = {108017}, source = "quest", noxp = true } -- Dried Whitewash Corn
DVD.ActiveItems[245453] = { decorID = 1235, model3D = 1322950, soldBy = {108017}, source = "quest", noxp = true } -- Whitewash River Basket
DVD.ActiveItems[245456] = { decorID = 1287, model3D = 1253406, soldBy = {108017}, source = "quest", noxp = true } -- Warbrave's Brazier
DVD.ActiveItems[245457] = { decorID = 1294, model3D = 1323065, soldBy = {108017}, source = "quest", noxp = true } -- Riverbend Netting
DVD.ActiveItems[245461] = { decorID = 1291, model3D = 1305130, soldBy = {108017}, source = "quest", noxp = true } -- Tauren Vertical Windmill
DVD.ActiveItems[257397] = { decorID = 11487, model3D = 1345313, soldBy = {108017}, source = "quest", noxp = true } -- Tauren Storyteller's Frame
DVD.ActiveItems[257401] = { decorID = 11491, model3D = 1255331, soldBy = {108017}, source = "quest", noxp = true } -- Skyhorn Banner
DVD.ActiveItems[257722] = { decorID = 11752, model3D = 1255418, soldBy = {108017}, source = "quest", noxp = true } -- Hanging Arrow Kite
DVD.ActiveItems[257723] = { decorID = 11753, model3D = 1255422, soldBy = {108017}, source = "quest", noxp = true } -- Skyhorn Eagle Kite
DVD.ActiveItems[260698] = { decorID = 14379, model3D = 1255019, soldBy = {108017}, source = "quest", noxp = true } -- Kobold Trassure Pile
DVD.ActiveItems[264477] = { decorID = 15741, model3D = 1253823, soldBy = {108017}, source = "quest", noxp = true } -- Thunder Totem Mailbox
end

do -- 🏪 VENDOR NPC: 108537 (Crafty Palu)
DVD.ActiveItems[258221] = { decorID = 11907, model3D = 1091587, soldBy = {108537}, source = "quest", noxp = true } -- Driftwood Junk Pile
end

do -- 🏪 VENDOR NPC: 109306 (Myria Glenbrook)
DVD.ActiveItems[245258] = { decorID = 1692, model3D = 1096759, soldBy = {109306}, source = "quest", noxp = true } -- Val'sharah Bookcase
DVD.ActiveItems[245698] = { decorID = 1882, model3D = 1096764, soldBy = {109306}, source = "quest", noxp = true } -- Kaldorei Stone Fence
end

do -- 🏪 VENDOR NPC: 115805 (Hoddruc Bladebender)
DVD.ActiveItems[256331] = { decorID = 11131, model3D = 7385423, soldBy = {115805}, source = "quest", noxp = true } -- Shadowforge Lamppost
end

do -- 🏪 VENDOR NPC: 127151 (Toraan the Revered)
DVD.ActiveItems[245422] = { decorID = 930, model3D = 979926, soldBy = {127151}, source = "quest", note = "Use Teleporter Pad in Legion Dalaran to get to the ship", noxp = true } -- Draenic Bookcase
DVD.ActiveItems[251480] = { decorID = 8189, model3D = 902396, soldBy = {127151}, source = "quest", note = "Use Teleporter Pad in Legion Dalaran to get to the ship", noxp = true } -- Draenic Wooden Wall Shelf
end

do -- 🏪 VENDOR NPC: 191025 (Lifecaller Tzadrak)
DVD.ActiveItems[246863] = { decorID = 2529, model3D = 4298559, soldBy = {191025}, source = "quest", noxp = true } -- Open Tome of the Dragon's Dedication
end

do -- 🏪 VENDOR NPC: 193659 (Provisioner Thom)
DVD.ActiveItems[250912] = { decorID = 7835, model3D = 6892651, soldBy = {193659}, source = "quest", noxp = true } -- Draconic Crafter's Forge
end

do -- 🏪 VENDOR NPC: 196637 (Tethalash)
DVD.ActiveItems[249549] = { decorID = 5560, model3D = 4528488, soldBy = {196637}, source = "quest" } -- Draconic Crafter's Table
end

do -- 🏪 VENDOR NPC: 216285 (Ellandrieth)
DVD.ActiveItems[248401] = { decorID = 4423, model3D = 7146887, soldBy = {216285}, source = "quest", noxp = true } -- Ornamental Kaldorei Glaive
DVD.ActiveItems[251022] = { decorID = 7896, model3D = 4756256, soldBy = {216285}, source = "quest", noxp = true } -- Bel'ameth Traveler's Pack
end

do -- 🏪 VENDOR NPC: 216286 (Moon Priestess Lasara)
DVD.ActiveItems[257352] = { decorID = 11454, model3D = 4690349, soldBy = {216286}, source = "quest", noxp = true } -- Large Brazier of Elune
end

do -- 🏪 VENDOR NPC: 217642 (Nalina Ironsong)
DVD.ActiveItems[260583] = { decorID = 14360, model3D = 4892782, soldBy = {217642}, source = "quest", noxp = true } -- Arathi Bartender's Shelves
end

do -- 🏪 VENDOR NPC: 251091 (Nael Silvertongue)
DVD.ActiveItems[257418] = { decorID = 11499, model3D = 6210870, soldBy = {251091}, source = "quest"} -- Ornate Sin'dorei Sconce
end

do -- 🏪 VENDOR NPC: 251259 (Mothkeeper Wew'tam)
DVD.ActiveItems[263038] = { decorID = 14824, model3D = 4899957, soldBy = {251259}, source = "quest"} -- Haranir Reclined Bed
DVD.ActiveItems[264243] = { decorID = 15478, model3D = 5161737, soldBy = {251259}, source = "quest"} -- Firm Haranir Pillow
DVD.ActiveItems[264245] = { decorID = 15480, model3D = 5161741, soldBy = {251259}, source = "quest"} -- Warm Haranir Blanket
end

do -- 🏪 VENDOR NPC: 252043 (Halenthos Brightstride)
DVD.ActiveItems[245411] = { decorID = 947, model3D = 6431407, soldBy = {252043}, source = "quest", noxp = true } -- Dark Ship's Lantern
DVD.ActiveItems[253251] = { decorID = 9267, model3D = 1598111, soldBy = {252043}, source = "quest", noxp = true } -- Blightfire Candle
end

do -- 🏪 VENDOR NPC: 251911 (Stacks Topskimmer) 231409 (Smaks Topskimmer)
DVD.ActiveItems[243321] = { decorID = 1267, model3D = 5700691, soldBy = {251911}, source = "quest", noxp = true } -- Cartel Head's Schmancy Desk
DVD.ActiveItems[245303] = { decorID = 827, model3D = 5900860, soldBy = {251911}, source = "quest", noxp = true } -- Rocket-Unpowered Rocket
DVD.ActiveItems[245306] = { decorID = 825, model3D = 5793099, soldBy = {251911}, source = "quest", noxp = true } -- Cozy Four-Pipe Bed
DVD.ActiveItems[245308] = { decorID = 1274, model3D = 5793083, soldBy = {251911}, source = "quest", noxp = true } -- "Elegant" Lawn Flamingo
DVD.ActiveItems[245310] = { decorID = 1276, model3D = 5793102, soldBy = {251911}, source = "quest", noxp = true } -- Reinforced Goblin Umbrella
DVD.ActiveItems[245325] = { decorID = 1266, model3D = 5689844, soldBy = {251911}, source = "quest", noxp = true } -- Undermine Market Stall
DVD.ActiveItems[260700] = { decorID = 14381, model3D = 5689810, soldBy = {251911}, source = "quest", noxp = true } -- Gob-chanical Trash Heap
end

do -- 🏪 VENDOR NPC: 252312 (Second Chair Pawdo)
DVD.ActiveItems[245259] = { decorID = 1693, model3D = 1096761, soldBy = {252312}, source = "quest", noxp = true } -- Small Val'sharah Bookcase
DVD.ActiveItems[246487] = { decorID = 2330, model3D = 6699745, soldBy = {252312}, source = "quest", noxp = true } -- Gnomish Tesla Coil
DVD.ActiveItems[247915] = { decorID = 4029, model3D = 1361710, soldBy = {252312}, source = "quest", noxp = true } -- Square Suramar Table
DVD.ActiveItems[248116] = { decorID = 4172, model3D = 4290181, soldBy = {252312}, source = "quest", noxp = true } -- Valdrakken Chandelier
DVD.ActiveItems[253173] = { decorID = 9247, model3D = 7262874, soldBy = {252312}, source = "quest", noxp = true } -- Meadery Storage Barrel
end

do -- 🏪 VENDOR NPC: 252316 (Delphine)
DVD.ActiveItems[252392] = { decorID = 9041, model3D = 1602483, soldBy = {252316}, source = "quest", noxp = true } -- Admiral's Chandelier
end

do -- 🏪 VENDOR NPC: 252345 (Pearl Barlow)
DVD.ActiveItems[252386] = { decorID = 9035, model3D = 1602427, soldBy = {252345}, source = "quest", noxp = true } -- Admiralty's Upholstered Chair
DVD.ActiveItems[252400] = { decorID = 9049, model3D = 1852941, soldBy = {252345}, source = "quest", noxp = true } -- Tiragarde Emblem
DVD.ActiveItems[252403] = { decorID = 9052, model3D = 1852975, soldBy = {252345}, source = "quest", noxp = true } -- Admiral's Bed
DVD.ActiveItems[252406] = { decorID = 9055, model3D = 2023436, soldBy = {252345}, source = "quest", noxp = true } -- Green Boralus Market Tent
DVD.ActiveItems[252754] = { decorID = 9166, model3D = 1887706, soldBy = {252345}, source = "quest", noxp = true } -- Seaworthy Boralus Bell

end

do -- 🏪 VENDOR NPC: 252498 (Corbin Branbell)
DVD.ActiveItems[245615] = { decorID = 1801, model3D = 6930894, soldBy = {252498}, source = "quest", noxp = true } -- Bradensbrook Smoke Lantern
DVD.ActiveItems[245616] = { decorID = 1802, model3D = 6930897, soldBy = {252498}, source = "quest", noxp = true } -- Bradensbrook Thorned Well
end

do -- 🏪 VENDOR NPC: 252873 (Morta Gage)
DVD.ActiveItems[253174] = { decorID = 9248, model3D = 305201, soldBy = {252873}, source = "quest" } -- Dried Gilnean Roses
DVD.ActiveItems[253175] = { decorID = 9249, model3D = 651497, soldBy = {252873}, source = "quest" } -- Hyjal Climbing Vine
DVD.ActiveItems[253176] = { decorID = 9250, model3D = 774267, soldBy = {252873}, source = "quest" } -- Ancient Zandalari Ritual Scroll
DVD.ActiveItems[253177] = { decorID = 9251, model3D = 1327768, soldBy = {252873}, source = "quest" } -- Pylon Fragment
DVD.ActiveItems[253178] = { decorID = 9252, model3D = 1383910, soldBy = {252873}, source = "quest" } -- Inactive Filigree Moon Lamp
DVD.ActiveItems[253179] = { decorID = 9253, model3D = 1611709, soldBy = {252873}, source = "quest" } -- Ornamental Proudmoore Anchor
DVD.ActiveItems[253542] = { decorID = 9439, model3D = 874421, soldBy = {252873}, source = "quest" } -- Scarred Orcish Spear
DVD.ActiveItems[253543] = { decorID = 9440, model3D = 902697, soldBy = {252873}, source = "quest" } -- Clefthoof Hide Rug
DVD.ActiveItems[253544] = { decorID = 9441, model3D = 985164, soldBy = {252873}, source = "quest" } -- Weathered History of the Warchiefs
DVD.ActiveItems[253598] = { decorID = 9475, model3D = 194802, soldBy = {252873}, source = "quest" } -- Banner of the Ebon Blade
DVD.ActiveItems[253700] = { decorID = 9624, model3D = 1674723, soldBy = {252873}, source = "quest" } -- Sandy Vulpera Banner
DVD.ActiveItems[278038] = { decorID = 26202, model3D = 5658299, soldBy = {252873}, source =  "quest"} -- Arathor Toy Sword
--DVD.ActiveItems[278044] = { decorID = 26201, model3D = 5503816, soldBy = {252873}, source =  "quest"} -- Hanging Candles removed currently
DVD.ActiveItems[278694] = { decorID = 26651, model3D = 526368, soldBy = {252873}, source =  "quest"} -- Stormstout Hanging Lantern
end

do -- 🏪 VENDOR NPC: 252887 (Chert) 221390 (Waxmonger Squick)
DVD.ActiveItems[253020] = { decorID = 9178, model3D = 4860701, soldBy = {252887}, source = "quest", noxp = true } -- Earthen Etched Throne
DVD.ActiveItems[253040] = { decorID = 9188, model3D = 5248936, soldBy = {252887}, source = "quest", noxp = true } -- Coreway Sentinel Lamppost
DVD.ActiveItems[253172] = { decorID = 9246, model3D = 7262833, soldBy = {252887}, source = "quest", noxp = true } -- Gundargaz Grand Keg
end

do -- 🏪 VENDOR NPC: 252901 (Cinnabar)
DVD.ActiveItems[253021] = { decorID = 9179, model3D = 4896177, soldBy = {252901}, source = "quest", noxp = true } -- Freywold Bench
DVD.ActiveItems[253035] = { decorID = 9183, model3D = 4896174, soldBy = {252901}, source = "quest", noxp = true } -- Freywold Seat
DVD.ActiveItems[253166] = { decorID = 9240, model3D = 4906199, soldBy = {252901}, source = "quest", noxp = true } -- Freywold Fountain
end

do -- 🏪 VENDOR NPC: 252969 (Jocenna)
DVD.ActiveItems[245558] = { decorID = 1747, model3D = 6924250, soldBy = {252969}, source = "quest", noxp = true } -- Elaborate Suramar Window
DVD.ActiveItems[247842] = { decorID = 3981, model3D = 1352412, soldBy = {252969}, source = "quest", noxp = true } -- Nightborne Merchant's Stall
DVD.ActiveItems[247911] = { decorID = 4025, model3D = 1361686, soldBy = {252969}, source = "quest", noxp = true } -- Shal'dorei Seat
DVD.ActiveItems[247914] = { decorID = 4028, model3D = 1361709, soldBy = {252969}, source = "quest", noxp = true } -- Covered Ornate Suramar Table
DVD.ActiveItems[247917] = { decorID = 4031, model3D = 1361714, soldBy = {252969}, source = "quest", noxp = true } -- Covered Small Suramar Table
DVD.ActiveItems[248009] = { decorID = 4040, model3D = 1309274, soldBy = {252969}, source = "quest", noxp = true } -- Suramar Window
end

do -- 🏪 VENDOR NPC: 253434 (Sileas Duskvine)
DVD.ActiveItems[245701] = { decorID = 1885, model3D = 1096883, soldBy = {253434}, source = "quest", noxp = true } -- Elven Round Table
end

do -- 🏪 VENDOR NPC: 255114 (Maku)
DVD.ActiveItems[245535] = { decorID = 1726, model3D = 6310382, soldBy = {255114}, source = "quest", noxp = true } -- Sturdy Haranir Handcart
DVD.ActiveItems[246407] = { decorID = 2224, model3D = 6326912, soldBy = {255114}, source = "quest", noxp = true } -- Stoppered Spring Water Gourd
DVD.ActiveItems[246415] = { decorID = 2232, model3D = 6326881, soldBy = {255114}, source = "quest", noxp = true } -- Ruddy Haranir Pigment Bowl
DVD.ActiveItems[247234] = { decorID = 2605, model3D = 6225702, soldBy = {255114}, source = "quest", noxp = true } -- Rustic Harandar Planter
DVD.ActiveItems[252045] = { decorID = 8993, model3D = 6225718, soldBy = {255114}, source = "quest", noxp = true } -- Fungal Pergola
DVD.ActiveItems[253443] = { decorID = 1080, model3D = 6796713, soldBy = {255114}, source = "quest", noxp = true } -- Replica Sky's Hope
DVD.ActiveItems[253467] = { decorID = 1147, model3D = 6055100, soldBy = {255114}, source = "quest", noxp = true } -- Rutaani Sporepod
DVD.ActiveItems[254319] = { decorID = 10327, model3D = 6225721, soldBy = {255114}, source = "quest", noxp = true } -- Root-Woven Door
DVD.ActiveItems[254878] = { decorID = 10778, model3D = 6225720, soldBy = {255114}, source = "quest", noxp = true } -- Root-Woven Window
DVD.ActiveItems[262614] = { decorID = 14639, model3D = 6796710, soldBy = {255114}, source = "quest", noxp = true } -- Harandar Runestone
DVD.ActiveItems[262906] = { decorID = 14799, model3D = 6310371, soldBy = {255114}, source = "quest", noxp = true } -- Harandar Anvil
DVD.ActiveItems[263020] = { decorID = 14809, model3D = 4732018, soldBy = {255114}, source = "quest", noxp = true } -- Ward of the Shul'ka
DVD.ActiveItems[263037] = { decorID = 14823, model3D = 4732015, soldBy = {255114}, source = "quest", noxp = true } -- Replica Wey'nan's Ward
DVD.ActiveItems[263041] = { decorID = 14827, model3D = 6252867, soldBy = {255114}, source = "quest", noxp = true } -- Replica Root of the World
DVD.ActiveItems[263196] = { decorID = 14968, model3D = 6252873, soldBy = {255114}, source = "quest", noxp = true } -- Harandar Glowvine Lantern
DVD.ActiveItems[263315] = { decorID = 15155, model3D = 5163359, soldBy = {255114}, source = "quest", noxp = true } -- Bubbling Haranir Cauldron
DVD.ActiveItems[264178] = { decorID = 15463, model3D = 6326888, soldBy = {255114}, source = "quest", noxp = true } -- Harandar Charcuterie Board
DVD.ActiveItems[264262] = { decorID = 15497, model3D = 6252870, soldBy = {255114}, source = "quest", noxp = true } -- Haranir Whistling Arrow
DVD.ActiveItems[266259] = { decorID = 17886, model3D = 6310381, soldBy = {255114}, source = "quest", noxp = true } -- Altar of the Shul'ka
end

do -- 🏪 VENDOR NPC: 256783 (Gabbun)
DVD.ActiveItems[258262] = { decorID = 11930, model3D = 5169937, soldBy = {256783}, source = "quest", noxp = true } -- Kobold Digger's Chair
DVD.ActiveItems[258264] = { decorID = 11931, model3D = 5169939, soldBy = {256783}, source = "quest", noxp = true } -- Kobold Candle Trio
DVD.ActiveItems[258265] = { decorID = 11932, model3D = 5169958, soldBy = {256783}, source = "quest", noxp = true } -- Kobold Wagon
DVD.ActiveItems[258267] = { decorID = 11933, model3D = 5169960, soldBy = {256783}, source = "quest", noxp = true } -- Candle-Festooned Wooden Awning
end

do -- 🏪 VENDOR NPC: 256826 (Mrgrgrl)
DVD.ActiveItems[258222] = { decorID = 11908, model3D = 1091599, soldBy = {256826}, source = "quest", noxp = true } -- Shellscale Standard
end

do -- 🏪 VENDOR NPC: 256946 (Duskcaller Erthix)
DVD.ActiveItems[258742] = { decorID = 12202, model3D = 968424, soldBy = {256946}, source = "quest", noxp = true } -- Scroll of the Adherent
end

do -- 🏪 VENDOR NPC: 259864 (Sathren Azuredawn)
DVD.ActiveItems[244783] = { decorID = 1489, model3D = 6856603, soldBy = {259864}, source = "quest", noxp = true } -- Majestic Lightwood Table
DVD.ActiveItems[245992] = { decorID = 1908, model3D = 6985813, soldBy = {259864}, source = "quest", noxp = true } -- Ornate Silvermoon Candelabra
DVD.ActiveItems[253485] = { decorID = 1159, model3D = 6036095, soldBy = {259864}, source = "quest", noxp = true } -- Sin'dorei Honor Stone
DVD.ActiveItems[262610] = { decorID = 14635, model3D = 6701008, soldBy = {259864}, source = "quest", noxp = true } -- Swirling Ritual Pedestal
DVD.ActiveItems[263231] = { decorID = 15062, model3D = 6050876, soldBy = {259864}, source = "quest", noxp = true } -- Silvermoon Curio Shelves
DVD.ActiveItems[264660] = { decorID = 15895, model3D = 6701018, soldBy = {259864}, source = "quest", noxp = true } -- Ren'dorei Spired Tent
DVD.ActiveItems[265106] = { decorID = 16691, model3D = 6684020, soldBy = {259864}, source = "quest", noxp = true } -- Farstriders' Pride Statue
DVD.ActiveItems[265631] = { decorID = 17294, model3D = 6684021, soldBy = {259864}, source = "quest", noxp = true } -- Farstriders' Glory Statue
DVD.ActiveItems[251914] = { decorID = 8877, model3D = 6051300, soldBy = {259864}, source = "quest", noxp = true } -- Sumptuous Berry Pie
DVD.ActiveItems[246458] = { decorID = 2299, model3D = 6427293, soldBy = {259864}, source = "quest", noxp = true } -- Grand Aethercharged Crystal
DVD.ActiveItems[244538] = { decorID = 1442, model3D = 6367922, soldBy = {259864}, source = "quest", noxp = true } -- Silvermoon Sundial

end

do -- 🏪 VENDOR NPC: 259922 (Void Researcher Aemely)
DVD.ActiveItems[267209] = { decorID = 18800, model3D = 6701003, soldBy = {259922}, source = "quest", noxp = true } -- Open Void Elf Bedroll
DVD.ActiveItems[262351] = { decorID = 14554, model3D = 6700982, soldBy = {259922}, source = "quest", noxp = true } -- Ornate Cosmic Rug
DVD.ActiveItems[262606] = { decorID = 14631, model3D = 6700978, soldBy = {259922}, source = "quest", noxp = true } -- Smoldering Energy Forge
DVD.ActiveItems[264508] = { decorID = 15768, model3D = 6700991, soldBy = {259922}, source = "quest", noxp = true } -- Sturdy Void Elf Barricade

end

do -- 🏪 VENDOR NPC: 49877 (Captain Lancy Revshon)
DVD.ActiveItems[248336] = { decorID = 4405, model3D = 953804, soldBy = {49877}, source = "quest", noxp = true } -- Stormwind Wooden Table
DVD.ActiveItems[248618] = { decorID = 4444, model3D = 949210, soldBy = {49877}, source = "quest", noxp = true } -- Westfall Woven Basket
DVD.ActiveItems[248621] = { decorID = 4447, model3D = 1004965, soldBy = {49877}, source = "quest", noxp = true } -- Stormwind Arched Trellis
DVD.ActiveItems[248662] = { decorID = 4487, model3D = 950140, soldBy = {49877}, source = "quest", noxp = true } -- Jewelcrafter's Tent
DVD.ActiveItems[248797] = { decorID = 4814, model3D = 936393, soldBy = {49877}, source = "quest", noxp = true } -- City Wanderer's Candleholder
DVD.ActiveItems[248798] = { decorID = 4815, model3D = 950755, soldBy = {49877}, source = "quest", noxp = true } -- Northshire Barrel
DVD.ActiveItems[248801] = { decorID = 4819, model3D = 4618938, soldBy = {49877}, source = "quest", noxp = true } -- Stormwind Weapon Rack
DVD.ActiveItems[248938] = { decorID = 5115, model3D = 960094, soldBy = {49877}, source = "quest", noxp = true } -- Hooded Iron Lantern
DVD.ActiveItems[256673] = { decorID = 11274, model3D = 953668, soldBy = {49877}, source = "quest", noxp = true } -- Stormwind Forge
end

do -- 🏪 VENDOR NPC: 253387 (Selfira Ambergrove) 106901 (Sylvia Hartshorn)
DVD.ActiveItems[245700] = { decorID = 1884, model3D = 7508794, soldBy = {253387}, source = "quest", noxp = true } -- Kaldorei Cushioned Seat
DVD.ActiveItems[245702] = { decorID = 1886, model3D = 1128060, soldBy = {253387}, source = "quest", noxp = true } -- Kaldorei Wall Shelf
DVD.ActiveItems[245739] = { decorID = 1889, model3D = 1096777, soldBy = {253387}, source = "quest", noxp = true } -- Crescent Moon Lamppost
end

do -- 🏪 VENDOR NPC: 252313 (Caspian)
DVD.ActiveItems[245984] = { decorID = 1900, model3D = 6988296, soldBy = {252313}, source = "quest", noxp = true } -- Sagehold Window
DVD.ActiveItems[252395] = { decorID = 9044, model3D = 1709395, soldBy = {252313}, source = "quest", noxp = true } -- Brennadam Coop
DVD.ActiveItems[252655] = { decorID = 9142, model3D = 7301013, soldBy = {252313}, source = "quest", noxp = true } -- Copper Tidesage's Sconce
end

do -- 🏪 VENDOR NPC: 251921 (Arcanist Peroleth)
DVD.ActiveItems[239606] = { decorID = 865, model3D = 2620663, soldBy = {251921}, source = "quest", noxp = true } -- Forsaken Round Rug
DVD.ActiveItems[245465] = { decorID = 863, model3D = 2341259, soldBy = {251921}, source = "quest", noxp = true } -- Tirisfal Wooden Chair
DVD.ActiveItems[245466] = { decorID = 864, model3D = 2341260, soldBy = {251921}, source = "quest", noxp = true } -- Forsaken Spiked Chair
DVD.ActiveItems[245469] = { decorID = 934, model3D = 2353882, soldBy = {251921}, source = "quest", noxp = true } -- Lordaeron Lantern
DVD.ActiveItems[245470] = { decorID = 936, model3D = 2470997, soldBy = {251921}, source = "quest", noxp = true } -- Lordaeron Hanging Lantern
DVD.ActiveItems[245473] = { decorID = 862, model3D = 2341256, soldBy = {251921}, source = "quest", noxp = true } -- Forsaken Studded Table
DVD.ActiveItems[245475] = { decorID = 935, model3D = 2445708, soldBy = {251921}, source = "quest", noxp = true } -- Forsaken Long Table
end

do -- 🏪 VENDOR NPC: 252326 (T'lama)
DVD.ActiveItems[245263] = { decorID = 1697, model3D = 1707340, soldBy = {252326}, source = "quest", noxp = true } -- Zocalo Drinks
DVD.ActiveItems[245417] = { decorID = 1310, model3D = 6877803, soldBy = {252326}, source = "quest", noxp = true } -- Akunda the Tapestry
DVD.ActiveItems[245485] = { decorID = 1205, model3D = 2098556, soldBy = {252326}, source = "quest", noxp = true } -- Golden Zandalari Bed
DVD.ActiveItems[245486] = { decorID = 1193, model3D = 1597478, soldBy = {252326}, source = "quest", noxp = true } -- Tired Troll's Bench
DVD.ActiveItems[245489] = { decorID = 1192, model3D = 1597479, soldBy = {252326}, source = "quest", noxp = true } -- Zuldazar Stool
DVD.ActiveItems[245491] = { decorID = 1179, model3D = 1661034, soldBy = {252326}, source = "quest", noxp = true } -- Bwonsamdi's Golden Gong
DVD.ActiveItems[245493] = { decorID = 1196, model3D = 1888157, soldBy = {252326}, source = "quest", noxp = true } -- Idol of Rezan, Loa of Kings
end

do -- 🏪 VENDOR NPC: 64605 (Tan Shin Tiao)
DVD.ActiveItems[247858] = { decorID = 3995, model3D = 531955, soldBy = {64605}, source = "quest", noxp = true } -- Shaohao Ceremonial Bell
end

do -- 🏪 VENDOR NPC: 253227 (Breana Bitterbrand) 49386 (Craw MacGraw)
DVD.ActiveItems[246427] = { decorID = 2244, model3D = 391448, soldBy = {253227}, source = "quest", noxp = true } -- Dilapidated Wildhammer Well
DVD.ActiveItems[246428] = { decorID = 2245, model3D = 392127, soldBy = {253227}, source = "quest", noxp = true } -- Overgrown Wildhammer Fountain
end

do -- 🏪 VENDOR NPC: 50307 (Lord Candren) 252520 (Ripley Kiefer)
DVD.ActiveItems[245518] = { decorID = 858, model3D = 305584, soldBy = {50307, 252520}, source = "quest", noxp = true } -- Worgen's Chicken Coop
DVD.ActiveItems[245620] = { decorID = 1829, model3D = 321660, soldBy = {50307, 252520}, source = "quest", noxp = true } -- Little Wolf's Loo
end

do -- 🏪 VENDOR NPC: 253067 (Silvrath) 193015 (Unatos)
DVD.ActiveItems[246706] = { decorID = 2469, model3D = 4201172, soldBy = {253067}, source = "quest", noxp = true } -- Elegant Dracthyr's Tea Cup
DVD.ActiveItems[247223] = { decorID = 2594, model3D = 7109344, soldBy = {253067}, source = "quest", noxp = true } -- Roast Riverbeast Platter
DVD.ActiveItems[248651] = { decorID = 4477, model3D = 7141928, soldBy = {253067}, source = "quest", noxp = true } -- Draconic Memorial Stone
DVD.ActiveItems[248653] = { decorID = 4479, model3D = 7141933, soldBy = {253067}, source = "quest", noxp = true } -- Valdrakken Stone Stool
DVD.ActiveItems[248655] = { decorID = 4481, model3D = 7141935, soldBy = {253067}, source = "quest", noxp = true } -- Elegant Dracthyr's Tea Set
DVD.ActiveItems[256429] = { decorID = 11164, model3D = 3952854, soldBy = {253067}, source = "quest", noxp = true } -- Valdrakken Lamppost
end

do -- 🏪 VENDOR NPC: 253235 (Dedric Sleetshaper) 50309 (Captain Stonehelm)
DVD.ActiveItems[245427] = { decorID = 1118, model3D = 1019061, soldBy = {253235}, source = "quest", noxp = true } -- Dark Iron Expedition Tent
end

do -- 🏪 VENDOR NPC: 135459 (Provisioner Lija)
DVD.ActiveItems[245488] = { decorID = 1170, model3D = 1590851, soldBy = {135459}, source = "quest", noxp = true } -- Zandalari Rickshaw
end

do -- 🏪 VENDOR NPC: 150716 (Stolen Royal Vendorbot)
DVD.ActiveItems[246701] = { decorID = 2466, model3D = 1842929, soldBy = {150716}, source = "quest", noxp = true } -- Gnomish Sprocket Table
DVD.ActiveItems[246703] = { decorID = 2467, model3D = 1842930, soldBy = {150716}, source = "quest", noxp = true } -- Double-Sprocket Table
end

do -- 🏪 VENDOR NPC: 58706 (Gina Mudclaw)
DVD.ActiveItems[248663] = { decorID = 4488, model3D = 955690, soldBy = {58706}, source = "quest", noxp = true } -- Wooden Doghouse
end

do -- 🏪 VENDOR NPC: 254944 (Tajaka Sawtusk)
DVD.ActiveItems[253469] = { decorID = 1148, model3D = 6195750, soldBy = {254944}, source = "quest"} -- Ritual-Cursed Sarcophagus
DVD.ActiveItems[255648] = { decorID = 10858, model3D = 6195754, soldBy = {254944}, source = "quest"} -- Zul'Aman Ancestral Fountain
DVD.ActiveItems[256928] = { decorID = 11328, model3D = 6212436, soldBy = {254944}, source = "quest"} -- Banner of the Amani Tribe
DVD.ActiveItems[264255] = { decorID = 15490, model3D = 6212416, soldBy = {254944}, source = "quest"} -- Amani Trophy Frame
DVD.ActiveItems[264257] = { decorID = 15492, model3D = 6212430, soldBy = {254944}, source = "quest"} -- Zul'Aman Armament Rest
DVD.ActiveItems[264334] = { decorID = 15572, model3D = 6153822, soldBy = {254944}, source = "quest"} -- Amani War Drum
DVD.ActiveItems[264479] = { decorID = 15743, model3D = 6212406, soldBy = {254944}, source = "quest"} -- Skyweave Amani Tapestry
DVD.ActiveItems[264715] = { decorID = 16092, model3D = 6075575, soldBy = {254944}, source = "quest"} -- Zul'Aman Flame Cradle
DVD.ActiveItems[278691] = { decorID = 26203, model3D = 5975164, soldBy = {254944}, source = "quest"} -- Twilight Brazier
end

do -- 🏪 VENDOR NPC: 270399 (Firetender Zab'ni)
DVD.ActiveItems[271609] = { decorID = 21725, model3D = 7277186, soldBy = {270399}, source =  "quest"} -- Destroyed Clutch of Ula'tek
end

do -- 📦 Cursed Keepsake Quests
DVD.ActiveItems[244347] = { decorID = 1430, model3D = 6904849, source = "quest" } -- Purified Troll Urn
DVD.ActiveItems[245991] = { decorID = 1907, model3D = 6985812, source = "quest" } -- Purified Sin'dorei Candle
DVD.ActiveItems[245993] = { decorID = 1909, model3D = 6985814, source = "quest" } -- Purified Floating Lantern
DVD.ActiveItems[252042] = { decorID = 8990, model3D = 6212457, source = "quest" } -- Purified Troll Pitcher
DVD.ActiveItems[253396] = { decorID = 9289, model3D = 6654738, source = "quest" } -- Purified Crude Axe
DVD.ActiveItems[253703] = { decorID = 9627, model3D = 6654736, source = "quest" } -- Purified Crude Hammer
DVD.ActiveItems[255652] = { decorID = 10862, model3D = 6654716, source = "quest" } -- Purified Troll Loop
DVD.ActiveItems[255712] = { decorID = 10896, model3D = 6654760, source = "quest" } -- Purified Ancient Urn
DVD.ActiveItems[256361] = { decorID = 11140, model3D = 6654720, source = "quest" } -- Purified Troll Pendant
DVD.ActiveItems[263876] = { decorID = 15286, model3D = 7338169, source = "quest" } -- Purified Folk Mirror
DVD.ActiveItems[256684] = { decorID = 11285, model3D = 6654719, source = "quest" } -- Purified Troll Amulet
DVD.ActiveItems[267205] = { decorID = 18796, model3D = 7345175, source = "quest" } -- Purified Folk Candle
DVD.ActiveItems[267355] = { decorID = 18880, model3D = 7554177, source = "quest" } -- Purified Elven Mirror
DVD.ActiveItems[267435] = { decorID = 18960, model3D = 7554186, source = "quest" } -- Purified Kaldorei Candle
DVD.ActiveItems[268943] = { decorID = 20332, model3D = 7554195, source = "quest" } -- Purified Elven Glowlamp
DVD.ActiveItems[272129] = { decorID = 21873, model3D = 1324327, source = "quest" } -- Purified Tauren Pot
DVD.ActiveItems[272142] = { decorID = 21886, model3D = 5203782, source = "quest" } -- Purified Earthen Pot
DVD.ActiveItems[278696] = { decorID = 26492, model3D = 4495230, source = "quest" } -- Purified Dracthyr Stein
DVD.ActiveItems[278701] = { decorID = 26494, model3D = 5793093, source = "quest" } -- Purified Goblin Cup
DVD.ActiveItems[258540] = { decorID = 12145, model3D = 6654715, source = "quest" } -- Purified Troll Ring
end

DVD.ActiveItems[258145] = { decorID = 11872, model3D = 6051297, expansion = "Wrath of the Lich King", zone = "Northrend", source = "quest"}-- Eversong Party Platter
DVD.ActiveItems[241043] = { decorID = 925, model3D = 875378, expansion = "Warlords of Draenor", zone = "Draenor", source = "quest"}-- Elodor Barrel
DVD.ActiveItems[251547] = { decorID = 8238, model3D = 915354, expansion = "Warlords of Draenor", zone = "Draenor", source = "quest"}-- Draenei Farmer's Trellis
DVD.ActiveItems[251329] = { decorID = 8176, model3D = 878999, expansion = "Warlords of Draenor", zone = "Draenor", source = "quest"} -- Shadowmoon Open-Air Shed
DVD.ActiveItems[262472] = { decorID = 14602, model3D = 7412672, soldBy = {259922}, source = "quest", noxp = true } -- Cosmic Kettle
DVD.ActiveItems[264657] = { decorID = 15891, model3D = 6701010, soldBy = {259922}, source = "quest", noxp = true } -- Open Sturdy Void Elf Trunk
DVD.ActiveItems[264659] = { decorID = 15894, model3D = 6701014, soldBy = {259922}, source = "quest", noxp = true } -- Cosmic Traveler's Satchel
DVD.ActiveItems[264340] = { decorID = 15579, model3D = 6391988, soldBy = {259922}, source = "quest", noxp = true } -- Cosmic Barrel
DVD.ActiveItems[263240] = { decorID = 15071, model3D = 6701011, soldBy = {259922}, source = "quest", noxp = true } -- Sturdy Void Elf Crate
DVD.ActiveItems[267082] = { decorID = 18617, model3D = 6885569, soldBy = {259922}, source = "quest", noxp = true } -- Ornate Cosmic Table

do -- 🏪 VENDOR NPC: 235314 (Ta'sam)
DVD.ActiveItems[260582] = { decorID = 14359, model3D = 3565798, soldBy = {235314}, source = "quest", noxp = true } -- Cartel Collector's Cage
end

do -- 🏪 VENDOR NPC: 277593 Burlee Jinglepocket (alliance) and 277592 Roz Copperpinch (horde)

end
-- =========================================================================
-- 12.1.7 catalog entries with minBuild = 120107 (DVD_HER_MINBUILD_FIXED_V1)
-- Moved here from Data/ActiveItems_127.lua so they exist on LIVE too.
-- Data/ActiveItems_127.lua returns early below build 120107, so flags kept
-- only there never loaded on live and the "?" cards still showed.
-- On live these entries exist but IsDataAvailableForClient() hides them;
-- on 12.1.7 the ActiveItems_127.lua copies load after this file and the
-- items show normally. Shop entries (rexxar / expiredcollab) untouched.
-- =========================================================================
-------------------------------------------------
-- Housing VENDORS
-------------------------------------------------

do -- 🏪 VENDOR NPC: 255216 (Balen Starfinder) 255298 (Jehzar Starfall 51)
DVD.ActiveItems[287524] = { decorID = 31514, model3D = 8477262, soldBy = {255216, 255298}, source = "vendor", noxp = true} -- Elegant Tied-Left Curtain
end

do -- 🏪 VENDOR NPC: 257332 (Devin Slatesmith) 257257 (Merki)
DVD.ActiveItems[287521] = { decorID = 29278, model3D = 8211524, soldBy = {257332, 257257}, source = "vendor", noxp = true} -- Counterspiral Wooden Stairs
end

do -- 🏪 Vendor Torm Swindel 255943 and Zin'Jin 255949
DVD.ActiveItems[288021] = { decorID = 30932, model3D = 8270249, soldBy = {255943, 255949}, source = "vendor"} -- Admiralty Theater Curtains
DVD.ActiveItems[288023] = { decorID = 31439, model3D = 8270248, soldBy = {255943, 255949}, source = "vendor"} -- Glorious Theater Curtains
DVD.ActiveItems[288025] = { decorID = 31435, model3D = 8270241, soldBy = {255943, 255949}, source = "vendor"} -- Regal Theater Curtains
DVD.ActiveItems[288027] = { decorID = 30929, model3D = 8270240, soldBy = {255943, 255949}, source = "vendor"} -- Improvised Theater Curtains
DVD.ActiveItems[288029] = { decorID = 30930, model3D = 8270243, soldBy = {255943, 255949}, source = "vendor"} -- Light Theater Curtains
DVD.ActiveItems[288031] = { decorID = 31436, model3D = 8270242, soldBy = {255943, 255949}, source = "vendor"} -- Student's Theater Curtains
DVD.ActiveItems[288033] = { decorID = 31511, model3D = 8270245, soldBy = {255943, 255949}, source = "vendor"} -- Traditional Theater Curtains
DVD.ActiveItems[288035] = { decorID = 30931, model3D = 8270244, soldBy = {255943, 255949}, source = "vendor"} -- Striped Theater Curtains
DVD.ActiveItems[288037] = { decorID = 31438, model3D = 8270247, soldBy = {255943, 255949}, source = "vendor"} -- Ruined Theater Curtains
DVD.ActiveItems[288039] = { decorID = 31437, model3D = 8270246, soldBy = {255943, 255949}, source = "vendor"} -- Tattered Theater Curtains
end

-------------------------------------------------
-- Timewalking VENDORS
-------------------------------------------------
do -- 🏪 Vendor Auzin 98690
DVD.ActiveItems[287669] = { decorID = 31689, model3D = 251635, soldBy = {98690}, source = "wrath"} -- Argent Crusade Field Tent
DVD.ActiveItems[287656] = { decorID = 31692, model3D = 340025, soldBy = {98690}, source = "wrath"} -- Argent Crusade Command Tent
DVD.ActiveItems[287681] = { decorID = 31718, model3D = 8507488, soldBy = {98690}, source = "wrath"} -- Replica Stone Elder
DVD.ActiveItems[287667] = { decorID = 31686, model3D = 195314, soldBy = {98690}, source = "wrath"} -- Tuskarr Carved Anvil
end

do -- 🏪 VENDOR NPC:223884 Bobadormu
DVD.ActiveItems[287665] = { decorID = 31687, model3D = 197831, soldBy = {223884}, source = "classic"} -- Scarlet Cathedral Altar
DVD.ActiveItems[287662] = { decorID = 31688, model3D = 197962, soldBy = {223884}, source = "classic"} -- Scarlet Crusade Banner
DVD.ActiveItems[287649] = { decorID = 31690, model3D = 200947, soldBy = {223884}, source = "classic"} -- Scarlet Crusade Cannon
DVD.ActiveItems[287652] = { decorID = 31691, model3D = 198639, soldBy = {223884}, source = "classic"} -- Scarlet Crusader's Shield
end

do -- 🏪 VENDOR NPC:239840 Churbro
DVD.ActiveItems[287720] = { decorID = 31708, model3D = 8507456, soldBy = {239840}, source = "battleforazeroth"} -- Azsh'ari Treasure Chest
DVD.ActiveItems[287739] = { decorID = 31709, model3D = 8507457, soldBy = {239840}, source = "battleforazeroth"} -- Coralvine Nazjatari Lamppost
DVD.ActiveItems[287736] = { decorID = 31720, model3D = 8510527, soldBy = {239840}, source = "battleforazeroth"} -- Eternal Palace Library Pillar
DVD.ActiveItems[287734] = { decorID = 31700, model3D = 2531319, soldBy = {239840}, source = "battleforazeroth"} -- Eternal Palace Serving Platter
end

do-- 🏪 VENDOR NPC 98685 Cupri
DVD.ActiveItems[287674] = { decorID = 31715, model3D = 8507463, soldBy = {98685}, source = "burningcrusade"} -- Romulo and Julianne Backdrop
DVD.ActiveItems[287676] = { decorID = 31716, model3D = 8507464, soldBy = {98685}, source = "burningcrusade"} -- Red Riding Hood Backdrop
DVD.ActiveItems[287679] = { decorID = 31717, model3D = 8507486, soldBy = {98685}, source = "burningcrusade"} -- Dorothee's Journey Backdrop
DVD.ActiveItems[287672] = { decorID = 31685, model3D = 189994, soldBy = {98685}, source = "burningcrusade"} -- Karazhan Library Stacks
end

do-- 🏪 VENDOR NPC 101759 Kiatke
DVD.ActiveItems[287688] = { decorID = 31696, model3D = 418703, soldBy = {101759}, source = "cataclysm"} -- Ammun'ari Ram Statue
DVD.ActiveItems[287690] = { decorID = 31695, model3D = 410783, soldBy = {101759}, source = "cataclysm"} -- Rajh'ari Falcon Statue
DVD.ActiveItems[287699] = { decorID = 31694, model3D = 406649, soldBy = {101759}, source = "cataclysm"} -- Anub'ari Jackal Statue
DVD.ActiveItems[287701] = { decorID = 31693, model3D = 394596, soldBy = {101759}, source = "cataclysm"} -- Ramkahen Pyramid Fountain
end

do-- 🏪 VENDOR NPC 118828 Mistweaver Xia
DVD.ActiveItems[287705] = { decorID = 31697, model3D = 590820, soldBy = {118828}, source = "mists"} -- Pearlfin Fisher's Font
DVD.ActiveItems[287711] = { decorID = 31719, model3D = 8507490, soldBy = {118828}, source = "mists"} -- Pearlfin Bubble Lampvine
DVD.ActiveItems[287709] = { decorID = 31699, model3D = 631020, soldBy = {118828}, source = "mists"} -- Jinyu Mail Post
DVD.ActiveItems[287707] = { decorID = 31698, model3D = 593929, soldBy = {118828}, source = "mists"} -- Jinyu Lotus Fountain
end

do-- 🏪 VENDOR NPC: 252687 Collector Ta'steld
DVD.ActiveItems[287747] = { decorID = 31712, model3D = 8507460, soldBy = {252687}, source = "shadowlands"} -- Anima-Infused Venthyr Lampost
DVD.ActiveItems[287745] = { decorID = 31711, model3D = 8507459, soldBy = {252687}, source = "shadowlands"} -- Runed Night Fae Font
DVD.ActiveItems[287743] = { decorID = 31710, model3D = 8507458, soldBy = {252687}, source = "shadowlands"} -- Maldraxxian Necrolord Arch
DVD.ActiveItems[287741] = { decorID = 31701, model3D = 3022967, soldBy = {252687}, source = "shadowlands"} -- Kyrian Aspirant's Training Dummy
end

do-- 🏪 VENDOR NPC 255019 Xydan
DVD.ActiveItems[287724] = { decorID = 31706, model3D = 4094540, soldBy = {255019}, source = "dragonflight"} -- Decorative Bronze Dragon Egg
DVD.ActiveItems[287726] = { decorID = 31705, model3D = 4094539, soldBy = {255019}, source = "dragonflight"} -- Decorative Black Dragon Egg
DVD.ActiveItems[287728] = { decorID = 31704, model3D = 4094538, soldBy = {255019}, source = "dragonflight"} -- Decorative Green Dragon Egg
DVD.ActiveItems[287730] = { decorID = 31703, model3D = 4094537, soldBy = {255019}, source = "dragonflight"} -- Decorative Red Dragon Egg
DVD.ActiveItems[287732] = { decorID = 31702, model3D = 4094536, soldBy = {255019}, source = "dragonflight"} -- Decorative Blue Dragon Egg
DVD.ActiveItems[287722] = { decorID = 31707, model3D = 4094541, soldBy = {255019}, source = "dragonflight"} -- Valdrakken Dragon Egg Cradle
DVD.ActiveItems[287751] = { decorID = 31714, model3D = 8507462, soldBy = {255019}, source = "dragonflight"} -- Gardens of Unity Glass Arch
DVD.ActiveItems[287749] = { decorID = 31713, model3D = 8507461, soldBy = {255019}, source = "dragonflight"} -- Valdrakken Walkway Arch
end

-------------------------------------------------
-- Regular Vendors 
-------------------------------------------------

do -- 🏪 VENDOR NPC: 188623 Samia Inkling and 188625 Lorena Belle
DVD.ActiveItems[284614] = { decorID = 28585, model3D = 4620932, soldBy = {188623, 188625}, source = "vendor"} -- Onyx Experimenter's Mortar and Pestle
end

do -- 🏪 Vendor Ayada the White 77354
DVD.ActiveItems[284602] = { decorID = 28449, model3D = 943020, soldBy = {77354}, source = "vendor"} -- Ayada's Candillusions
DVD.ActiveItems[285174] = { decorID = 28630, model3D = 942921, soldBy = {77354}, source = "vendor"} -- Ayada's Enchanted Worktable
end

do -- 🏪 VENDOR NPC 276134 Ayan'wu
DVD.ActiveItems[286381] = { decorID = 28505, model3D = 1958554, soldBy = {276134}, source = "vendor"} -- Grasping Zuldazar Rootvine
DVD.ActiveItems[286375] = { decorID = 28504, model3D = 1958440, soldBy = {276134}, source = "vendor"} -- Zuldazar Ambush Vine
DVD.ActiveItems[286369] = { decorID = 28503, model3D = 1953318, soldBy = {276134}, source = "vendor"} -- Zuldazar Trapper Plant
DVD.ActiveItems[286379] = { decorID = 28502, model3D = 1940536, soldBy = {276134}, source = "vendor"} -- Spiraling Zuldazar Rootvine
DVD.ActiveItems[286367] = { decorID = 28501, model3D = 1936556, soldBy = {276134}, source = "vendor"} -- Zuldazar Pitcher Plant
DVD.ActiveItems[286394] = { decorID = 28500, model3D = 1882336, soldBy = {276134}, source = "vendor"} -- Zuldazar Thorncrown Tree
DVD.ActiveItems[286373] = { decorID = 28462, model3D = 1664093, soldBy = {276134}, source = "vendor"} -- Zuldazar Bursting Blossom
DVD.ActiveItems[286377] = { decorID = 28461, model3D = 1658262, soldBy = {276134}, source = "vendor"} -- Zuldazar Banner Ivy
DVD.ActiveItems[286388] = { decorID = 28460, model3D = 1634846, soldBy = {276134}, source = "vendor"} -- Flowering Zuldazar Palm
DVD.ActiveItems[286396] = { decorID = 28455, model3D = 1538750, soldBy = {276134}, source = "vendor"} -- Zuldazar Groundbloom Assortment
DVD.ActiveItems[286392] = { decorID = 27611, model3D = 1675101, soldBy = {276134}, source = "vendor"} -- Zuldazar Crestbloom
DVD.ActiveItems[269528] = { decorID = 20880, model3D = 1659531, soldBy = {276134}, source = "vendor"} -- Growing Zuldazar Palm
DVD.ActiveItems[269527] = { decorID = 20879, model3D = 1625446, soldBy = {276134}, source = "vendor"} -- Mature Zuldazar Palm
DVD.ActiveItems[269526] = { decorID = 20878, model3D = 1625347, soldBy = {276134}, source = "vendor"} -- Zuldazar Palm Sprout
DVD.ActiveItems[286390] = { decorID = 28459, model3D = 1632975, soldBy = {276134}, source = "vendor"} -- Palm of Pa'ku
DVD.ActiveItems[286383] = { decorID = 28507, model3D = 1984416, soldBy = {276134}, source = "vendor"} -- Zanchuli Wall Moss
DVD.ActiveItems[286371] = { decorID = 28506, model3D = 1979964, soldBy = {276134}, source = "vendor"} -- Loa-Blessed Fan Palm
end

do -- 🏪 VENDOR NPC: 231405 Boatswain Hardee
DVD.ActiveItems[284630] = { decorID = 28115, model3D = 5933745, soldBy = {231405}, source = "vendor"} -- Goblins & Grummles Dice Set
DVD.ActiveItems[284632] = { decorID = 28114, model3D = 5933744, soldBy = {231405}, source = "vendor"} -- Goblins & Grummles Four-Sided Die
end

do -- 🏪 VENDOR NPC: 252969 (Jocenna)
DVD.ActiveItems[284638] = { decorID = 28631, model3D = 1309257, soldBy = {252969}, source = "vendor"} -- Levitating Suramar Candlelight Lantern
DVD.ActiveItems[284642] = { decorID = 28453, model3D = 1360712, soldBy = {252969}, source = "vendor"} -- Suramar Banquet Platter
DVD.ActiveItems[284640] = { decorID = 27607, model3D = 1321539, soldBy = {252969}, source = "vendor"} -- Suramar Arclight Planter
end

do -- 🏪 VENDOR NPC: 59908  Jaluu the Generous 
DVD.ActiveItems[285166] = { decorID = 27682, model3D = 534555, requirement = { type = "reputation", faction = "The Golden Lotus", rank = 4 }, soldBy = {59908}, source = "vendor"} -- Zen Fountain of Pandaria
end

do -- 🏪 VENDOR NPC: 96483 Jepetto Joybuzz
DVD.ActiveItems[284860] = { decorID = 27823, model3D = 1360973, soldBy = {96483}, source = "vendor", noxp = true} -- Dalaran Grand Chandelier
end

do -- 🏪 VENDOR NPC 231408 Lab Assistant Laszly
--DVD.ActiveItems[284626] = { decorID = 28112, model3D = 5933740, soldBy = {231408}, source = "vendor"} -- Gathering Goblins Game Spread possibly removed
DVD.ActiveItems[284628] = { decorID = 28113, model3D = 5933741, soldBy = {231408}, source = "vendor"} -- Gathering Goblins Game Deck
end

do -- 🏪 VENDOR NPC: 76198 Mokarg
DVD.ActiveItems[285067] = { decorID = 28342, model3D = 8353283, soldBy = {76198}, source = "vendor"} -- Shadowmoon Clan Felfire Rune
DVD.ActiveItems[285069] = { decorID = 27218, model3D = 8353282, soldBy = {76198}, source = "vendor"} -- Shadowmoon Clan Dark Star Rune
end

do -- 🏪 VENDOR NPC 188265 Rae'ana
DVD.ActiveItems[284620] = { decorID = 28583, model3D = 4391087, soldBy = {188265}, source = "vendor"} -- Explorer's League Inspection Lens
DVD.ActiveItems[284624] = { decorID = 28581, model3D = 4198215, soldBy = {188265}, source = "vendor"} -- Explorer's League Canteen
DVD.ActiveItems[284618] = { decorID = 28580, model3D = 4198206, soldBy = {188265}, source = "vendor"} -- Explorer's League Globe
DVD.ActiveItems[284616] = { decorID = 27685, model3D = 4252800, soldBy = {188265}, source = "vendor"} -- Explorer's League Supply Crates
DVD.ActiveItems[284622] = { decorID = 28584, model3D = 4392564, soldBy = {188265}, source = "vendor"} -- Explorer's League Coiled Rope
end

do -- 🏪 VENDOR NPC: 231406 (Rocco Razzboom)
DVD.ActiveItems[284636] = { decorID = 27616, model3D = 5689859, soldBy = {231406}, source = "vendor"} -- Illuminated Undermine Shield Sign
end

do -- 🏪 VENDOR NPC: Selemental
DVD.ActiveItems[284863] = { decorID = 28452, model3D = 1331241, soldBy = {275126}, source = "vendor"} -- Premium Parcel, Postage Paid
end

do -- 🏪 VENDOR NPC: 231407 (Shredz the Scrapper)
DVD.ActiveItems[284634] = { decorID = 28586, model3D = 6047547, soldBy = {231407}, source = "vendor"} -- Empty Cartel Supply Bin
end

do -- 🏪 VENDOR NPC: 252313  Caspian
DVD.ActiveItems[284654] = { decorID = 27825, model3D = 1953311, soldBy = {252313}, source = "vendor"} -- Stormsong Kraken Sconce
end

do -- 🏪 VENDOR NPC: 252910 (Garnett)
DVD.ActiveItems[268727] = { decorID = 20171, model3D = 7660918, soldBy = {252910}, source = "achievement"} -- Boulder Springs Chaise
end

do -- 🏪 VENDOR NPC:  277026 T.J. Jinglepocket and 277030 Max Copperpinch
-- , 277026, 277030
end 

-------------------------------------------------
-- Winterveil Holiday
-------------------------------------------------
DVD.ActiveItems[288769] = { decorID = 31617, model3D = 3209343, sourceAction = "Greatfeather Pepe", source = "winterveil", unreleased = true} -- Greatfeather Pepe

do -- 🏪 VENDOR NPC: 277593 Burlee Jinglepocket (alliance) and 277592 Roz Copperpinch (horde)
DVD.ActiveItems[288042] = { decorID = 31623, model3D = 4913603, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Cany Cane Rope Pole
DVD.ActiveItems[288044] = { decorID = 31627, model3D = 5012240, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Cany Cane Rope Line
DVD.ActiveItems[288059] = { decorID = 31826, model3D = 8519364, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Purple and Gold Bow
DVD.ActiveItems[288057] = { decorID = 31825, model3D = 8519363, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Black and Gold Present
DVD.ActiveItems[288055] = { decorID = 31824, model3D = 8519362, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Black and Gold Present with Purple Bow
DVD.ActiveItems[288050] = { decorID = 31626, model3D = 5012063, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Winter Veil Wreath
DVD.ActiveItems[288048] = { decorID = 31625, model3D = 4919060, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Ornate Winter Sled
DVD.ActiveItems[288046] = { decorID = 31624, model3D = 4913605, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Green and White Striped Stocking
DVD.ActiveItems[288017] = { decorID = 31621, model3D = 4913592, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Red Winter Veil Present with White Bow
DVD.ActiveItems[288010] = { decorID = 31618, model3D = 4913589, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Green Winter Veil Present with Red Bow
DVD.ActiveItems[288012] = { decorID = 31619, model3D = 4913590, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Red Winter Veil Present with Green Bow
DVD.ActiveItems[288007] = { decorID = 31583, model3D = 5012235, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Small Candy Cane
DVD.ActiveItems[288063] = { decorID = 31580, model3D = 4904629, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Winter Veil Mistletoe
DVD.ActiveItems[288000] = { decorID = 31570, model3D = 4913599, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Long Strand of Winter Veil Lights
DVD.ActiveItems[265637] = { decorID = 17299, model3D = 7538522, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Star-Touched Winter Veil Pine Tree
DVD.ActiveItems[265635] = { decorID = 17297, model3D = 7538520, soldBy = {277593, 277592, 277026, 277030}, source = "winterveil", unreleased = true} -- Pristine Winter Veil Pine Tree

end

do -- 🏪 VENDOR NPC: 271604 Holly Twinklebright alliance and 271366 Jolli Maxiboom horde
DVD.ActiveItems[288014] = { decorID = 31620, model3D = 4913591, soldBy = {271604, 271366, 277026, 277030}, source = "winterveil"} -- Gilded Red Wrapped Gift
DVD.ActiveItems[288003] = { decorID = 31581, model3D = 4913593, soldBy = {271604, 271366, 277026, 277030}, source = "winterveil"} -- Large White Winter Veil Gift
DVD.ActiveItems[287995] = { decorID = 31353, model3D = 8473066, soldBy = {271604, 271366, 277026, 277030}, source = "winterveil"} -- Red Gift Bow
DVD.ActiveItems[288019] = { decorID = 31622, model3D = 4913594, soldBy = {271604, 271366, 277026, 277030}, source = "winterveil"} -- Small Green Wrapped Gift
DVD.ActiveItems[265636] = { decorID = 17298, model3D = 7538521, soldBy = {271604, 271366, 277026, 277030}, source = "winterveil"} -- Sparsely Decorated Winter Veil Pine Tree
DVD.ActiveItems[288005] = { decorID = 31582, model3D = 4913604, soldBy = {271604, 271366, 277026, 277030}, source = "winterveil"} -- Stitched Winter Veil Stocking
DVD.ActiveItems[287997] = { decorID = 31434, model3D = 4913598, soldBy = {271604, 271366, 277026, 277030}, source = "winterveil"} -- Strand of Winter Veil Lights
DVD.ActiveItems[288499] = { decorID = 31584, model3D = 5282325, soldBy = {271604, 271366, 277026, 277030}, source = "winterveil" } -- Festive Red Candle

DVD.ActiveItems[287093] = { decorID = 31574, model3D = 8490227, soldBy = {271604, 271366, 277026, 277030}, source = "winterveil", unreleased = true } -- The Ornament of Midnight
end

-------------------------------------------------
-- Achievements 
-------------------------------------------------
do -- 🏪 VENDOR NPC: 62088 (Lali the Assistant)
DVD.ActiveItems[283475] = { decorID = 28582, model3D = 4288162, soldBy = {62088}, source = "achievement"} -- A Brief History of the Titans
DVD.ActiveItems[283453] = { decorID = 28496, model3D = 1852972, soldBy = {62088}, source = "achievement"} -- Tome of the Sea
DVD.ActiveItems[281626] = { decorID = 28340, model3D = 985168, soldBy = {62088}, source = "achievement"} -- Tale of the First Warchief
DVD.ActiveItems[283463] = { decorID = 28339, model3D = 983860, soldBy = {62088}, source = "achievement"} -- Origin of the Silver Hand
end

-------------------------------------------------
-- Quests
-------------------------------------------------
do -- 🏪 VENDOR NPC: 219318 (Jorid)
DVD.ActiveItems[281399] = { decorID = 25272, model3D = 4323823, soldBy = {219318}, source = "quest"} -- Ancient Uldaman Tome
DVD.ActiveItems[281401] = { decorID = 26200, model3D = 4609992, soldBy = {219318}, source = "quest"} -- Broken Uldaman Statue
end

do -- 🏪 VENDOR NPC: Skysea Wanderer 98059
DVD.ActiveItems[284652] = { decorID = 25361, model3D = 1352718, soldBy = {98059 }, source = "quest"} -- Dreamgrove Statue of Regrowth
DVD.ActiveItems[284650] = { decorID = 25402, model3D = 1109130, soldBy = {98059}, source = "quest"} -- Dreamgrove Statue of Balance
DVD.ActiveItems[284646] = { decorID = 28451, model3D = 1257796, soldBy = {98059 }, source = "quest"} -- Dreamgrove Statue of Tenacity
DVD.ActiveItems[284648] = { decorID = 25360, model3D = 1257783, soldBy = {98059}, source = "quest"} -- Dreamgrove Statue of Ferocity
end

do -- 🏪 VENDOR NPC: 50382 Brundall Chiselgut and 50375 Kuldar Steelstooth
DVD.ActiveItems[285091] = { decorID = 28628, model3D = 305633, soldBy = {50382, 50375 }, source = "quest"} -- Twilight Citadel Lamppost
end

do -- 🏪 Vendor Kskeiton 191954
DVD.ActiveItems[284594] = { decorID = 27615, model3D = 4335918, soldBy = {191954}, source = "quest"} -- Windyfin Screaming Totem
end

-------------------------------------------------
-- Dungeons and Raids
-------------------------------------------------
do--drops
DVD.ActiveItems[285096] = { decorID = 28316, model3D = 8353887, expansion = "Wrath of the Lich King", zone = "The Nexus", source = "boss", category = "dungeon"} -- Azure Mage Hunter's Rune Circle
DVD.ActiveItems[284605] = { decorID = 27822, model3D = 1310776, expansion = "Legion", zone = "Vault of  Wardens", source = "boss", category = "dungeon"} -- Wardens' Pool of Judgment
end

-------------------------------------------------
-- Professions
-------------------------------------------------
do--Professions
DVD.ActiveItems[284644] = { decorID = 27219, model3D = 1400993, noxp = true, profession = "Legion Inscription"} -- Arcanist's Research Board
end

-------------------------------------------------
-- Taloebound
-------------------------------------------------

do--Taloebound
DVD.ActiveItems[287902] = { decorID = 31944, model3D = 3160237, soldBy = { 248599 }, source = "talebound"} -- Drust-Carved Rune Marker
DVD.ActiveItems[287904] = { decorID = 31943, model3D = 3160234, soldBy = { 248599 }, source = "talebound"} -- Drust-Carved Rune Pillar
DVD.ActiveItems[288745] = { decorID = 32491, model3D = 7832546, soldBy = { 248599 }, source = "talebound"} -- Eldritch Looking Glass
DVD.ActiveItems[288751] = { decorID = 32494, model3D = 7832549, soldBy = { 248599 }, source = "talebound"} -- Fae Looking Glass
DVD.ActiveItems[287983] = { decorID = 31739, model3D = 1675537, soldBy = { 248599 }, source = "talebound"} -- Heartsbane Hex Catcher
DVD.ActiveItems[287915] = { decorID = 31937, model3D = 1779187, soldBy = { 248599 }, source = "talebound"} -- Heartsbane Hex Etchings
DVD.ActiveItems[287913] = { decorID = 31938, model3D = 1780694, soldBy = { 248599 }, source = "talebound"} -- Heartsbane Hex Markings
DVD.ActiveItems[287900] = { decorID = 31945, model3D = 8517621, soldBy = { 248599 }, source = "talebound"} -- Heartsbane Hex Scar
DVD.ActiveItems[287917] = { decorID = 31936, model3D = 1681402, soldBy = { 248599 }, source = "talebound"} -- Heartsbane Runestone Ring
DVD.ActiveItems[287981] = { decorID = 32033, model3D = 1892554, soldBy = { 248599 }, source = "talebound"} -- Heartsbane Waxlight
DVD.ActiveItems[287906] = { decorID = 31942, model3D = 2167540, soldBy = { 248599 }, source = "talebound"} -- Heartsbane Wicker Effigy
DVD.ActiveItems[288749] = { decorID = 32493, model3D = 7832548, soldBy = { 248599 }, source = "talebound"} -- Hexed Looking Glass
DVD.ActiveItems[281596] = { decorID = 26872, model3D = 1931970, soldBy = { 248599 }, source = "talebound"} -- Ominous Ritual Wall Scroll
DVD.ActiveItems[263884] = { decorID = 15294, model3D = 7135976, soldBy = { 248599 }, source = "talebound"} -- Quillgrave Talebound Shadowtome
DVD.ActiveItems[263885] = { decorID = 15295, model3D = 7135980, soldBy = { 248599 }, source = "talebound"} -- Quillgrave Arcanist's Alembic
DVD.ActiveItems[263886] = { decorID = 15296, model3D = 7135981, soldBy = { 248599 }, source = "talebound"} -- Quillgrave Scribe's Gemstation
DVD.ActiveItems[269638] = { decorID = 21103, model3D = 7135979, soldBy = { 248599 }, source = "talebound"} -- Quillgrave Outfitter's Loom
DVD.ActiveItems[263490] = { decorID = 15254, model3D = 7135978, soldBy = { 248599 }, source = "talebound"} -- Quillgrave Craftsman's Workmill
DVD.ActiveItems[269576] = { decorID = 20937, model3D = 7703540, soldBy = { 248599 }, source = "talebound"} -- Quillgrave Storyteller's Lectern
DVD.ActiveItems[288747] = { decorID = 32492, model3D = 7832547, soldBy = { 248599 }, source = "talebound"} -- Sanguine Looking Glass
DVD.ActiveItems[287862] = { decorID = 31939, model3D = 1931967, soldBy = { 248599 }, source = "talebound"} -- Sealight Sconce
DVD.ActiveItems[288740] = { decorID = 32490, model3D = 7832545, soldBy = { 248599 }, source = "talebound"} -- Storyteller's Looking Glass
DVD.ActiveItems[288733] = { decorID = 32489, model3D = 7832544, soldBy = { 248599 }, source = "talebound"} -- Storyteller's Cursed Looking Glass
DVD.ActiveItems[287908] = { decorID = 31941, model3D = 1950200, soldBy = { 248599 }, source = "talebound"} -- Tidesage's Left Copper Mascaron
DVD.ActiveItems[287910] = { decorID = 31940, model3D = 1950199, soldBy = { 248599 }, source = "talebound"} -- Tidesage's Right Copper Mascaron

DVD.ActiveItems[272134] = { decorID = 21878, model3D = 3855976, soldBy = { 248599 }, source = "talebound"} -- Watchman's Iron Torch

end

end)(...);


-- ------------------------------------------------------------
-- SECTION: Data/PTR.lua
-- ------------------------------------------------------------
(function(...)
-- ============================================================
-- Decor Vendor Data
-- Expansions/ActiveItems.lua
-- Combined ActiveItems database
--minInterface = 120007
-- ============================================================
-- Total Compiled Items: 2121
--232 soldby

local addonName, DVD = ...

DVD.ActiveItems = DVD.ActiveItems or {}

do -- 🏪 VENDOR NPC: 267987 Surveyor Drazein MapID 2587 The Mantle Vault 51.4 73.0
DVD.ActiveItems[292004] = { decorID = 34727, model3D = 7390226, soldBy = {267987}, source = "achievement", minBuild = 120200} -- Azerite Crystal Rubble
DVD.ActiveItems[292002] = { decorID = 34726, model3D = 7390223, soldBy = {267987}, source = "achievement", minBuild = 120200} -- Azerite Crystal Rocks
DVD.ActiveItems[291996] = { decorID = 34778, model3D = 8466647, soldBy = {267987}, source = "achievement", minBuild = 120200} -- Small Azerite Wound
DVD.ActiveItems[291998] = { decorID = 34736, model3D = 8466648, soldBy = {267987}, source = "achievement", minBuild = 120200} -- Large Azerite Wound
DVD.ActiveItems[292010] = { decorID = 34730, model3D = 7415623, soldBy = {267987}, source = "achievement", minBuild = 120200} -- Large Azerite Shards
DVD.ActiveItems[292012] = { decorID = 34722, model3D = 7345447, soldBy = {267987}, source = "achievement", minBuild = 120200} -- Azerite Crystal Cluster
end

do -- 🏪 VENDOR NPC: 279927 Barnadaz MapID 2587 The Mantle Vault 52.2 83.1
DVD.ActiveItems[291354] = { decorID = 34766, model3D = 5464694, soldBy = {279927}, source = "quest", minBuild = 120200} -- Earthen Defense Artillery Secure the area QuestUD 95725
DVD.ActiveItems[291359] = { decorID = 34764, model3D = 4288968, soldBy = {279927}, source = "quest", minBuild = 120200} -- Antique Titan Floor Lamp Tracking like  Titans QuestID 95760
DVD.ActiveItems[291350] = { decorID = 34614, model3D = 5386316, soldBy = {279927}, source = "quest", minBuild = 120200} -- Readied Earthen Weapon Rack Tether to the past QuestID 95764
DVD.ActiveItems[291070] = { decorID = 34716, model3D = 4293667, soldBy = {279927}, source = "quest", minBuild = 120200} -- Ancient Titan Bench In the wake of the void QuestID 95652
DVD.ActiveItems[291381] = { decorID = 34771, model3D = 7516757, soldBy = {279927}, source = "quest", minBuild = 120200} -- Deepskar Blueflame Brazier End of Communication QuestID 95532
DVD.ActiveItems[288189] = { decorID = 30752, model3D = 7390218, soldBy = {279927}, source = "quest", minBuild = 120200} -- Smooth Azerite Crystal sECRETS ARE IN ORDER qUESTid 95704
DVD.ActiveItems[291347] = { decorID = 34763, model3D = 4288967, soldBy = {279927}, source = "quest", minBuild = 120200} -- Antique Titan Wall Sconce As it should be QuestID 95659
DVD.ActiveItems[291769] = { decorID = 34813, model3D = 8643895, soldBy = {279927}, source = "vendor", minBuild = 120200} -- Chipped Titan Orb  46.1 39.1 treasure
DVD.ActiveItems[291067] = { decorID = 34765, model3D = 4485606, soldBy = {279927}, source = "quest", minBuild = 120200} -- Recovered Titan Orb The Mist QuestID 95733


end

do -- 🏪 VENDOR NPC: 261464 Acquisant Mordenn MapID 2587 The Mantle Vault 54.3 82.9
DVD.ActiveItems[292018] = { decorID = 34724, model3D = 7374465, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Small Azerite Gem Disc renown 3
DVD.ActiveItems[292016] = { decorID = 34720, model3D = 7342422, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Iridescent Mantle Geode renown 3
DVD.ActiveItems[292014] = { decorID = 34718, model3D = 7284138, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Cracked Fractalite Boulder renown 3
DVD.ActiveItems[292020] = { decorID = 34732, model3D = 7516744, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Deepskar Banner
DVD.ActiveItems[292022] = { decorID = 34774, model3D = 7557636, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Deepskar Blueflame Sconce
DVD.ActiveItems[292024] = { decorID = 34775, model3D = 7557642, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Deepskar Storage Wagon
DVD.ActiveItems[291994] = { decorID = 34612, model3D = 4902727, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Earthen Barricade
DVD.ActiveItems[292026] = { decorID = 34779, model3D = 8637043, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Earthen Shield
DVD.ActiveItems[291992] = { decorID = 34615, model3D = 5858411, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Machineguard Banner
DVD.ActiveItems[292000] = { decorID = 34725, model3D = 7390221, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Azerite Crystal Boulder
DVD.ActiveItems[292006] = { decorID = 34728, model3D = 7413776, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Tall Azerite Crystal
DVD.ActiveItems[292008] = { decorID = 34729, model3D = 7415622, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Small Azerite Shards
DVD.ActiveItems[292028] = { decorID = 34719, model3D = 7299712, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Titan Energy Crate
DVD.ActiveItems[292030] = { decorID = 23891, model3D = 7299721, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Powered Titan Vent
DVD.ActiveItems[292641] = { decorID = 35757, model3D = 7299713, soldBy = {261464}, source = "vendor", minBuild = 120200} -- Titan Energy Barrel
end

do--	🏪 VENDOR NPC: 242398 Naleidea Rivergleam
DVD.ActiveItems[291889] = { decorID = 34773, model3D = 7557634, soldBy = {242398}, source = "vendor", minBuild = 120200} -- Deepskar Crafting Workbench
DVD.ActiveItems[291989] = { decorID = 34731, model3D = 7427837, soldBy = {242398}, source = "vendor", minBuild = 120200} -- Adorned Deepskar Banner
DVD.ActiveItems[255653] = { decorID = 10863, model3D = 6654717, soldBy = {242398}, source = "vendor", minBuild = 120200} -- Primitive Fruit Bowl
DVD.ActiveItems[264346] = { decorID = 15586, model3D = 7495889, soldBy = {242398}, source = "vendor", minBuild = 120200} -- Primitive Horned Skull

end

do -- achievements
DVD.ActiveItems[272013] = { decorID = 21862, model3D = 7299756, source = "achievement", minBuild = 120200} -- Titan Forge One for the Mantle
end

do -- Dungeons and Raids
DVD.ActiveItems[293004] = { decorID = 34715, model3D = 3184575, source = "catalog", minBuild = 120200} -- Bloodwax Candle Cluster General Kaal Sanguin Depths
DVD.ActiveItems[293010] = { decorID = 34710, model3D = 314500, source = "drop", minBuild = 120200} -- Twilight Ritual Lamp High Priest Azil The Stonecore
DVD.ActiveItems[293007] = { decorID = 34942, model3D = 8648095, source = "drop", minBuild = 120200} -- Decaying Sporebush Unbound Abomination The Underrot
DVD.ActiveItems[293001] = { decorID = 34717, model3D = 4298409, source = "catalog", minBuild = 120200} -- Vase of the Keepers Chrono Lord Deios Uldaman Legacy of Tyr
DVD.ActiveItems[286418] = { decorID = 30753, model3D = 7390222, source = "drop", minBuild = 120200} -- Massive Azerite Shard Stenvarg Thraegars Stand

end

DVD.ActiveItems[264270] = { decorID = 15505, model3D = 6795071, source = "achievement", minBuild = 120200} -- Fifty Shades of Prey
DVD.ActiveItems[289556] = { decorID = 32712, model3D = 8281592, source = "achievement", minBuild = 120200} -- Permanent Arcantina Portal




DVD.ActiveItems[289742] = { decorID = 32760, model3D = 197982, source = "quest", minBuild = 120200} -- Tattered Scarlet Crusade Banner
DVD.ActiveItems[289744] = { decorID = 32761, model3D = 534850, source = "quest", minBuild = 120200} -- Brewing in the West
DVD.ActiveItems[250869] = { decorID = 7833, model3D = 7259017, source = "catalog", minBuild = 120200} -- Crimson Crystal Core
DVD.ActiveItems[289770] = { decorID = 32794, model3D = 1267030, source = "quest", minBuild = 120200} -- Silver Hand Standard
DVD.ActiveItems[289803] = { decorID = 32564, model3D = 2467625, source = "catalog", minBuild = 120200} -- Azsh'ari Orrery
DVD.ActiveItems[289805] = { decorID = 32563, model3D = 2432869, source = "catalog", minBuild = 120200} -- Azsh'ari Brazier
DVD.ActiveItems[289807] = { decorID = 32602, model3D = 2387352, source = "catalog", minBuild = 120200} -- Azsh'ari Table
DVD.ActiveItems[289810] = { decorID = 32603, model3D = 2387353, source = "catalog", minBuild = 120200} -- Tall Azsh'ari Chair
DVD.ActiveItems[289812] = { decorID = 32604, model3D = 2432879, source = "catalog", minBuild = 120200} -- Azsh'ari Fountain
DVD.ActiveItems[289814] = { decorID = 32605, model3D = 2737658, source = "catalog", minBuild = 120200} -- Azsh'ari Barrel
DVD.ActiveItems[290839] = { decorID = 32814, model3D = 8230086, source = "catalog", minBuild = 120200} -- Lovely Opulent Gazebo
DVD.ActiveItems[289816] = { decorID = 32606, model3D = 2747023, source = "catalog", minBuild = 120200} -- Hanging Shirakess Light
DVD.ActiveItems[289818] = { decorID = 32607, model3D = 2966167, source = "catalog", minBuild = 120200} -- Azsh'ari Scrying Bowl
DVD.ActiveItems[289822] = { decorID = 32616, model3D = 2565400, source = "catalog", minBuild = 120200} -- Azsh'ari Gazebo
DVD.ActiveItems[289824] = { decorID = 32617, model3D = 2620661, source = "catalog", minBuild = 120200} -- Statue of Queen Azshara
DVD.ActiveItems[289826] = { decorID = 32618, model3D = 2821927, source = "catalog", minBuild = 120200} -- Shirakess Power Cell
DVD.ActiveItems[289828] = { decorID = 32619, model3D = 2825549, source = "catalog", minBuild = 120200} -- Zanj'ir Barricade Post
DVD.ActiveItems[289830] = { decorID = 32620, model3D = 2825550, source = "catalog", minBuild = 120200} -- Zanj'ir Barricade Wall
DVD.ActiveItems[253465] = { decorID = 1146, model3D = 6036072, source = "quest", minBuild = 120200} -- Regal Sin'dorei Monument
DVD.ActiveItems[286765] = { decorID = 29109, model3D = 8122742, source = "quest", minBuild = 120200} -- Cherished Companion's Memorial
DVD.ActiveItems[286770] = { decorID = 26493, model3D = 5512811, source = "quest", minBuild = 120200} -- Familiar Alien Starfish
DVD.ActiveItems[253477] = { decorID = 1152, model3D = 6055099, source = "quest", minBuild = 120200} -- Sacred Ruutani Birthing Pod
DVD.ActiveItems[253483] = { decorID = 1156, model3D = 6036348, source = "quest", minBuild = 120200} -- Blood Knight Marker
DVD.ActiveItems[292956] = { decorID = 35758, model3D = 7299714, source = "drop", minBuild = 120200} -- Opulent Titan Chest
DVD.ActiveItems[289905] = { decorID = 32648, model3D = 1102345, source = "vendor", minBuild = 120200} -- Twin Leyblossom
DVD.ActiveItems[289907] = { decorID = 32647, model3D = 1100255, source = "vendor", minBuild = 120200} -- Leybriar Bush
DVD.ActiveItems[289909] = { decorID = 32653, model3D = 1519489, source = "vendor", minBuild = 120200} -- Curved Karazhan Bookshelf
DVD.ActiveItems[289911] = { decorID = 32652, model3D = 1514722, source = "vendor", minBuild = 120200} -- Straightened Karazhan Bookshelf
DVD.ActiveItems[289913] = { decorID = 32650, model3D = 1270937, source = "vendor", minBuild = 120200} -- Magemade Curved Display
DVD.ActiveItems[289916] = { decorID = 32651, model3D = 1347698, source = "vendor", minBuild = 120200} -- Magemade Display Case
DVD.ActiveItems[289918] = { decorID = 32668, model3D = 1108691, source = "vendor", minBuild = 120200} -- Imported Mana Chunk
DVD.ActiveItems[289920] = { decorID = 32667, model3D = 1108690, source = "vendor", minBuild = 120200} -- Imported Mana Shard
DVD.ActiveItems[289923] = { decorID = 32670, model3D = 1389448, source = "vendor", minBuild = 120200} -- Imported Mana Cluster
DVD.ActiveItems[289925] = { decorID = 32669, model3D = 1329847, source = "vendor", minBuild = 120200} -- Dalaran Sewer Grate
DVD.ActiveItems[289927] = { decorID = 32672, model3D = 1536508, source = "vendor", minBuild = 120200} -- Respectable Spellbook Stack
DVD.ActiveItems[289929] = { decorID = 32673, model3D = 1536515, source = "vendor", minBuild = 120200} -- Distinguished Spellbook Stack
DVD.ActiveItems[289931] = { decorID = 32671, model3D = 1522793, source = "vendor", minBuild = 120200} -- Arcane Oscillator
DVD.ActiveItems[290959] = { decorID = 32565, model3D = 8230081, source = "catalog", minBuild = 120200} -- Lovely Opulent Chandelier
DVD.ActiveItems[291984] = { decorID = 34769, model3D = 7516749, source = "drop", minBuild = 120200} -- Deepskar Ritual Shrine
DVD.ActiveItems[290961] = { decorID = 32844, model3D = 8230079, source = "catalog", minBuild = 120200} -- Lovely Plush Bed
DVD.ActiveItems[290963] = { decorID = 32846, model3D = 8613291, source = "catalog", minBuild = 120200} -- Lovely Opulent Rug
DVD.ActiveItems[291987] = { decorID = 34776, model3D = 7557643, source = "drop", minBuild = 120200} -- Deepskar Storage Cart
DVD.ActiveItems[290965] = { decorID = 32815, model3D = 8230090, source = "catalog", minBuild = 120200} -- Lovely Glass Vase of Roses
DVD.ActiveItems[290967] = { decorID = 32317, model3D = 8230087, source = "catalog", minBuild = 120200} -- Lovely Opulent Chest
DVD.ActiveItems[290969] = { decorID = 32813, model3D = 8230083, source = "catalog", minBuild = 120200} -- Lovely Plush Side Chair
DVD.ActiveItems[290971] = { decorID = 32847, model3D = 8613292, source = "catalog", minBuild = 120200} -- Lovely Perfume Jar
DVD.ActiveItems[290973] = { decorID = 32848, model3D = 8613293, source = "catalog", minBuild = 120200} -- Lovely Opulent Perfume Bottle
DVD.ActiveItems[290975] = { decorID = 32849, model3D = 8613294, source = "catalog", minBuild = 120200} -- Lovely Decadent Perfume Bottle
DVD.ActiveItems[290977] = { decorID = 32812, model3D = 8230082, source = "catalog", minBuild = 120200} -- Lovely Perfume Collection
DVD.ActiveItems[290979] = { decorID = 32472, model3D = 8230091, source = "catalog", minBuild = 120200} -- Lovely Flower-Strewn Pergola
DVD.ActiveItems[289956] = { decorID = 32851, model3D = 8597287, source = "catalog", minBuild = 120200} -- Preystalker's Seething Bust
DVD.ActiveItems[290981] = { decorID = 32470, model3D = 8230078, source = "catalog", minBuild = 120200} -- Lovely Plush Pet Bed
DVD.ActiveItems[289958] = { decorID = 32852, model3D = 8597288, source = "catalog", minBuild = 120200} -- Preystalker's Seething Effigy
DVD.ActiveItems[290983] = { decorID = 32471, model3D = 8230089, source = "catalog", minBuild = 120200} -- Lovely Heart-Shaped Bush
DVD.ActiveItems[289961] = { decorID = 32853, model3D = 8597289, source = "catalog", minBuild = 120200} -- Preystalker's Malice Bust
DVD.ActiveItems[290985] = { decorID = 32857, model3D = 8613295, source = "catalog", minBuild = 120200} -- Lovely Plush Stool
DVD.ActiveItems[289963] = { decorID = 32854, model3D = 8597290, source = "catalog", minBuild = 120200} -- Preystalker's Malice Effigy
DVD.ActiveItems[290987] = { decorID = 32675, model3D = 8230080, source = "catalog", minBuild = 120200} -- Lovely Opulent Vanity
DVD.ActiveItems[289965] = { decorID = 32855, model3D = 8597291, source = "catalog", minBuild = 120200} -- Preystalker's Vengeance Bust
DVD.ActiveItems[290989] = { decorID = 32322, model3D = 8230088, source = "catalog", minBuild = 120200} -- Lovely Writing Desk
DVD.ActiveItems[289967] = { decorID = 32856, model3D = 8597292, source = "catalog", minBuild = 120200} -- Preystalker's Vengeance Effigy
DVD.ActiveItems[258142] = { decorID = 11869, model3D = 7277020, source = "catalog", minBuild = 120200} -- Nazjatar Framing Post
DVD.ActiveItems[258143] = { decorID = 11870, model3D = 7277021, source = "catalog", minBuild = 120200} -- Spirit Anemones
DVD.ActiveItems[291006] = { decorID = 34711, model3D = 1019064, source = "catalog", minBuild = 120200} -- Alliance Ceremonial Standard
DVD.ActiveItems[291008] = { decorID = 34712, model3D = 1029341, source = "catalog", minBuild = 120200} -- Horde Ceremonial Standard
DVD.ActiveItems[291010] = { decorID = 34713, model3D = 2428547, source = "catalog", minBuild = 120200} -- Alliance Battlefield Banner
DVD.ActiveItems[291012] = { decorID = 34714, model3D = 2428548, source = "catalog", minBuild = 120200} -- Horde Battlefield Banner
DVD.ActiveItems[291052] = { decorID = 34780, model3D = 8230085, source = "catalog", minBuild = 120200} -- Lovely Opulent Fountain
DVD.ActiveItems[285969] = { decorID = 23890, model3D = 7299720, source = "vendor", minBuild = 120200} -- Titanic Thermal Vent
DVD.ActiveItems[285972] = { decorID = 30748, model3D = 7284134, source = "vendor", minBuild = 120200} -- Fractalite Pentagonal Boulder
DVD.ActiveItems[285974] = { decorID = 30749, model3D = 7342421, source = "vendor", minBuild = 120200} -- Mantle Vault Geode Fragment
DVD.ActiveItems[285976] = { decorID = 30750, model3D = 7345448, source = "vendor", minBuild = 120200} -- Azerite Crystal Bloom
DVD.ActiveItems[285978] = { decorID = 30751, model3D = 7373455, source = "vendor", minBuild = 120200} -- Azerite Gem Disc
DVD.ActiveItems[285980] = { decorID = 30755, model3D = 7881333, source = "vendor", minBuild = 120200} -- Fractalite Diamond Rubble
DVD.ActiveItems[285982] = { decorID = 30756, model3D = 7889249, source = "vendor", minBuild = 120200} -- Fractalite Cube Rock
DVD.ActiveItems[285988] = { decorID = 30759, model3D = 7967020, source = "vendor", minBuild = 120200} -- Shattered Void Cluster
DVD.ActiveItems[285990] = { decorID = 24513, model3D = 7299759, source = "vendor", minBuild = 120200} -- Titanic Rack
DVD.ActiveItems[264496] = { decorID = 15760, model3D = 7132477, source = "quest", minBuild = 120200} -- Sacred Witherbark Elemental Lantern
DVD.ActiveItems[289072] = { decorID = 32625, model3D = 576627, source = "vendor", minBuild = 120200} -- Stormstout's Recovered Notes
DVD.ActiveItems[264511] = { decorID = 15771, model3D = 7334609, source = "vendor", minBuild = 120200} -- Singularity Core
DVD.ActiveItems[258230] = { decorID = 11914, model3D = 2737661, source = "catalog", minBuild = 120200} -- Shirakess Satchel
DVD.ActiveItems[258232] = { decorID = 11915, model3D = 2903129, source = "catalog", minBuild = 120200} -- Azshara's Eternal Prize
DVD.ActiveItems[258234] = { decorID = 11916, model3D = 2911922, source = "catalog", minBuild = 120200} -- Azsharan Brazier
DVD.ActiveItems[288130] = { decorID = 31947, model3D = 974176, source = "vendor", minBuild = 120200} -- Dawnseeker's High Seat
DVD.ActiveItems[288133] = { decorID = 31946, model3D = 967730, source = "vendor", minBuild = 120200} -- Skettis Golden Feather Post
DVD.ActiveItems[288135] = { decorID = 31951, model3D = 8522078, source = "vendor", minBuild = 120200} -- Sun-Sage's Library Lamp
DVD.ActiveItems[288137] = { decorID = 31952, model3D = 8522080, source = "vendor", minBuild = 120200} -- Sun-Sage's Light Globe
DVD.ActiveItems[288139] = { decorID = 31953, model3D = 8522081, source = "vendor", minBuild = 120200} -- Suramar Hanging Lantern
DVD.ActiveItems[288141] = { decorID = 31948, model3D = 1361061, source = "vendor", minBuild = 120200} -- Grand Ancient Mana Font
DVD.ActiveItems[288143] = { decorID = 31949, model3D = 1361856, source = "vendor", minBuild = 120200} -- Suramar City Carriage
DVD.ActiveItems[288145] = { decorID = 31950, model3D = 1367346, source = "vendor", minBuild = 120200} -- Leyweaver's Scroll Pouch
DVD.ActiveItems[269740] = { decorID = 21304, model3D = 7241284, source = "vendor", minBuild = 120200} -- Titanic Power Generator
DVD.ActiveItems[290239] = { decorID = 32933, model3D = 2467623, source = "catalog", minBuild = 120200} -- Azsh'ari Weathervane
DVD.ActiveItems[290242] = { decorID = 32929, model3D = 2739860, source = "catalog", minBuild = 120200} -- Wide Azsh'ari Chair
DVD.ActiveItems[258291] = { decorID = 11937, model3D = 6683997, source = "drop", minBuild = 120200} -- Latched Primitive Ritual Effigy
DVD.ActiveItems[258293] = { decorID = 11939, model3D = 6697866, source = "drop", minBuild = 120200} -- Brown Primitive Banner
DVD.ActiveItems[265709] = { decorID = 17476, model3D = 6033618, source = "quest", minBuild = 120200} -- Gilded Heirloom Sunstrider Tongs
DVD.ActiveItems[290306] = { decorID = 32928, model3D = 1100254, source = "vendor", minBuild = 120200} -- Leybriar Sapling
DVD.ActiveItems[290308] = { decorID = 32927, model3D = 1108688, source = "vendor", minBuild = 120200} -- Imported Mana Crystal
DVD.ActiveItems[290310] = { decorID = 32932, model3D = 801479, source = "vendor", minBuild = 120200} -- Historic Kirin Tor Banner
DVD.ActiveItems[285193] = { decorID = 25285, model3D = 6005279, source = "vendor", minBuild = 120200} -- Opened Silvermoon Crate
DVD.ActiveItems[285195] = { decorID = 25281, model3D = 6081190, source = "vendor", minBuild = 120200} -- Stack of Weathered Scrolls
DVD.ActiveItems[285197] = { decorID = 25280, model3D = 6050863, source = "vendor", minBuild = 120200} -- Mysterious Sin'dorei Candelabra
DVD.ActiveItems[285199] = { decorID = 25309, model3D = 1383908, source = "vendor", minBuild = 120200} -- Coagulated Anguish Fragment
DVD.ActiveItems[285201] = { decorID = 25310, model3D = 1383944, source = "vendor", minBuild = 120200} -- Coagulated Anguish Crystal
DVD.ActiveItems[285203] = { decorID = 25283, model3D = 6209620, source = "vendor", minBuild = 120200} -- Folded Silvermoon Drapes
DVD.ActiveItems[285205] = { decorID = 25282, model3D = 6209618, source = "vendor", minBuild = 120200} -- Flowing Silvermoon Drapes
DVD.ActiveItems[285207] = { decorID = 25273, model3D = 4496832, source = "vendor", minBuild = 120200} -- Brass Sin'dorei Compass
DVD.ActiveItems[278044] = { decorID = 26201, model3D = 5503816, source = "quest", minBuild = 120200} -- Kobold's Hanging Kandles
DVD.ActiveItems[254776] = { decorID = 10543, model3D = 7361279, source = "quest", minBuild = 120200} -- Silvermoon Unity Chandelier
DVD.ActiveItems[290454] = { decorID = 31091, model3D = 8282778, source = "vendor", minBuild = 120200} -- Tall Round Metallic Column
DVD.ActiveItems[290456] = { decorID = 30893, model3D = 8282779, source = "vendor", minBuild = 120200} -- Short Round Metallic Column
DVD.ActiveItems[290458] = { decorID = 30943, model3D = 8282784, source = "vendor", minBuild = 120200} -- Spiral Metallic Stairs
DVD.ActiveItems[290460] = { decorID = 30944, model3D = 8282785, source = "vendor", minBuild = 120200} -- Counterspiral Metallic Stairs
DVD.ActiveItems[290462] = { decorID = 30891, model3D = 8282771, source = "vendor", minBuild = 120200} -- Tall Square Metallic Column
DVD.ActiveItems[290464] = { decorID = 30892, model3D = 8282775, source = "vendor", minBuild = 120200} -- Short Square Metallic Column
DVD.ActiveItems[290466] = { decorID = 30888, model3D = 8282767, source = "vendor", minBuild = 120200} -- Small Metallic Floor Tile
DVD.ActiveItems[290468] = { decorID = 30887, model3D = 8282766, source = "vendor", minBuild = 120200} -- Large Metallic Floor Tile
DVD.ActiveItems[290470] = { decorID = 30894, model3D = 8282780, source = "vendor", minBuild = 120200} -- Small Metallic Wall Tile
DVD.ActiveItems[290472] = { decorID = 30895, model3D = 8282781, source = "vendor", minBuild = 120200} -- Large Metallic Wall Tile
DVD.ActiveItems[289449] = { decorID = 32626, model3D = 8569044, source = "vendor", minBuild = 120200} -- Scale of the Black Prince
DVD.ActiveItems[290474] = { decorID = 31107, model3D = 8424730, source = "vendor", minBuild = 120200} -- Tiny Metallic Tile
DVD.ActiveItems[290476] = { decorID = 31092, model3D = 8282783, source = "vendor", minBuild = 120200} -- Wide Metallic Staircase
DVD.ActiveItems[290478] = { decorID = 30890, model3D = 8282770, source = "vendor", minBuild = 120200} -- Small Triangular Metallic Tile
DVD.ActiveItems[290480] = { decorID = 30889, model3D = 8282769, source = "vendor", minBuild = 120200} -- Large Triangular Metallic Tile
DVD.ActiveItems[290482] = { decorID = 31099, model3D = 8282792, source = "vendor", minBuild = 120200} -- Tall Round Stone Column
DVD.ActiveItems[290484] = { decorID = 31100, model3D = 8282793, source = "vendor", minBuild = 120200} -- Short Round Stone Column
DVD.ActiveItems[290486] = { decorID = 31103, model3D = 8282798, source = "vendor", minBuild = 120200} -- Spiral Stone Stairs
DVD.ActiveItems[290488] = { decorID = 31104, model3D = 8282799, source = "vendor", minBuild = 120200} -- Counterspiral Stone Stairs
DVD.ActiveItems[290490] = { decorID = 31097, model3D = 8282790, source = "vendor", minBuild = 120200} -- Tall Square Stone Column
DVD.ActiveItems[290492] = { decorID = 31098, model3D = 8282791, source = "vendor", minBuild = 120200} -- Short Square Stone Column
DVD.ActiveItems[290494] = { decorID = 31094, model3D = 8282787, source = "vendor", minBuild = 120200} -- Small Stone Floor Tile
DVD.ActiveItems[290498] = { decorID = 31101, model3D = 8282794, source = "vendor", minBuild = 120200} -- Small Stone Wall Tile
DVD.ActiveItems[290500] = { decorID = 31440, model3D = 8282795, source = "vendor", minBuild = 120200} -- Large Stone Wall Tile
DVD.ActiveItems[290502] = { decorID = 31108, model3D = 8454516, source = "vendor", minBuild = 120200} -- Tiny Stone Tile
DVD.ActiveItems[290504] = { decorID = 31102, model3D = 8282797, source = "vendor", minBuild = 120200} -- Wide Stone Staircase
DVD.ActiveItems[290506] = { decorID = 31096, model3D = 8282789, source = "vendor", minBuild = 120200} -- Small Triangular Stone Tile
DVD.ActiveItems[290508] = { decorID = 31095, model3D = 8282788, source = "vendor", minBuild = 120200} -- Large Triangular Stone Tile
DVD.ActiveItems[289528] = { decorID = 32711, model3D = 4689412, source = "catalog", minBuild = 120200} -- Wide Deepskar Leather Awning
DVD.ActiveItems[289530] = { decorID = 32710, model3D = 4689404, source = "catalog", minBuild = 120200} -- Deepskar Campfire Grill
DVD.ActiveItems[289532] = { decorID = 32679, model3D = 4689413, source = "catalog", minBuild = 120200} -- Clay Deepskar Kiln
DVD.ActiveItems[289534] = { decorID = 32680, model3D = 4860712, source = "catalog", minBuild = 120200} -- Earthen Mineral Sconce
DVD.ActiveItems[292607] = { decorID = 34777, model3D = 8209629, source = "drop", minBuild = 120200} -- Void-Suffused Titan Orb
DVD.ActiveItems[289536] = { decorID = 32682, model3D = 7557635, source = "catalog", minBuild = 120200} -- Deepskar Blueflame Torch
DVD.ActiveItems[292609] = { decorID = 34721, model3D = 7344951, source = "drop", minBuild = 120200} -- Energized Titan Conduit
DVD.ActiveItems[289538] = { decorID = 32681, model3D = 7516750, source = "catalog", minBuild = 120200} -- Deepskar Enchanter's Shrine
DVD.ActiveItems[292611] = { decorID = 25322, model3D = 7241285, source = "drop", minBuild = 120200} -- Inscrutable Titan Console
DVD.ActiveItems[289540] = { decorID = 24892, model3D = 7299727, source = "catalog", minBuild = 120200} -- Titan Energy Pylon
DVD.ActiveItems[292613] = { decorID = 34735, model3D = 8297174, source = "drop", minBuild = 120200} -- Gate of the Titans
DVD.ActiveItems[289542] = { decorID = 32709, model3D = 1277051, source = "catalog", minBuild = 120200} -- Drogbar Shellmonger's Stall
DVD.ActiveItems[292615] = { decorID = 34734, model3D = 7967019, source = "drop", minBuild = 120200} -- Coalesced Void Cluster
DVD.ActiveItems[289544] = { decorID = 32674, model3D = 1982790, source = "catalog", minBuild = 120200} -- Mortar of Pulverized Azerite
DVD.ActiveItems[264661] = { decorID = 15896, model3D = 6701019, source = "quest", minBuild = 120200} -- Crowned Ren'dorei Tent
DVD.ActiveItems[289772] = { decorID = 32795, model3D = 1267051, source = "quest", minBuild = 120200} -- Silver Hand Candelabra
DVD.ActiveItems[285986] = { decorID = 30758, model3D = 7966210, source = "vendor", minBuild = 120200} -- Tall Azerite Waterfall
DVD.ActiveItems[285984] = { decorID = 30757, model3D = 7930123, source = "vendor", minBuild = 120200} -- Wide Azerite Waterfall
DVD.ActiveItems[289630] = { decorID = 25277, model3D = 7932539, source = "catalog", minBuild = 120200} -- Grand Architect's Prize
DVD.ActiveItems[290669] = { decorID = 32178, model3D = 5143660, source = "catalog", minBuild = 120200} -- Lovely Picnic Basket
DVD.ActiveItems[290671] = { decorID = 32179, model3D = 5143662, source = "catalog", minBuild = 120200} -- Lovely Picnic Blanket
DVD.ActiveItems[290673] = { decorID = 32180, model3D = 5143663, source = "catalog", minBuild = 120200} -- Lovely Floral Arch
DVD.ActiveItems[286579] = { decorID = 25290, model3D = 6739469, source = "vendor", minBuild = 120200} -- Bound Preystalker's Tome
DVD.ActiveItems[290675] = { decorID = 32181, model3D = 5143669, source = "catalog", minBuild = 120200} -- Lovely Cologne Bottle
DVD.ActiveItems[289653] = { decorID = 28112, model3D = 5933740, source = "vendor", minBuild = 120200} -- Gathering Goblins Game Spread
DVD.ActiveItems[290677] = { decorID = 32182, model3D = 5143672, source = "catalog", minBuild = 120200} -- Lovely Perfume Bottle
DVD.ActiveItems[290679] = { decorID = 32183, model3D = 5143673, source = "catalog", minBuild = 120200} -- Lovely Vase of Roses
DVD.ActiveItems[290681] = { decorID = 32184, model3D = 5143676, source = "catalog", minBuild = 120200} -- Lovely Floral Wall Banner
DVD.ActiveItems[290683] = { decorID = 32185, model3D = 5143677, source = "catalog", minBuild = 120200} -- Lovely Floral Streamer
DVD.ActiveItems[290685] = { decorID = 32186, model3D = 5143678, source = "catalog", minBuild = 120200} -- Lovely Set of Floral Streamers
DVD.ActiveItems[290687] = { decorID = 32187, model3D = 5143679, source = "catalog", minBuild = 120200} -- Lovely Standing Floral Wreath
DVD.ActiveItems[290689] = { decorID = 32188, model3D = 5143681, source = "catalog", minBuild = 120200} -- Lovely Candle-Lit Bouquet
DVD.ActiveItems[290691] = { decorID = 32189, model3D = 5143682, source = "catalog", minBuild = 120200} -- Lovely Floral Heart Wreath
DVD.ActiveItems[290693] = { decorID = 32190, model3D = 5143684, source = "catalog", minBuild = 120200} -- Lovely Floral Picnic Umbrella
DVD.ActiveItems[290695] = { decorID = 32191, model3D = 5404364, source = "catalog", minBuild = 120200} -- Lovely Sealed Crate
DVD.ActiveItems[290697] = { decorID = 32192, model3D = 5489503, source = "catalog", minBuild = 120200} -- Lovely Candle
DVD.ActiveItems[290699] = { decorID = 32196, model3D = 8524547, source = "catalog", minBuild = 120200} -- Lovely Opened Crate
DVD.ActiveItems[290701] = { decorID = 32197, model3D = 8524550, source = "catalog", minBuild = 120200} -- Lovely Crate Lid
DVD.ActiveItems[289901] = { decorID = 32649, model3D = 1102495, source = "vendor", minBuild = 120200} -- Leyblossom
DVD.ActiveItems[290496] = { decorID = 31093, model3D = 8282786, source = "vendor", minBuild = 120200} -- Large Stone Floor Tile
DVD.ActiveItems[292604] = { decorID = 34723, model3D = 7345449, source = "drop", minBuild = 120200} -- Flowing Azerite Crystal Formation
DVD.ActiveItems[292617] = { decorID = 34812, model3D = 8540005, source = "drop", minBuild = 120200} -- Pristine Titan Projector

end)(...);