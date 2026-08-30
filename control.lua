local TOOL_NAME = "pin-anything-tool"
local SHORTCUT_NAME = "pin-anything-shortcut"
local INPUT_NAME = "pin-anything-activate"
local POSITION_PIN_ICON = "[virtual-signal=signal-map-marker]"

local function ensure_storage()
  storage.pin_anything = storage.pin_anything or {}
  storage.pin_anything.pending_translations = storage.pin_anything.pending_translations or {}
  return storage.pin_anything
end

local function clear_tool_from_cursor(player)
  local cursor = player.cursor_stack
  if cursor and cursor.valid_for_read and cursor.name == TOOL_NAME then
    player.clear_cursor()
  end
end

local function activate_tool(player)
  if not player then
    return
  end

  local cursor = player.cursor_stack
  if cursor and cursor.valid_for_read and cursor.name == TOOL_NAME then
    player.clear_cursor()
    return
  end

  if not player.clear_cursor() then
    player.print({"pin-anything-message.cursor-busy"})
    return
  end

  cursor = player.cursor_stack
  if not cursor or not cursor.set_stack({name = TOOL_NAME, count = 1}) then
    player.print({"pin-anything-message.tool-unavailable"})
  end
end

local function area_center(area)
  return {
    x = (area.left_top.x + area.right_bottom.x) / 2,
    y = (area.left_top.y + area.right_bottom.y) / 2
  }
end

local function selected_entity(player, event, position)
  local entity = player.selected
  if entity and entity.valid and entity.surface.index == event.surface.index then
    return entity
  end

  if event.entities and #event.entities > 0 then
    return event.surface.get_closest(position, event.entities)
  end

  return nil
end

local function entity_label_parts(entity)
  if entity.type == "entity-ghost" then
    return "[entity=" .. entity.ghost_name .. "]", entity.ghost_localised_name, entity.ghost_name
  end

  if entity.type == "tile-ghost" then
    return "[tile=" .. entity.ghost_name .. "]", entity.ghost_localised_name, entity.ghost_name
  end

  return "[entity=" .. entity.name .. "]", entity.localised_name, entity.name
end

local function surface_icon(surface)
  if surface.planet then
    return "[planet=" .. surface.planet.name .. "] "
  end

  return ""
end

local function queue_label_translation(player, pin, localised_name, prefix, suffix, fallback)
  local state = ensure_storage()
  local player_requests = state.pending_translations[player.index]
  if not player_requests then
    player_requests = {}
    state.pending_translations[player.index] = player_requests
  end

  local request_id = player.request_translation(localised_name)
  player_requests[request_id] = {
    pin_index = pin.index,
    prefix = prefix,
    suffix = suffix,
    fallback = fallback
  }
end

local function add_entity_pin(player, entity)
  local icon, localised_name, fallback = entity_label_parts(entity)
  local prefix = icon .. " "
  local pin = player.add_pin({
    entity = entity,
    label = prefix .. fallback,
    preview_distance = 16,
    always_visible = true
  })

  queue_label_translation(player, pin, localised_name, prefix, "", fallback)
end

local function format_coordinate(value)
  return string.format("%.1f", value)
end

local function add_position_pin(player, surface, position)
  local label = surface_icon(surface) .. POSITION_PIN_ICON .. " (" .. format_coordinate(position.x) .. ", " .. format_coordinate(position.y) .. ")"
  player.add_pin({
    surface = surface,
    position = position,
    label = label,
    preview_distance = 16,
    always_visible = true
  })
end

local function handle_selection(event)
  if event.item ~= TOOL_NAME then
    return
  end

  local player = game.get_player(event.player_index)
  if not player then
    return
  end

  local position = area_center(event.area)
  local entity = selected_entity(player, event, position)

  if entity and entity.valid then
    add_entity_pin(player, entity)
  else
    add_position_pin(player, event.surface, position)
  end

  clear_tool_from_cursor(player)
end

script.on_init(ensure_storage)
script.on_configuration_changed(ensure_storage)

script.on_event(INPUT_NAME, function(event)
  activate_tool(game.get_player(event.player_index))
end)

script.on_event(defines.events.on_lua_shortcut, function(event)
  if event.prototype_name == SHORTCUT_NAME then
    activate_tool(game.get_player(event.player_index))
  end
end)

script.on_event(defines.events.on_player_selected_area, handle_selection)
script.on_event(defines.events.on_player_alt_selected_area, handle_selection)

script.on_event(defines.events.on_string_translated, function(event)
  local state = ensure_storage()
  local player_requests = state.pending_translations[event.player_index]
  local pending = player_requests and player_requests[event.id]
  if not pending then
    return
  end

  player_requests[event.id] = nil
  if next(player_requests) == nil then
    state.pending_translations[event.player_index] = nil
  end

  local player = game.get_player(event.player_index)
  if not player then
    return
  end

  local translated_name = event.translated and event.result or pending.fallback
  for _, pin in pairs(player.get_pins()) do
    if pin.valid and pin.index == pending.pin_index then
      pin.label = pending.prefix .. translated_name .. pending.suffix
      return
    end
  end
end)

script.on_event(defines.events.on_player_removed, function(event)
  local state = ensure_storage()
  state.pending_translations[event.player_index] = nil
end)
