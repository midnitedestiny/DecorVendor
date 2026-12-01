--[[
    Decor Vendor - enUS.lua
    English (US) localization - base language
]]

local addonName, DVD = ...

local L = DVD.L

--------------------------------------------------------------------------------
-- General
--------------------------------------------------------------------------------
L["ADDON_TITLE"] = "Decor Vendor"
L["MAIN_TITLE"] = "The Original Decor Vendors"
L["CREATED_BY"] = "Created by MidniteDestiny"
L["LOADING"] = "Loading..."
L["UNKNOWN_ITEM"] = "Unknown Item"

--------------------------------------------------------------------------------
-- Tabs
--------------------------------------------------------------------------------
L["VENDORS"] = "Vendors"
L["PROFESSIONS"] = "Professions"
L["QUESTS"] = "Quests"
L["ACHIEVEMENTS"] = "Achievements"
L["DROPS"] = "Drops"
L["GALLERY_BROWSER"] = "Gallery Browser"

--------------------------------------------------------------------------------
-- Home & Main Window
--------------------------------------------------------------------------------
L["HOME"] = "Home"
L["SETTINGS"] = "Settings"
L["DECOR_VENDOR_SETTINGS"] = "Decor Vendor Settings"
L["SEARCH_PLACEHOLDER"] = "Search vendors or decor..."
L["RESET_VENDORS"] = "Reset Vendors"
L["SELECT_A_CATEGORY"] = "Select a category"
L["SELECT_AN_ITEM"] = "Select an item"
L["NO_DECOR_SELECTED"] = "No Decor Selected"
L["HOME_SUBTITLE"] = "Choose a section to explore decor sources, tracking, and previews."
L["HOME_TIP"] = "Choose a section above. Use the Home button to return here anytime or switch using the bottom tabs."
L["GALLERY_FIRST_LOAD_NOTE"] = "Note: The first load of Gallery can take roughly 1 minute to update"

--------------------------------------------------------------------------------
-- Preview & Waypoint
--------------------------------------------------------------------------------
L["PREVIEW"] = "Preview"
L["WAYPOINT"] = "Waypoint"
L["REAGENTS_NEEDED"] = "Reagents Needed"
L["RECIPE"] = "Recipe"
L["PREVIEW_DECOR_ON_CLICK"] = "Preview decor on click"

--------------------------------------------------------------------------------
-- Status
--------------------------------------------------------------------------------
L["ACTIVE"] = "Active"
L["INACTIVE"] = "Inactive"
L["FOUND"] = "Found"
L["COLLECTED"] = "Collected"
L["NOT_COLLECTED"] = "Not collected"
L["ITEMS"] = "items"

--------------------------------------------------------------------------------
-- Settings
--------------------------------------------------------------------------------
L["DISPLAY"] = "Display"
L["MARK_OPTIONS"] = "Mark Options"
L["HIDE_OPTIONS"] = "Hide Options"
L["MAP"] = "Map"
L["SCALE_FOR_UI"] = "Scale for UI"
L["SHOW_MINIMAP_BUTTON"] = "Show Minimap Button"
L["SHOW_MINIMAP_BUTTON_DESC"] = "Toggles the Decor Vendor icon on the minimap."
L["CLOSE_ON_ESCAPE"] = "Close on Escape"
L["CLOSE_ON_ESCAPE_DESC"] = "Closes the main Decor Vendor window when pressing the Escape key."
L["OPEN_ACHIEVEMENT_FRAME"] = "Open Achievement Frame on Click"
L["OPEN_ACHIEVEMENT_FRAME_DESC"] = "Automatically opens the Blizzard Achievement UI when clicking an achievement card."
L["USE_CUSTOM_FONT"] = "Use Custom Font"
L["USE_CUSTOM_FONT_DESC"] = "Applies a custom font across Decor Vendor's UI."
L["MARK_FOUND_VENDORS"] = "Mark Found Vendors"
L["MARK_FOUND_VENDORS_DESC"] = "Marks a vendor as found once you've interacted with them."
L["MARK_COMPLETED"] = "Mark Completed Quests/Achievements"
L["MARK_COMPLETED_DESC"] = "Visually dims quests and achievements you've already completed."
L["HIDE_COMPLETED_BOSS_DROPS"] = "Hide Completed Boss Drops"
L["HIDE_COMPLETED_BOSS_DROPS_DESC"] = "Removes boss drops you've already collected from the list."
L["HIDE_FOUND_VENDORS"] = "Hide Found Vendors"
L["HIDE_FOUND_VENDORS_DESC"] = "Removes found vendors from the list and map."
L["HIDE_COMPLETED"] = "Hide Completed Quests/Achievements"
L["HIDE_COMPLETED_DESC"] = "Removes completed quests and achievements from their lists."
L["SHOW_WAYPOINT_BUTTON"] = "Show Waypoint Button"
L["SHOW_WAYPOINT_BUTTON_DESC"] = "Shows a dedicated waypoint button beneath the vendor model preview."
L["MERCHANT_CHECKMARKS"] = "Merchant Frame Checkmarks"
L["MERCHANT_CHECKMARKS_DESC"] = "Adds checkmarks to items on the Merchant Frame that you've already collected."
L["VENDOR_LINE_CHECKMARKS"] = "Vendor Line Checkmarks"
L["VENDOR_LINE_CHECKMARKS_DESC"] = "Shows checkmarks in the item popup when clicking a vendor line."

