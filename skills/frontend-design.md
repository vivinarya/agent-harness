---
name: frontend-design
description: 2b. Designer workflow in Orca using agy (Claude Sonnet 5.5 for UI authoring, Gemini 4 Carbon for visual audits) and skills/external/mengto-design.
---

# Frontend Design (`2b. Designer`)

UI/UX authoring and visual audit workflow running inside Orca via `agy` and `skills/external/mengto-design` (`MengTo/Skills`).

## 1. Model Split Inside Orca (`agy`)

1. **Authoring:** Run `agy` on **Claude Sonnet 5.5** to design layouts, components, tokens, animations, and responsive CSS/React code.
2. **Visual Audit:** Switch `agy` via `/model` to **Gemini 4 Carbon** to audit contrast, hierarchy, spacing, responsive breakpoints, and anti-slop compliance before `4. Merge Gate`.

## 2. Selective Loading from `skills/external/mengto-design`

`skills/external/mengto-design` contains 150+ granular skills. Load only 1-2 relevant modules per task to keep context lean:
- **Baseline Anti-Slop:** `no-ai-design-slop` and `audit-ai-design-slop`.
- **UI & Conversion:** Glass dark mode systems, landing/pricing conversion layouts, `html-to-interaction-prompts`, `video-to-super-prompt`.
- **Motion & 3D WebGL:** Scroll-triggered sequences, masked/staggered reveals, and Three.js/shader patterns when building interactive 3D scenes.

## 3. Designer Audit Checklist

- [ ] Intentional typography, spacing scale, and color tokens (no generic AI boilerplate gradients or default card grids).
- [ ] Accessible contrast ratios and keyboard focus states across interactive elements.
- [ ] Clean responsive behavior across mobile and desktop viewports.
- [ ] No unrequested external assets or paid third-party design APIs.
