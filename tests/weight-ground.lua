-- Real IsoGridSquare and IsoWorldInventoryObject, created in the private Java fixture.
require = function() end
ISUpgradeWeapon = {}
ISRemoveWeaponUpgrade = {}
ISTransferAction = {}
ISInventoryTransferAction = {}
local C=CodexPetGunWeightKits
local weapon=instanceItem("Base.SQArisRival9")
local light=instanceItem(C.LIGHT_TYPE)
local heavy=instanceItem(C.HEAVY_TYPE)
ISUpgradeWeapon.isValid=function() return true end
ISUpgradeWeapon.complete=function(self)
    self.weapon:attachWeaponPart(nil,self.part)
    return true
end
ISRemoveWeaponUpgrade.complete=function(self)
    self.weapon:detachWeaponPart(nil,self.weapon:getWeaponPart(self.partType))
    return true
end
ISInventoryTransferAction.isValid=function() return true end
ISInventoryTransferAction.transferItem=function(_,item) return item end
ISTransferAction.transferItem=function(_,_,item) return item end
C.InstallActionHooks()
local lightAction={weapon=weapon,part=light}
local heavyAction={weapon=weapon,part=heavy}
assert(ISUpgradeWeapon.isValid(lightAction) and not ISUpgradeWeapon.isValid(heavyAction))
assert(not ISUpgradeWeapon.complete(heavyAction))
assert(ISUpgradeWeapon.complete(lightAction))
assert(not ISUpgradeWeapon.complete(lightAction))
assert(ISRemoveWeaponUpgrade.complete({weapon=weapon,partType=C.KIT_SLOT}))
assert(not weapon:getWeaponPart(C.KIT_SLOT) and light:getWeightModifier()==0)
print("PASS client hooks use native attachment results and reject duplicate and ineligible actions")

local square=weightFloor(testFloorGun)
assert(instanceof(square:getWorldObjects():get(0),"IsoWorldInventoryObject"))
assert(square:getWorldObjects():get(0):getItem()==testFloorGun)
local initial=testFloorGun:getActualWeight()
triggerEvent("LoadGridsquare", square)
assert(math.abs(testFloorGun:getActualWeight()-testFloorWeight)<.001,
    "ground after LoadGridsquare was "..tostring(testFloorGun:getActualWeight())..
    ", expected "..tostring(testFloorWeight))
assert(testFloorGun:getWeaponPart("Misc"):getFullType()==CodexPetGunWeightKits.LIGHT_TYPE)
assert(testFloorGun:getWorldItem()==square:getWorldObjects():get(0))
local again=roundTripWeapon(testFloorGun)
local secondSquare=weightFloor(again)
triggerEvent("OnObjectAdded",secondSquare:getWorldObjects():get(0))
assert(math.abs(again:getActualWeight()-testFloorWeight)<.001)
print("PASS ground native WorldInventoryObject", initial, testFloorGun:getActualWeight(), again:getActualWeight())

local function legacyGun(withMisc)
    local subject = instanceItem("Base.SQArisRival9")
    local supplies = SQMFSCompat.prepareForRange(subject)
    local legacy = instanceItem(C.LEGACY_LIGHT_TYPE)
    subject:setWeaponPart("Sling", legacy)
    if withMisc then subject:attachWeaponPart(instanceItem(supplies.parts.Misc)) end
    local restored = roundTripWeapon(subject)
    local ground = weightFloor(restored)
    triggerEvent("LoadGridsquare", ground)
    return restored, legacy:getID(), supplies
end

local migrated, oldID=legacyGun(false)
assert(not migrated:getWeaponPart("Sling"))
assert(migrated:getWeaponPart("Misc"):getFullType()==C.LIGHT_TYPE)
assert(migrated:getWeaponPart("Misc"):getID()==oldID)
assert(math.abs(migrated:getActualWeight()-1.7)<.001)
local blocked, blockedID, supplies=legacyGun(true)
assert(blocked:getWeaponPart("Misc"):getFullType()==supplies.parts.Misc)
assert(blocked:getWeaponPart("Sling"):getFullType()==C.LEGACY_LIGHT_TYPE)
assert(blocked:getWeaponPart("Sling"):getID()==blockedID)
assert(blocked:getWeaponPart("Sling"):getWeightModifier()==-1.5)
print("PASS legacy dropped Sling-kit rehydrates by ID, migrates to empty Misc and retains an occupied Misc")

local backpack=instanceItem("Base.Bag_Schoolbag")
assert(instanceof(backpack,"InventoryContainer"))
backpack:setName("School Bag")
local inventory=backpack:getInventory()
local own=backpack:getUnequippedWeight()
local packed=roundTripWeapon(migrated)
C.ScanItem(packed)
inventory:AddItem(packed)
assert(math.abs(inventory:getContentsWeight()-packed:getUnequippedWeight())<.001)
assert(math.abs(backpack:getUnequippedWeight()-own-packed:getUnequippedWeight())<.001)
print("PASS native backpack and source item share adjusted weight")