--------------------------------------------------------------------------------
-- Empty States
--------------------------------------------------------------------------------
L["NO_VENDORS_MATCH_SEARCH"] = "No vendors match your search."
L["NO_VENDORS_MATCH_FILTERS"] = "No vendors match these filters."
L["NO_PROFESSIONS_MATCH_SEARCH"] = "No profession items match your search."
L["NO_PROFESSION_DATA"] = "No profession data available."
L["NO_QUESTS_MATCH_SEARCH"] = "No quests match your search."
L["NO_QUEST_DATA"] = "No quest data available."
L["NO_ACHIEVEMENTS_MATCH_SEARCH"] = "No achievements match your search."
L["NO_ACHIEVEMENT_DATA"] = "No achievement data available."
L["NO_BOSS_DROPS_MATCH_SEARCH"] = "No boss drops match your search."
L["NO_BOSS_DROP_DATA"] = "No boss drop data available."
L["UNKNOWN_PROFESSION"] = "Unknown Profession"
L["UNKNOWN_ACHIEVEMENT"] = "Unknown Achievement"
L["UNKNOWN_DROPS"] = "Unknown Drops"
L["UNKNOWN_CATEGORY"] = "Unknown Category"
L["UNKNOWN_HUB"] = "Unknown Hub"
L["UNKNOWN_LOCATION"] = "Unknown Location"

--------------------------------------------------------------------------------
-- Details
--------------------------------------------------------------------------------
L["WORLD_QUEST"] = "World Quest"
L["ITEM_ID"] = "Item ID: "
L["ZONE"] = "Zone: "
L["DECOR_LOCATION"] = "Decor Location"
L["OTHER_BOSS_DROPS"] = "Other Boss Drops"
L["PAGE"] = "Page %d"
L["ITEMS_FOUND"] = "%d / %d"

--------------------------------------------------------------------------------
-- Messages
--------------------------------------------------------------------------------
L["VENDOR_PROGRESS_RESET"] = "Vendor progress reset."
L["LEFT_CLICK_TOGGLE"] = "<Left Click> Toggle window"
L["RIGHT_CLICK_SETTINGS"] = "<Right Click> Settings"

--------------------------------------------------------------------------------
-- Tips & Info
--------------------------------------------------------------------------------
L["TIPS_HELPFUL_INFO"] = "Tips & Helpful Info"
L["SUPPORT_DECOR_VENDOR"] = "Support Decor Vendor"
L["ABOUT"] = "About"
L["EVENTS"] = "Events"

