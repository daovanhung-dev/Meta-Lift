---
name: "Meta Lift Operations — Apple HIG Edition"
description: "Apple-inspired luxury light-mode mobile design system for Meta Lift elevator operations, pairing alabaster-and-white layered surfaces with obsidian and amber-gold brand authority."
---

## Overview

Meta Lift Operations is a unified mobile workspace for an elevator engineering and installation company, serving four distinct roles: Admin, Sale, Kỹ thuật (Field Technician), and Khách hàng (Homeowner). Guided by **Apple Human Interface Guidelines (HIG)**, the interface prioritizes clarity, deference, and depth: cool alabaster `#F5F5F7` canvases, crisp pure-white `#FFFFFF` grouped cards with hairline `#E5E5EA` dividers, generous breathing room, and **Obsidian & Amber Gold** (`#1D1D1F` & `#F5A623`) hero surfaces that convey architectural luxury ("Cùng bạn vươn tới tầm cao").

## Colors

The palette pairs Apple's cool neutral surface hierarchy (`#F5F5F7` canvas, `#FFFFFF` cards, `#1D1D1F` obsidian ink, `#6E6E73` secondary ink) with Meta Lift's signature **Amber Gold** (`#F5A623`) and **Obsidian** (`#1D1D1F`) brand authority. Interactive primary buttons use Obsidian (`#1D1D1F` with crisp white text) for timeless luxury contrast, while **Apple System Blue** (`#0066CC`) handles text links and secondary navigation cues.

```yaml
colors:
  brand-gold: "#F5A623"
  brand-obsidian: "#1D1D1F"
  success: "#15803D"
  on-success: "#FFFFFF"
  success-container: "#E8F8EE"
  on-success-container: "#0F5127"
  warning: "#A16207"
  on-warning: "#FFFFFF"
  warning-container: "#FEF7E6"
  on-warning-container: "#7A4E00"
  light:
    primary: "#1D1D1F"
    on-primary: "#FFFFFF"
    primary-container: "#3A3A3C"
    on-primary-container: "#FFFFFF"
    secondary: "#8A5A00"
    on-secondary: "#FFFFFF"
    secondary-container: "#FEF3C7"
    on-secondary-container: "#78350F"
    tertiary: "#0066CC"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#E8F2FF"
    on-tertiary-container: "#004080"
    error: "#D70015"
    on-error: "#FFFFFF"
    error-container: "#FFE5E7"
    on-error-container: "#8B000E"
    background: "#F5F5F7"
    on-background: "#1D1D1F"
    surface: "#F5F5F7"
    surface-dim: "#E5E5EA"
    surface-bright: "#FFFFFF"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F9F9FB"
    surface-container: "#E5E5EA"
    surface-container-high: "#D1D1D6"
    surface-container-highest: "#C7C7CC"
    on-surface: "#1D1D1F"
    surface-variant: "#E5E5EA"
    on-surface-variant: "#66666B"
    outline: "#6E6E73"
    outline-variant: "#E5E5EA"
    inverse-surface: "#1D1D1F"
    inverse-on-surface: "#F5F5F7"
    inverse-primary: "#F5A623"
    shadow: "#000000"
    scrim: "#000000"
  dark:
    primary: "#F5A623"
    on-primary: "#1D1D1F"
    primary-container: "#3A3A3C"
    on-primary-container: "#F5F5F7"
    secondary: "#FFD166"
    on-secondary: "#2C1D00"
    secondary-container: "#4A3200"
    on-secondary-container: "#FFE8B3"
    tertiary: "#4DA3FF"
    on-tertiary: "#002B59"
    tertiary-container: "#004080"
    on-tertiary-container: "#E8F2FF"
    error: "#FF6961"
    on-error: "#4A0005"
    error-container: "#8B000E"
    on-error-container: "#FFE5E7"
    background: "#000000"
    on-background: "#F5F5F7"
    surface: "#1C1C1E"
    surface-dim: "#121214"
    surface-bright: "#2C2C2E"
    surface-container-lowest: "#1C1C1E"
    surface-container-low: "#242426"
    surface-container: "#2C2C2E"
    surface-container-high: "#3A3A3C"
    surface-container-highest: "#48484A"
    on-surface: "#F5F5F7"
    surface-variant: "#3A3A3C"
    on-surface-variant: "#AEAEB2"
    outline: "#8E8E93"
    outline-variant: "#38383A"
    inverse-surface: "#F5F5F7"
    inverse-on-surface: "#1D1D1F"
    inverse-primary: "#1D1D1F"
    shadow: "#000000"
    scrim: "#000000"
```

