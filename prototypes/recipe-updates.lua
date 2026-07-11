function containsValue(array, value)
    if not value then
        return false
    end

    for _, v in ipairs(array) do
        if v == value then
            return true
        end
    end
    return false
end

function change_to_category(item)
    for _, recipe in pairs(data.raw["recipe"]) do
        if recipe.results then
            -- Ignore hidden or recycling recipes
            if recipe.hidden then
                goto continueRecipe
            end
            if recipe.categories then
                for _, category in pairs(recipe.categories) do
                    if string.find(category, "recycling") then
                        goto continueRecipe
                    end
                end
            end
                
            for _, result in pairs(recipe.results) do
                if result.name == item.name then
                    if not recipe.categories then
                        recipe.categories = {"crafting"}
                    end
                    if not containsValue(recipe.categories, "castra-forge") then
                        table.insert(recipe.categories, "castra-forge")
                    end
                    break
                end
            end
            ::continueRecipe::
        end
    end    
end

for _, item in pairs(data.raw["capsule"]) do
    -- Only include capsule actions with type "throw"
    if item.capsule_action and item.capsule_action.type == "throw" then
        change_to_category(item)
    end
end

for _, item in pairs(data.raw["ammo"]) do
    change_to_category(item)
end

for _, item in pairs(data.raw["gun"]) do
    change_to_category(item)
end

for _, item in pairs(data.raw["armor"]) do
    change_to_category(item)
end

local function get_prototype(base_type, name)
  for type_name in pairs(defines.prototypes[base_type]) do
    local prototypes = data.raw[type_name]
    if prototypes and prototypes[name] then
      return prototypes[name]
    end
  end
end

for _, item in pairs(data.raw["item"]) do
    -- Check item's place_result if it's a turret or a wall type
    if item.place_result then
        local entity = get_prototype("entity", item.place_result)
        if entity and entity.type and (entity.type == "wall" or string.find(entity.type, "turret") or entity.type == "gate") then
            change_to_category(item)
            goto continueItem
        end
    end

    -- Add any equipment to forge
    if item.place_as_equipment_result then
        change_to_category(item)
    end

    ::continueItem::
end

change_to_category(data.raw["item"]["military-science-pack"])

table.insert(data.raw.lab["lab"].inputs, "battlefield-science-pack")
table.insert(data.raw.lab["biolab"].inputs, "battlefield-science-pack")

-- Add lithium battery to railgun and railgun turret
table.insert(data.raw["recipe"]["railgun"].ingredients, { type="item", name="lithium-battery", amount=5 })
table.insert(data.raw["recipe"]["railgun-turret"].ingredients, { type="item", name="lithium-battery", amount=20 })

-- Add lithium battery to the promethium-science-pack recipe
table.insert(data.raw["recipe"]["promethium-science-pack"].ingredients, { type="item", name="lithium-battery", amount=1 })

-- Replace battery-mk3-equipment supercapacitor with lithium battery
for _, recipe in pairs(data.raw["recipe"]) do
    if recipe.name == "battery-mk3-equipment" then
        for _, ingredient in pairs(recipe.ingredients) do
            if ingredient.name == "supercapacitor" then
                ingredient.name = "lithium-battery"
            end
        end
    end
end

if mods["planet-muluna"] then
    -- Nerf electric-engine-unit-from-carbon time to x3 since it overshadows the normal lubricant recipe castra uses
    local recipe = data.raw["recipe"]["electric-engine-unit-from-carbon"]
    if recipe then
        recipe.energy_required = recipe.energy_required * 3
    end
end

if mods["modules-t4"] then
    -- Replace tungsten-carbide with millerite in the tier 4 speed module recipe if it exists
    local recipe = data.raw["recipe"]["speed-module-4"]
    if recipe then
        for _, ingredient in pairs(recipe.ingredients) do
            if ingredient.name == "tungsten-carbide" then
                ingredient.name = "millerite"
            end
        end
    end
end

local function get_surface_condition(recipe, condition_type)
    if recipe.surface_conditions then
        for _, condition in pairs(recipe.surface_conditions) do
            if condition.property == condition_type then
                return condition
            end
        end
    end
    -- If the condition doesn't exist, add it and return it
    local new_condition = { property = condition_type }
    table.insert(recipe.surface_conditions, new_condition)
    return new_condition
end

-- Limit rocket-fuel-sulfur recipe to >= 255 K if cerys is installed
if mods["Cerys-Moon-of-Fulgora"] then
    local recipe = data.raw["recipe"]["rocket-fuel-sulfur"]
    if recipe then
        if not recipe.surface_conditions then
            recipe.surface_conditions = {}
        end
        local temperature_condition = get_surface_condition(recipe, "temperature")
        if temperature_condition.min == nil or temperature_condition.min < 255 then
            temperature_condition.min = 255
        end
    end
end