--------------------------------------------------------------------------------
-- MainUI — exhaustive SetText pass (v4, 2026-11-10)
--------------------------------------------------------------------------------
L["TIP"] = "Tip"
L["LEFT_CLICK"] = "<Left Click>"
L["RIGHT_CLICK"] = "<Right Click>"
L["TOGGLE_WINDOW"] = "Toggle window"
L["OPEN_SETTINGS_TOOLTIP"] = "Open Settings"
L["OPEN_HOME_TOOLTIP"] = "Open Home"
L["RETURN_HOME_TOOLTIP"] = "Return to the Decor Vendor section menu."
L["RESET_CONFIRM"] = "Reset all vendor progress?\nThis cannot be undone."
L["LEFT_CLICK_PREVIEW"] = "Left-click to preview in DecorVendor"
L["NPCS"] = "NPCs"
L["DECOR"] = "decor"
L["HOME_DESC_VENDORS"] = "Browse original decor vendors, waypoint support, and vendor locations."
L["HOME_DESC_PROFESSIONS"] = "View crafted decor, recipes, materials, and profession requirements."
L["HOME_DESC_QUESTS"] = "Track decor earned from quests and quest-related unlocks."
L["HOME_DESC_ACHIEVEMENTS"] = "Find decor tied to achievements and collection progress."
L["HOME_DESC_DROPS"] = "Browse decor from bosses, rares, treasures, events, and drops."
L["HOME_DESC_GALLERY"] = "Preview decor in 3D, compare sources, and browse the full collection."

