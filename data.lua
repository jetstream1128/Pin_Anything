local pin_icon = "__pin-anything__/map-pin-plus.png"

data:extend({
  {
    type = "custom-input",
    name = "pin-anything-activate",
    key_sequence = "ALT + P",
    consuming = "game-only"
  },
  {
    type = "selection-tool",
    name = "pin-anything-tool",
    icon = pin_icon,
    icon_size = 64,
    flags = {"only-in-cursor", "not-stackable", "spawnable"},
    auto_recycle = false,
    hidden = true,
    subgroup = "spawnables",
    order = "z[pin-anything]",
    stack_size = 1,
    select = {
      border_color = {1, 0.25, 0.15},
      mode = {"any-entity"},
      cursor_box_type = "copy"
    },
    alt_select = {
      border_color = {1, 0.25, 0.15},
      mode = {"any-entity"},
      cursor_box_type = "copy"
    }
  },
  {
    type = "shortcut",
    name = "pin-anything-shortcut",
    order = "z[pin-anything]",
    action = "lua",
    associated_control_input = "pin-anything-activate",
    icon = pin_icon,
    icon_size = 64,
    small_icon = pin_icon,
    small_icon_size = 64
  }
})
