# Movement Test Area Implementation Plan

> **For agentic workers:** execute natively with superpowers:executing-plans.

**Goal:** A grey test area where every move works and chains together.

**Architecture:** Pure velocity maths lives in `Motion` and is unit tested. `Controller` is a
client-side state machine that casts against the world and drives the root part's velocity.
A build module generates the map in Edit mode.

**Tech Stack:** Luau, Input Action System, Roblox Studio over MCP, Python for the sync server.

**Spec:** docs/superpowers/specs/2026-12-17-lorn-descent-design.md

## Global Constraints
- Every action has keyboard/mouse, gamepad and touch bindings.
- All tunable numbers live in `Movement/Config`.
- `src/` is the source of truth; Studio is synced from it.

## Review Focus
- Grappled part is destroyed: the rope detaches with no error.
- Standing up under a low ceiling: stay crouched until there is room.
- Character reset while grappling: a clean new controller, no leftover rope.
- Low frame rate (dt spike): no tunnelling or huge velocity; dt is clamped.
- Releasing grapple before the hook lands: the shot is cancelled.

## Tasks
- [x] **1. Sync tool.** `tools/serve.py` serves `src/` as JSON on 127.0.0.1; `tools/sync.luau` writes it to Studio.
- [x] **2. `Motion` (test first).** `Cases/Motion_Test.luau`, then:
  `ground(v, wishDir, wishSpeed, dt)`, `air(v, wishDir, dt)`, `slide(v, groundNormal, dt)`,
  `rope(pos, v, anchor, length, reelRate, dt) -> (v, length, correction, taut)`,
  `wallRun(v, normal, dt)`, `wallJump(v, normal)`, `fallDamage(impactSpeed)`, `stamina(value, mode, dt)`.
- [x] **3. `Controller`, `Inputs`, client script, HUD.** States: Ground, Air, Slide, WallRun, Climb, Mantle.
- [x] **4. `TestArea` map.** Hub, slide lane, wall-run gap, climb tower, grapple shaft, checkpoints.
- [x] **5. Playtest every move in Studio**, then commit and push.