--------------------------------------------------------------------------------
-- Rows -- exhaustive SetText pass (v4, 2026-11-10)
--------------------------------------------------------------------------------
L["ZONE_LABEL"] = "Zone: "
L["LEFT_CLICK_OPEN_VENDOR"] = "Open Vendor Items"
L["RIGHT_CLICK_WAYPOINT"] = "Drop Map Waypoint Pin"
L["OWNED_DECOR"] = "Owned Decor"
L["RECIPE_LEARNED"] = "Recipe Learned"
L["NOT_LEARNED"] = "Not Learned"
L["LEFT_CLICK_VIEW_DECOR_REAGENTS"] = "View Decor & Reagents"
L["LEFT_CLICK_VIEW_REWARDS"] = "View Decor Item Rewards"
L["LEFT_CLICK_OPEN_ACHIEVEMENT"] = "Open Achievement Frame"
L["CLICK_OPTIONS_NOTE"] = "Make sure Click Options is enabled"
L["RIGHT_CLICK_WAYPOINT_PINS"] = "Set Map Waypoint Pins"
L["ACHIEVEMENT_PREVIEW"] = "Achievement Preview"
L["PROGRESS_FOUND"] = "found"
L["PROGRESS_LEARNED"] = "learned"
L["PROGRESS_COMPLETED"] = "completed"
L["PROGRESS_COLLECTED"] = "collected"
L["PROFESSION_LABEL"] = "Profession:"
L["SKILL_REQUIRED"] = "Skill Required:"
L["NOTE_LABEL"] = "Note:"
L["QUEST_LABEL"] = "Quest:"
L["BOSS_LABEL"] = "Boss:"
L["EVENT_LABEL"] = "Event:"
L["LOCATION_LABEL"] = "Location:"
L["UNKNOWN_QUEST"] = "Unknown Quest"
L["UNKNOWN_BOSS"] = "Unknown Boss"
L["FOOTER_COMPANION"] = "Your companion for vendor tracking, decor discovery, and housing collection."
L["DEVELOPED_BY"] = "developed by"
L["EVENT_DECOR_PROMOTIONS"] = "Event Decor & Promotions"
L["TWITCH_DROPS_SOON"] = "More Twitch Drops Coming Soon!"
L["TIPS_TITLE"] = "Tips & Helpful Info"
L["TIPS_SUBTITLE"] = "Quick notes for how Decor Vendor and the Gallery Browser behave."
L["HELPFUL_INFORMATION"] = "Helpful Information"
L["DONATIONS"] = "Donations"
L["TIP_WOWHEAD_LINKS"] = "Wowhead Links"
L["TIP_WOWHEAD_LINKS_BODY"] = "Left-clicking achievements or quests places the Wowhead link directly beneath the decor preview."
L["TIP_ACHIEVEMENT_DECOR"] = "Achievement Decor"
L["TIP_ACHIEVEMENT_DECOR_BODY"] = "For the most accurate achievement progress, log into characters from both factions at least once so the addon can verify faction-specific completion."
L["TIP_ENDEAVOR_VENDORS"] = "Housing Endeavor Vendors"
L["TIP_ENDEAVOR_VENDORS_BODY"] = "Endeavor vendors can appear in either neighborhood, but only the vendor tied to your plot's currently active Neighborhood Endeavor is available. That vendor's card will read |cff30d580Active|r and shows its neighborhood, with the Waypoint button and right-click navigation both enabled. Every other Endeavor vendor's card will read |cffF2B34DInactive|r until their Endeavor becomes the active one."
L["TIP_ACTIVE_INACTIVE"] = "Active/Inactive"
L["TIP_ACTIVE_INACTIVE_BODY"] = "Active in green means the vendor is available right now and has a waypoint. Inactive in amber means it isn't available — usually its event or Neighborhood Endeavor isn't the active one. A vendor with no waypoint information shows no status."
L["TIP_GALLERY_BROWSER"] = "Gallery Browser"
L["TIP_GALLERY_BROWSER_BODY"] = "The first time the Gallery Browser opens during a game session, it may take up to a minute to retrieve Housing Catalog data. This is normal."
L["TIP_PROFESSION_DECOR"] = "Profession Decor"
L["TIP_PROFESSION_DECOR_BODY"] = "Left-clicking opens the decor preview and the reagents window beneath it. Recipe progress is tracked per character, while learned decor ownership is tracked warband-wide."
L["TIP_BOSS_DROPS"] = "Boss Drops"
L["TIP_BOSS_DROPS_BODY"] = "Left-clicking opens the decor preview. Right-clicking opens the map or pins locations for supported rares, bosses, and event drops."
L["TIP_VENDOR_DECOR"] = "Vendor Decor"
L["TIP_VENDOR_DECOR_BODY"] = "Left-clicking opens the vendor preview with the vendor's items displayed beneath it. Left-clicking an item shows its 3D model in the preview pane — turn off 'Preview decor on click' in Settings to keep the vendor in the preview instead."
L["TIP_LEGEND"] = "Legend"
L["TIP_LEGEND_BODY"] = "|cffff2020Red|r = Horde  •  |cff4faaffBlue|r = Alliance  •  |cff00ff00Green|r = Neutral\n|cff9d9d9dGrey line|r = Found Vendor, Completed Quest, or Completed Achievement"
L["TIP_PREVIEW_ON_CLICK"] = "Preview Decor on Click"
L["TIP_PREVIEW_ON_CLICK_BODY"] = "When this is on (it's on by default), left-clicking a decor item in a vendor popup shows its 3D model in the preview pane, replacing the vendor. Turn it off in Settings if you'd rather the vendor stays put."
L["TIP_MERCHANT_CHECKMARKS"] = "Merchant Checkmarks"
L["TIP_MERCHANT_CHECKMARKS_BODY"] = "Items you've already collected show a checkmark on the merchant's window and in vendor popups, so you can see at a glance what you already own. Both can be turned off in Settings."
L["SUPPORT_TITLE"] = "Support Decor Vendor"
L["SUPPORT_INTRO"] = "If you enjoy using Decor Vendor and want to support its development,\nall support is optional and deeply appreciated."
L["SUPPORT_TIP_COPY_BODY"] = "Buttons highlight links for copying. Use Ctrl+C to copy."
L["PREFERRED_SUPPORT"] = "Preferred Support"
L["PAYPAL_FALLBACK_NOTE"] = "If the PayPal link above does not work, you can also use:"
L["THANK_YOU"] = "Thank You"
L["THANK_YOU_BODY"] = "Thank you to those who have supported me."
L["CONTACT_ME"] = "Contact Me"
L["CONTACT_BODY"] = "If you truly need to reach me please use CurseForge messaging."
L["CURSEFORGE_PAGE"] = "CurseForge Page"
L["SUPPORT_CLOSING"] = "Thank you for supporting the addon!\nYour support helps ongoing updates, fixes, and new features."
L["SUPPORTERS"] = "Supporters"
L["ABOUT_DESC"] = "Created by MidniteDestiny\n\nDecor Vendor was forged out of an obsession\nwith turning every corner of Azeroth into a cozy home.\n\nNo more juggling browser tabs or guessing vendor spawns—\njust a streamlined companion built to hunt down every last\nfurniture piece, blueprint, and rare collectible.\n\nInside you'll find:\n• Smart vendor & map tracking\n• Quest, achievement, & raid drops\n• Profession unlocks & custom reagents\n• Live 3D model previews & dress-up viewer\n\nCrafted with care, fueled by coffee,\nand designed for fellow housing enthusiasts.\n"
L["ABOUT_FOOTER"] = "First to introduce vendor tracking"
L["PAYPAL_PREFERRED"] = "PayPal (Preferred)"
L["PAYPAL_ME_FALLBACK"] = "PayPal.me (Fallback)"
L["CURSEFORGE"] = "CurseForge"

