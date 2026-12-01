-------------------------------------------------------------------------------
-- Decor Vendor: CatalogDumper.lua
-- Dev-only dump commands for the data pipeline:
--   /dvseek dump catalog  - Scan housing catalog → DV_DumpLog.catalogDump
--   /dvseek dump bosses   - Scan Encounter Journal → DV_DumpLog.bossDump
-------------------------------------------------------------------------------
local addonName, DVD = ...

DVD.CatalogDumper = DVD.CatalogDumper or {}
local Dumper = DVD.CatalogDumper
-------------------------------------------------
-- Persistent dump storage
-------------------------------------------------

local DV_DumpLog = DV_DumpLog or {}
-------------------------------------------------------------------------------
-- Configuration
-------------------------------------------------------------------------------
local MAX_DECOR_ID         = 100000  -- Upper bound of decorID range to scan
local BATCH_SIZE           = 200    -- IDs to process per tick (catalog dump)
local TICK_INTERVAL        = 0.01   -- Seconds between batches (catalog dump)
local PROGRESS_EVERY       = 1000   -- Print progress every N IDs (catalog dump)
local BOSS_TICK_INTERVAL   = 0.02   -- Seconds between instance batches (boss dump)
local BOSS_PROGRESS_EVERY  = 10     -- Report progress every N instances (boss dump)

-------------------------------------------------------------------------------
-- Helper: safely fetch catalog entry for a decorID (entryType must be 1).
-- Wrapped in pcall because the API can throw on some invalid/edge IDs.
-------------------------------------------------------------------------------
local function TryGetCatalogEntry(decorID)
    local ok, info = pcall(C_HousingCatalog.GetCatalogEntryInfoByRecordID, 1, decorID, true)
    if ok and info and info.name and info.name ~= "" then
        return info
    end
    return nil
end

-------------------------------------------------------------------------------
-- Helper: build set of known decorIDs from baked CatalogData.
-------------------------------------------------------------------------------
local function GetKnownDecorIDs()
    local known = {}
    local items = DVD.CatalogData and DVD.CatalogData.Items
    if items then
        for id in pairs(items) do
            known[id] = true
        end
    end
    return known
end

-------------------------------------------------------------------------------
-- Helper: extract catalog entry fields into a dump table row.
-------------------------------------------------------------------------------
local function PackCatalogEntry(decorID, info)
    return {
        decorID             = decorID,
        name                = info.name,
        itemID              = info.itemID,
        sourceText          = info.sourceText,
        quality             = info.quality,
        quantity            = info.quantity,
        numPlaced           = info.numPlaced,
        isAllowedIndoors    = info.isAllowedIndoors,
        isAllowedOutdoors   = info.isAllowedOutdoors,
        placementCost       = info.placementCost,
        iconTexture         = info.iconTexture,
        asset               = info.asset,
        uiModelSceneID      = info.uiModelSceneID,
        firstAcquisitionBonus = info.firstAcquisitionBonus,
        categoryIDs         = info.categoryIDs,
        subcategoryIDs      = info.subcategoryIDs,
        size                = info.size,
    }
end

-------------------------------------------------------------------------------
-- DumpCatalog: Kicks off an async scan of all decorIDs 1..MAX_DECOR_ID.
-- Results are stored in DV_DumpLog.catalogDump.
-------------------------------------------------------------------------------
function Dumper.DumpCatalog()
    if Dumper._running then
        DVD.Utils.PrintMessage("Catalog dump already in progress.")
        return
    end

    Dumper._running = true

    -- Ensure the storage table exists (wipe previous dump)
    DV_DumpLog.catalogDump = {}
    local results = DV_DumpLog.catalogDump

    local currentID   = 1
    local foundCount  = 0
    local lastReport  = 0  -- Track the last progress-report threshold

    DVD.Utils.PrintMessage("Starting catalog dump (IDs 1.." .. MAX_DECOR_ID .. ")...")

    local ticker
    ticker = C_Timer.NewTicker(TICK_INTERVAL, function()
        local batchEnd = math.min(currentID + BATCH_SIZE - 1, MAX_DECOR_ID)

        for decorID = currentID, batchEnd do
            local info = TryGetCatalogEntry(decorID)
            if info then
                foundCount = foundCount + 1
                results[foundCount] = PackCatalogEntry(decorID, info)
            end
        end

        -- Progress reporting
        local progressThreshold = math.floor(batchEnd / PROGRESS_EVERY) * PROGRESS_EVERY
        if progressThreshold > lastReport and batchEnd < MAX_DECOR_ID then
            lastReport = progressThreshold
            DVD.Utils.PrintMessage(
                string.format("Dump progress: %d/%d (%d found so far)",
                    progressThreshold, MAX_DECOR_ID, foundCount)
            )
        end

        currentID = batchEnd + 1

        -- Finished?
        if currentID > MAX_DECOR_ID then
            ticker:Cancel()
            Dumper._running = false
            DVD.Utils.PrintMessage(
                string.format("Catalog dump complete: %d decorations found. /reload to save.",
                    foundCount)
            )
        end
    end)