## Typography

**Plus Jakarta Sans** delivers SF Pro Display-inspired geometric poise for iOS-style Large Titles (`display-lg-mobile`) and metric readouts with full Vietnamese diacritic support. **Inter** provides crisp, neutral legibility for body text, grouped list rows, and labels. **JetBrains Mono** renders project IDs, timestamps, and GPS readouts with tabular precision.

```yaml
typography:
  display-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 40px
    fontWeight: 800
    lineHeight: 46px
    letterSpacing: -0.8px
  display-lg-mobile:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.5px
  headline-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 34px
    fontWeight: 700
    lineHeight: 40px
    letterSpacing: -0.5px
  headline-lg-mobile:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 22px
    fontWeight: 700
    lineHeight: 28px
    letterSpacing: -0.3px
  headline-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 18px
    fontWeight: 700
    lineHeight: 24px
    letterSpacing: -0.2px
  title-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: -0.1px
  title-md:
    fontFamily: "Inter"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: -0.1px
  body-lg:
    fontFamily: "Inter"
    fontSize: 15px
    fontWeight: 400
    lineHeight: 22px
    letterSpacing: 0px
  body-md:
    fontFamily: "Inter"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Inter"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: -0.1px
  label-md:
    fontFamily: "Inter"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0px
  label-sm:
    fontFamily: "Inter"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 14px
    letterSpacing: 0px
  mono-md:
    fontFamily: "JetBrains Mono"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

Mobile screens target `390px` viewport width with `20px` (`page-margin`) horizontal margins for an airy, uncrowded Apple editorial feel, paired with a `4px` base grid (`4px`, `8px`, `12px`, `16px`, `24px`, `32px`). Each dashboard opens with an iOS-style **Large Title** header (`display-lg-mobile`) paired with a compact user avatar/notification action, followed by one dominant Obsidian hero card (`bg-brand-obsidian`), clean 2-column KPI tiles, and hairline-divided grouped inset cards (`bg-light-surface-container-lowest`).

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 32px
  page-margin: 20px
```

## Elevation & Depth

Hierarchy follows **Apple Layered Surfaces + Hairline Outlines**: pure white cards (`#FFFFFF`) rest on the cool alabaster canvas (`#F5F5F7`) with subtle ambient elevation (`shadow-sm`) and ultra-fine `1px` `#E5E5EA` hairline borders. Grouped list items sit inside a single rounded white container separated by `1px` horizontal hairlines rather than stacking separate boxed cards. High-emphasis hero cards (AI Assistant, Customer Project Progress) use `bg-brand-obsidian` (`#1D1D1F`) with `text-brand-gold` (`#F5A623`) accents.

## Shapes

Generous, Apple-inspired continuous corners: primary buttons use `full` (`9999px`) pill geometry or `14px` (`md`) squircle buttons, inputs use `14px` (`md`), cards and grouped inset containers use `20px` (`lg`), and hero banners use `28px` (`xl`).

```yaml
rounded:
  sm: 8px
  DEFAULT: 12px
  md: 14px
  lg: 20px
  xl: 28px
  full: 9999px
```

## Motion & Micro-interaction

Motion is fluid, spring-inspired, and restrained. Taps and segmented control transitions land in `140ms`, while sheets and panels decelerate smoothly over `240ms`. Nothing loops or bounces purely for decoration, and `prefers-reduced-motion` is respected.

```yaml
motion:
  state-change:
    duration: 140ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 240ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 160ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

Copy is written in clear, natural **Vietnamese**—direct, respectful, and calm. Use sentence case for headings, card titles, and buttons. Keep domain terms consistent across all four roles: "Dự án", "Công trình", "Hố pit", "Điểm gác máy (OH)", "Khảo sát", "Lắp đặt", "Bảo trì". Action buttons name the exact outcome (e.g., "Đăng nhập", "Check-in GPS", "Gọi kỹ thuật", "Xem chỉ thị AI"). Metrics, phone numbers, and dates (`dd/MM/yyyy`) use tabular numerals.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
- **Tabs** → `@components/tabs.html` — `tabs-horizontal`, `tabs-with-icon`