--------------------------------------------------------------------------------
-- Gallery -- exhaustive SetText pass (v4, 2026-11-10)
--------------------------------------------------------------------------------
L["GALLERY_TITLE"] = "Decor Vendor Gallery"
L["OPEN_DECOR_VENDOR"] = "Open Decor Vendor"
L["GALLERY_SEARCH_PLACEHOLDER"] = "Search decor, vendor, quest, boss..."
L["SHOWING_ZERO_ITEMS"] = "Showing 0 items"
L["SHOWING_ITEMS"] = "Showing %d of %d items  |  Source: %s"
L["GALLERY_TIP_FIRST_LOAD"] = "First load may take a moment."
L["SIDEBAR_HELP"] = "Left-click to preview.\nRight-click vendor decor to\nset a waypoint."
L["SOURCE_HEADER"] = "SOURCE"
L["NO_ACTION"] = "No Action"
L["SHOW_SOURCE_LOCATION"] = "Show Source Location"
L["OPEN_ACHIEVEMENT"] = "Open Achievement"
L["PREVIEW_UNAVAILABLE"] = "Preview Unavailable"
L["OPEN_HOUSING_CATALOGUE"] = "Open Housing Catalogue"
L["OPEN_HOUSING_CATALOGUE_LINK"] = "Open Housing Catalogue Link"
L["NO_PREVIEW_AVAILABLE"] = "NO PREVIEW AVAILABLE"
L["ASSET_MISSING"] = "(Asset missing from game files)"
L["REQUIREMENT_LABEL"] = "Requirement:"
L["UNKNOWN"] = "Unknown"
L["UNKNOWN_DECOR"] = "Unknown Decor"
L["HOUSING_DECOR"] = "Housing Decor"
L["SOURCE_PREFIX"] = "Source: "
L["SOLD_BY_PREFIX"] = "Sold by: "
L["LEFT_CLICK_PREVIEW_GALLERY"] = "Left-click: Preview"
L["RIGHT_CLICK_WAYPOINT_GALLERY"] = "Right-click: Set vendor waypoint"
L["MULTIPLE_LOCATIONS"] = "Multiple locations"
L["ENTRANCES_LABEL"] = "Entrances:"
L["DROPS_FROM"] = "Drops from:"
L["IN_GAME_SHOP"] = "In-Game Shop"
L["QUEST_REWARD"] = "Quest reward"
L["ACHIEVEMENT_LABEL"] = "Achievement:"
L["ACHIEVEMENT_CATEGORY"] = "Achievement Category:"
L["CATEGORY_LABEL"] = "Category:"
L["LEARNED_FROM"] = "Learned From:"
L["DROP_LABEL"] = "Drop:"
L["TREASURE_LABEL"] = "Treasure:"
L["REQUIRES_LABEL"] = "Requires:"
L["PROMOTION_EVENT"] = "Promotion Event:"
L["PROMO_ENDED"] = "(Ended - Obtainable below)"
L["PROMO_COMING_SOON"] = "(Coming Soon)"
L["PROMO_ACTIVE_NOW"] = "(Active Now)"
L["MISSING_3D_DATA"] = "* 3D data files are missing from this game patch. Click the button below to view via the official Catalogue.*"
L["OPEN_TALEBOUND_SHOP"] = "Open Talebound Shop Manually"
L["OPEN_SHOP_MANUALLY"] = "Open Shop Manually"
L["NAVIGATE_VENDOR"] = "Navigate (%s)"
L["OPEN_ENCOUNTER_JOURNAL"] = "Open Encounter Journal"
L["PIN_LOCATIONS"] = "Pin Locations"
L["SHOW_LOCATION"] = "Show Location"
L["OPEN_MAP"] = "Open Map"
L["OPEN_SOURCE"] = "Open Source"
L["OPEN_SOURCE_JOURNAL"] = "Open Source Journal"
L["PIN_SOURCE_LOCATIONS"] = "Pin Source Locations"
L["OPEN_SOURCE_MAP"] = "Open Source Map"
L["LOCATION_VARIES"] = "Location Varies"
L["QUEST_ID_LABEL"] = "Quest ID:"
L["BOSS_ENCOUNTER_LABEL"] = "Boss Encounter:"
L["VENDOR_FALLBACK"] = "Vendor"