end

-------------------------------------------------------------------------------
-- DumpNewItems: Incremental scan — only decorIDs NOT in CatalogData.Items.
-- Much faster than a full dump when only a few items were added.
-- Results are stored in DV_DumpLog.catalogDump (replaces previous dump).
-------------------------------------------------------------------------------
function Dumper.DumpNewItems()
    if Dumper._running then
        DVD.Utils.PrintMessage("Catalog dump already in progress.")
        return
    end

    local knownIDs = GetKnownDecorIDs()
    local knownCount = 0
    for _ in pairs(knownIDs) do knownCount = knownCount + 1 end

    if knownCount == 0 then
        DVD.Utils.PrintMessage("No existing catalog data found. Run a full dump instead: /dvseek dump catalog")
        return
    end

    Dumper._running = true

    DV_DumpLog.catalogDump = {}
    local results = DV_DumpLog.catalogDump

    local currentID   = 1
    local foundCount  = 0
    local skippedCount = 0
    local lastReport  = 0

    DVD.Utils.PrintMessage(string.format(
        "Starting incremental dump (skipping %d known items, scanning 1..%d)...",
        knownCount, MAX_DECOR_ID))

    local ticker
    ticker = C_Timer.NewTicker(TICK_INTERVAL, function()
        local batchEnd = math.min(currentID + BATCH_SIZE - 1, MAX_DECOR_ID)

        for decorID = currentID, batchEnd do
            if knownIDs[decorID] then
                skippedCount = skippedCount + 1
            else
                local info = TryGetCatalogEntry(decorID)
                if info then
                    foundCount = foundCount + 1
                    results[foundCount] = PackCatalogEntry(decorID, info)
                end
            end
        end

        -- Progress reporting
        local progressThreshold = math.floor(batchEnd / PROGRESS_EVERY) * PROGRESS_EVERY
        if progressThreshold > lastReport and batchEnd < MAX_DECOR_ID then
            lastReport = progressThreshold
            DVD.Utils.PrintMessage(
                string.format("Scan progress: %d/%d (%d new found, %d skipped)",
                    progressThreshold, MAX_DECOR_ID, foundCount, skippedCount)
            )
        end

        currentID = batchEnd + 1

        if currentID > MAX_DECOR_ID then
            ticker:Cancel()
            Dumper._running = false
            DVD.Utils.PrintMessage(
                string.format("Incremental dump complete: %d new items found (%d known skipped). /reload to save.",
                    foundCount, skippedCount)
            )
        end
    end)
end

-------------------------------------------------------------------------------
-- DumpCategories: Scans housing catalog categories and subcategories.
-- Results are stored in DV_DumpLog.categoryDump.
-------------------------------------------------------------------------------
function Dumper.DumpCategories()
    -- Ensure the storage table exists (wipe previous dump)
    DV_DumpLog.categoryDump = {
        categories = {},
        subcategories = {},
    }
    local results = DV_DumpLog.categoryDump

    local categoryCount = 0
    local subcategoryCount = 0

    -- Scan categories (IDs 1-10)
    for categoryID = 1, 10 do
        local success, info = pcall(C_HousingCatalog.GetCatalogCategoryInfo, categoryID)
        if success and info and info.name and info.name ~= "" then
            categoryCount = categoryCount + 1
            results.categories[categoryID] = {
                name = info.name,
                subcategoryIDs = info.subcategoryIDs or {},
            }
        end
    end

    -- Scan subcategories (IDs 1-60)
    for subcategoryID = 1, 60 do
        local success, info = pcall(C_HousingCatalog.GetCatalogSubcategoryInfo, subcategoryID)
        if success and info and info.name and info.name ~= "" then
            subcategoryCount = subcategoryCount + 1
            results.subcategories[subcategoryID] = {
                name = info.name,
            }
        end
    end

    DVD.Utils.PrintMessage(
        string.format("Dumped %d categories, %d subcategories. /reload to save.",
            categoryCount, subcategoryCount)
    )
