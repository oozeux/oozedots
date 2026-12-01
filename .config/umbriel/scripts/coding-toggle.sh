#!/usr/bin/env bash
state=$(umbriel config get layout.gap --json 2>/dev/null)
if printf '%s' "$state" | grep -q '"override": *true'; then
  umbriel config unset layout.gap
  umbriel config unset appearance.corner_radius
else
  umbriel config set layout.gap 0
  umbriel config set appearance.corner_radius 0
fi