--------------------------------------------------------------------------------
-- Phase 2, table 1: source labels + Gallery filter sections (2026-11-10)
--------------------------------------------------------------------------------
L["SOURCE_ALL"] = "All Decor"
L["ALL"] = "All"
L["SOURCE_VENDOR"] = "Vendor"
L["SOURCE_QUEST"] = "Quest"
L["SOURCE_ACHIEVEMENT"] = "Achievement"
L["SOURCE_DROP"] = "Drop"
L["SOURCE_PROMO"] = "Promo"
L["SOURCE_HOLIDAY"] = "Holiday Decor"
L["SOURCE_BREWFEST"] = "Brewfest"
L["SOURCE_HALLOWEEN"] = "Hallow's End"
L["SOURCE_WINTERVEIL"] = "Winter Veil"
-- DVD_TIMEWALKING_SOURCES_V1
L["SOURCE_TIMEWALKING"] = "Timewalking"
L["SOURCE_CLASSIC"] = "Classic"
L["SOURCE_BURNINGCRUSADE"] = "The Burning Crusade"
L["SOURCE_WRATH"] = "Wrath of the Lich King"
L["SOURCE_CATACLYSM"] = "Cataclysm"
L["SOURCE_MISTS"] = "Mists of Pandaria"
L["SOURCE_WARLORDS"] = "Warlords of Draenor"
L["SOURCE_LEGION"] = "Legion"
L["SOURCE_BATTLEFORAZEROTH"] = "Battle for Azeroth"
L["SOURCE_SHADOWLANDS"] = "Shadowlands"
L["SOURCE_DRAGONFLIGHT"] = "Dragonflight"
L["SOURCE_TALEBOUND"] = "Talebound Shop"
L["SOURCE_BLOSSOMSHOP"] = "Spring Blossom Pack"
L["SOURCE_GRIMTIDESHOP"] = "Grimtide Decor Pack"
L["SOURCE_LUSHSHOP"] = "Lush Garden Pack"
L["SOURCE_CATALOG"] = "Housing Catalog"
L["SOURCE_UNRELEASED"] = "Unreleased"
L["SOURCE_COLLAB"] = "Current Collabs"
L["SOURCE_EXPIREDCOLLAB"] = "Expired Collabs"
L["SOURCE_EXPIREDDECOR"] = "Expired Shop Decor"
L["SOURCE_PATCH125"] = "Patch 12.1.5"
L["SOURCE_PATCH127"] = "Patch 12.1.7"
L["SOURCE_PREPURCHASE"] = "Pre Purchase"
L["SOURCE_DIABLO2"] = "Diablo 2 DLC"
L["SOURCE_REXXAR"] = "Rexxar Wild Pack"
L["SOURCE_DIABLO4"] = "Diablo 4 Pre Purchase"
L["SOURCE_MIDNIGHT"] = "Midnight Pre Purchase"
L["SOURCE_FOREVER"] = "Warcraft Forever"
L["SOURCE_PASTCHARITY"] = "The Roofus Pack"
L["SOURCE_DND"] = "DND"
L["SOURCE_OTHER"] = "Other"
L["FILTER_MY_COLLECTION"] = "My Collection"
L["FILTER_SOURCE"] = "Source"
L["FILTER_PROFESSION"] = "Profession"
L["FILTER_EXPANSION_PREPURCHASE"] = "Expansion Pre-Purchase"
L["FILTER_PROMOS"] = "Promos"
L["FILTER_SHOP_DECOR"] = "Shop Decor"
L["FILTER_SPECIAL_GAMEMODE"] = "Special Gamemode Decor"
L["FILTER_UPCOMING_PATCH"] = "Upcoming Patch"
L["FILTER_CATEGORIES"] = "Categories"

--------------------------------------------------------------------------------
-- CurseForge Localization (volunteers translate on the website)
-- This tag tells CurseForge to pick up every L["KEY"] above as a phrase
-- translators can work on. On your next upload, CurseForge injects the
-- translations back into the files. It is a Lua comment in game, so it
-- does nothing when the addon runs.
--@localization(locale="enUS", format="lua_additive_table", handle-unlocalized="english")@