end

-------------------------------------------------------------------------------
-- DumpBossFloorMaps: Scans the Encounter Journal for every boss encounter
-- and resolves the correct dungeon floor mapID for each.
-- Results are stored in DV_DumpLog.bossDump.
-------------------------------------------------------------------------------
function Dumper.DumpBossFloorMaps()
    if Dumper._bossRunning then
        DVD.Utils.PrintMessage("Boss dump already in progress.")
        return
    end
    Dumper._bossRunning = true

    -- Load Encounter Journal addon
    if C_AddOns and C_AddOns.LoadAddOn then
        pcall(C_AddOns.LoadAddOn, "Blizzard_EncounterJournal")
    end

    -- Verify required EJ APIs
    if not (EJ_GetNumTiers and EJ_SelectTier and EJ_GetInstanceByIndex
            and EJ_SelectInstance and EJ_GetEncounterInfoByIndex
            and EJ_GetInstanceInfo) then
        DVD.Utils.PrintMessage("Encounter Journal API not available.")
        Dumper._bossRunning = false
        return
    end

    -- Save current EJ state for restoration
    local savedTier = EJ_GetCurrentTier and EJ_GetCurrentTier()

    -- Phase 1: Build work queue (synchronous — fast)
    local workQueue = {}
    for tier = 1, EJ_GetNumTiers() do
        EJ_SelectTier(tier)
        for isRaid = 0, 1 do
            local instIdx = 1
            while true do
                local instID = EJ_GetInstanceByIndex(instIdx, isRaid == 1)
                if not instID or instID == 0 then break end
                workQueue[#workQueue + 1] = {
                    tier   = tier,
                    instID = instID,
                    isRaid = (isRaid == 1),
                }
                instIdx = instIdx + 1
            end
        end
    end

    DVD.Utils.PrintMessage(string.format("Boss dump: scanning %d instances...", #workQueue))

    -- Wipe previous dump
    DV_DumpLog.bossDump = {}
    local results = DV_DumpLog.bossDump
    local foundCount = 0
    local queueIdx = 1

    -- Helper: check if encounterID lives on a given map
    local function mapHasEncounter(mapID, encounterID)
        if not mapID or mapID <= 0 then return false end
        if not C_EncounterJournal or not C_EncounterJournal.GetEncountersOnMap then
            return false
        end
        local encs = C_EncounterJournal.GetEncountersOnMap(mapID)
        if encs then
            for _, enc in ipairs(encs) do
                if enc.encounterID == encounterID then return true end
            end
        end
        return false
    end

    -- Helper: resolve floor mapID by searching base map + children + grandchildren
    local function resolveFloorMap(baseMapID, encounterID)
        if not baseMapID or baseMapID <= 0 then return nil end
        if mapHasEncounter(baseMapID, encounterID) then return baseMapID end
        if not C_Map or not C_Map.GetMapChildrenInfo then return nil end
        local children = C_Map.GetMapChildrenInfo(baseMapID)
        if children then
            for _, child in ipairs(children) do
                if mapHasEncounter(child.mapID, encounterID) then
                    return child.mapID
                end
                local grandchildren = C_Map.GetMapChildrenInfo(child.mapID)
                if grandchildren then
                    for _, gc in ipairs(grandchildren) do
                        if mapHasEncounter(gc.mapID, encounterID) then
                            return gc.mapID
                        end
                    end
                end
            end
        end
        -- Brute-force: scan nearby mapIDs (base ± 20) for encounters the
        -- hierarchy walk missed (some floors aren't children of the base map)
        local lo = math.max(1, baseMapID - 20)
        local hi = math.min(3000, baseMapID + 20)
        for probe = lo, hi do
            if probe ~= baseMapID and mapHasEncounter(probe, encounterID) then
                return probe
            end
        end
        return nil
    end

    -- Phase 2: Async processing — one instance per tick
    local ticker
    ticker = C_Timer.NewTicker(BOSS_TICK_INTERVAL, function()
        if queueIdx > #workQueue then
            ticker:Cancel()
            Dumper._bossRunning = false
            if savedTier and EJ_SelectTier then
                pcall(EJ_SelectTier, savedTier)
            end
            DVD.Utils.PrintMessage(string.format(
                "Boss dump complete: %d encounters across %d instances. /reload to save.",
                foundCount, #workQueue))
            return
        end

        local work = workQueue[queueIdx]
        EJ_SelectTier(work.tier)
        EJ_SelectInstance(work.instID)

        -- Get instance info: 7th = dungeonAreaMapID, 10th = mapID
        local instName, _, _, _, _, _, dungeonMapID, _, _, mapID10 =
            EJ_GetInstanceInfo(work.instID)

        -- Iterate encounters in this instance
        local encIdx = 1
        while true do
            local encName, _, encID = EJ_GetEncounterInfoByIndex(encIdx)
            if not encName then break end

            -- Try 7th value first, then 10th
            local floorMapID = nil
            local baseMapID = nil
            local baseSource = nil

            if dungeonMapID and dungeonMapID > 0 then
                floorMapID = resolveFloorMap(dungeonMapID, encID)
                if floorMapID then
                    baseMapID = dungeonMapID
                    baseSource = "7th"
                end
            end

            if not floorMapID and mapID10 and mapID10 > 0 then
                floorMapID = resolveFloorMap(mapID10, encID)
                if floorMapID then
                    baseMapID = mapID10
                    baseSource = "10th"
                end
            end

            foundCount = foundCount + 1
            results[foundCount] = {
                bossName     = encName,
                encounterID  = encID,
                instanceID   = work.instID,
                instanceName = instName or "",
                floorMapID   = floorMapID or 0,
                baseMapID    = baseMapID or 0,
                baseMapSource = baseSource or "none",
            }

            encIdx = encIdx + 1
        end

        -- Progress reporting
        if queueIdx % BOSS_PROGRESS_EVERY == 0 then
            DVD.Utils.PrintMessage(string.format(
                "Boss dump: %d/%d instances (%d encounters)",
                queueIdx, #workQueue, foundCount))
        end

        queueIdx = queueIdx + 1
    end)
end

-------------------------------------------------------------------------------
-- Slash Commands
-------------------------------------------------------------------------------
SLASH_DVSEEK1 = "/dvseek"

SlashCmdList["DVSEEK"] = function(msg)
    msg = string.lower(msg or "")
    msg = msg:gsub("^%s+", ""):gsub("%s+$", "")

    if msg == "dump catalog" then
        Dumper.DumpCatalog()
        return
    end

    if msg == "dump new" or msg == "dump newitems" or msg == "dump new items" then
        Dumper.DumpNewItems()
        return
    end

    if msg == "dump categories" or msg == "dump cats" then
        Dumper.DumpCategories()
        return
    end

    if msg == "dump bosses" or msg == "dump bossmaps" or msg == "dump boss maps" then
        Dumper.DumpBossFloorMaps()
        return
    end

    if msg == "dump clear" or msg == "clear dump" then
        DV_DumpLog.catalogDump = nil
        DV_DumpLog.categoryDump = nil
        DV_DumpLog.bossDump = nil
        DVD.Utils.PrintMessage("Dump log cleared. /reload to save.")
        return
    end

    DVD.Utils.PrintMessage("Decor Vendor dump commands:")
    DVD.Utils.PrintMessage("/dvseek dump catalog  - Full housing catalog scan")
    DVD.Utils.PrintMessage("/dvseek dump new      - Scan only decorIDs not in CatalogData.Items")
    DVD.Utils.PrintMessage("/dvseek dump categories - Dump housing categories/subcategories")
    DVD.Utils.PrintMessage("/dvseek dump bosses   - Dump boss encounter floor mapIDs")
    DVD.Utils.PrintMessage("/dvseek dump clear    - Clear saved dump logs")
end

function Dumper.CompareDumpToCatalog()
    DV_DumpLog = DV_DumpLog or {}

    local gallery = DVD.Gallery
    local includedDecorIDs = {}
    local includedCount = 0

    local function AddDecorID(value)
        local decorID = tonumber(value)

        if decorID
        and not includedDecorIDs[decorID] then
            includedDecorIDs[decorID] = true
            includedCount = includedCount + 1
        end
    end

    local function AddLookupTable(lookup)
        if type(lookup) ~= "table" then
            return
        end

        for key, record in pairs(lookup) do
            if type(record) == "table" then
                AddDecorID(
                    record.decorID
                    or record.recordID
                    or key
                )
            else
                AddDecorID(key)
            end
        end
    end

    local function AddRecordList(records)
        if type(records) ~= "table" then
            return
        end

        for _, record in ipairs(records) do
            if type(record) == "table" then
                AddDecorID(
                    record.decorID
                    or record.recordID
                )
            end
        end
    end

    -- Check every possible current catalog location.
    AddLookupTable(DVD.catalogByDecorID)
    AddRecordList(DVD.catalogRecords)

    if gallery then
        AddLookupTable(gallery.catalogByDecorID)
        AddRecordList(gallery.catalogRecords)
    end

    local missing = {}
    local dumpCount = 0
    local matchedCount = 0

    for _, row in ipairs(DV_DumpLog.catalogDump or {}) do
        dumpCount = dumpCount + 1

        local decorID =
            tonumber(
                row.decorID
                or row.recordID
            )

        if decorID
        and includedDecorIDs[decorID] then
            matchedCount = matchedCount + 1
        else
            missing[#missing + 1] = row
        end
    end

    table.sort(missing, function(a, b)
        return
            (tonumber(a.decorID or a.recordID) or 0)
            <
            (tonumber(b.decorID or b.recordID) or 0)
    end)

    DV_DumpLog.dumpOnlyRecords = missing

    print(
        "|cff00ccffDecor Vendor Compare:|r",
        "Dump:",
        dumpCount,
        "Catalog IDs:",
        includedCount,
        "Matched:",
        matchedCount,
        "Dump-only:",
        #missing
    )

    if includedCount == 0 then
        print(
            "|cffff4040Decor Vendor:|r",
            "No loaded catalog records were found. Open the Gallery and wait for its catalog-loaded message before running /dvcompare."
        )
    end
end

-------------------------------------------------
-- Dump-only records viewer
-------------------------------------------------

local dumpViewerFrame

local function CleanDumpField(value)
    if value == nil or value == "" then
        return "-"
    end

    value = tostring(value)
    value = value:gsub("[\r\n\t]+", " ")

    return value
end

local function BuildDumpOnlyText()
    local records =
        DV_DumpLog
        and DV_DumpLog.dumpOnlyRecords
        or {}

    local lines = {
        "Decor Vendor — Dump-Only Catalog Records",
        "Total records: " .. tostring(#records),
        "",
        "#\tDecor ID\tItem ID\tAsset / Model\tScene ID\tPrefab\tName",
        string.rep("-", 115),
    }

    for index, record in ipairs(records) do
        lines[#lines + 1] = table.concat({
            tostring(index),
            CleanDumpField(record.decorID or record.recordID),
            CleanDumpField(record.itemID),
            CleanDumpField(record.asset or record.model3D),
            CleanDumpField(record.uiModelSceneID),
            CleanDumpField(record.isPrefab),
            CleanDumpField(record.name),
        }, "\t")
    end

    return table.concat(lines, "\n")
end

function Dumper.ShowDumpOnlyRecords()
    DV_DumpLog = DV_DumpLog or {}

    local records =
        DV_DumpLog.dumpOnlyRecords
        or {}

    if #records == 0 then
        print(
            "|cffff4040Decor Vendor:|r",
            "There are no dump-only records to display. Run /dvcompare first."
        )
        return
    end

    if not dumpViewerFrame then
        local frame = CreateFrame(
            "Frame",
            "DecorVendorDumpCompareFrame",
            UIParent,
            "BackdropTemplate"
        )

        dumpViewerFrame = frame

        frame:SetSize(980, 620)
        frame:SetPoint("CENTER")
        frame:SetFrameStrata("DIALOG")
        frame:SetFrameLevel(500)
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
        frame:EnableMouse(true)
        frame:RegisterForDrag("LeftButton")

        frame:SetScript("OnDragStart", function(self)
            self:StartMoving()
        end)

        frame:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
        end)

        frame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 14,
            insets = {
                left = 4,
                right = 4,
                top = 4,
                bottom = 4,
            },
        })

        frame:SetBackdropColor(0.055, 0.025, 0.085, 0.98)
        frame:SetBackdropBorderColor(0.62, 0.35, 0.85, 1)

        local title = frame:CreateFontString(
            nil,
            "OVERLAY",
            "GameFontNormalLarge"
        )

        title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
        title:SetText("Decor Vendor — Dump-Only Records")
        title:SetTextColor(0.82, 0.58, 1)

        frame.title = title

        local countText = frame:CreateFontString(
            nil,
            "OVERLAY",
            "GameFontHighlight"
        )

        countText:SetPoint(
            "LEFT",
            title,
            "RIGHT",
            12,
            0
        )

        frame.countText = countText

        local closeButton = CreateFrame(
            "Button",
            nil,
            frame,
            "UIPanelCloseButton"
        )

        closeButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -5, -5)

        local scrollFrame = CreateFrame(
            "ScrollFrame",
            nil,
            frame,
            "UIPanelScrollFrameTemplate"
        )

        scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -50)
        scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -38, 52)

        frame.scrollFrame = scrollFrame

        local editBox = CreateFrame(
            "EditBox",
            nil,
            scrollFrame
        )

        editBox:SetMultiLine(true)
        editBox:SetAutoFocus(false)
        editBox:SetFontObject(ChatFontNormal)
        editBox:SetTextInsets(6, 6, 6, 6)
        editBox:SetWidth(900)
        editBox:SetMaxLetters(0)

        editBox:SetScript("OnEscapePressed", function(self)
            self:ClearFocus()
            frame:Hide()
        end)

        scrollFrame:SetScrollChild(editBox)

        frame.editBox = editBox

        local selectAllButton = CreateFrame(
            "Button",
            nil,
            frame,
            "UIPanelButtonTemplate"
        )

        selectAllButton:SetSize(110, 24)
        selectAllButton:SetPoint(
            "BOTTOMLEFT",
            frame,
            "BOTTOMLEFT",
            18,
            16
        )
        selectAllButton:SetText("Select All")

        selectAllButton:SetScript("OnClick", function()
            editBox:SetFocus()
            editBox:HighlightText()
        end)

        local refreshButton = CreateFrame(
            "Button",
            nil,
            frame,
            "UIPanelButtonTemplate"
        )

        refreshButton:SetSize(110, 24)
        refreshButton:SetPoint(
            "LEFT",
            selectAllButton,
            "RIGHT",
            8,
            0
        )
        refreshButton:SetText("Refresh")

        refreshButton:SetScript("OnClick", function()
            Dumper.ShowDumpOnlyRecords()
        end)

        local closeBottomButton = CreateFrame(
            "Button",
            nil,
            frame,
            "UIPanelButtonTemplate"
        )

        closeBottomButton:SetSize(90, 24)
        closeBottomButton:SetPoint(
            "BOTTOMRIGHT",
            frame,
            "BOTTOMRIGHT",
            -18,
            16
        )
        closeBottomButton:SetText("Close")

        closeBottomButton:SetScript("OnClick", function()
            frame:Hide()
        end)
    end

    local text = BuildDumpOnlyText()
    local lineCount = 1

    for _ in text:gmatch("\n") do
        lineCount = lineCount + 1
    end

    dumpViewerFrame.countText:SetText(
        tostring(#records) .. " records"
    )

    dumpViewerFrame.editBox:SetText(text)
    dumpViewerFrame.editBox:SetHeight(
        math.max(
            520,
            (lineCount + 2) * 16
        )
    )

    dumpViewerFrame.editBox:ClearFocus()
    dumpViewerFrame.scrollFrame:SetVerticalScroll(0)

    dumpViewerFrame:Show()
    dumpViewerFrame:Raise()
end
-------------------------------------------------
-- Dump comparison command
-------------------------------------------------

SLASH_DVDUMPCOMPARE1 = "/dvcompare"

SlashCmdList.DVDUMPCOMPARE = function()
    if not Dumper.CompareDumpToCatalog then
        print(
            "|cffff4040Decor Vendor:|r",
            "CompareDumpToCatalog is unavailable."
        )
        return
    end

    Dumper.CompareDumpToCatalog()
	if Dumper.ShowDumpOnlyRecords then
    Dumper.ShowDumpOnlyRecords()
end
end