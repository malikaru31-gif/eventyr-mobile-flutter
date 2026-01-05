# Eventyr Performance App - Color System Implementation

## Overview
This document describes the research-backed color system implemented for the Eventyr Performance mobile app. The system follows WCAG AA accessibility standards and provides semantic tokens for consistent, maintainable UI.

## Color Palette

### Background & Surfaces (Layered Navy-Black)
- **background** (`#070A0F`): Deep blue-black background
- **surface1** (`#0E1420`): Card base
- **surface2** (`#121B2A`): Raised cards / bottom sheets
- **surface3** (`#162237`): Hover/pressed overlays or elevated elements
- **border** (`#223048`): Subtle separators
- **divider** (`rgba(242,245,250,0.08)`): Hairline dividers

### Text Colors
- **textPrimary** (`#F2F5FA`): Primary text (WCAG AA compliant on all surfaces)
- **textSecondary** (`#A8B3C7`): Secondary/muted text
- **textTertiary** (`#7E8AA3`): Tertiary/dim text
- **textInverse** (`#070A0F`): Text on bright buttons (teal/orange)

### Primary Brand Accent (Teal)
- **primary** (`#2DD4BF`): Primary teal accent
- **primaryPressed** (`#14B8A6`): Pressed state
- **primarySoft** (`rgba(45,212,191,0.12)`): Chips, highlights
- **primaryOutline** (`rgba(45,212,191,0.45)`): Strokes

### High-Salience Accent (Use Sparingly)
- **accent** (`#F97316`): Orange - reserved for LIVE, Start Session, Record, critical CTAs

### Semantic Colors
- **success** (`#22C55E`): Success states
- **warning** (`#F59E0B`): Warning states
- **danger** (`#EF4444`): Error/danger states
- **info** (`#38BDF8`): Info/navigation states

## Usage Guidelines

### Semantic Token Roles
Use these roles consistently:

- `AppColors.background` → App background
- `AppColors.surface1` → Card backgrounds
- `AppColors.surface2` → Elevated cards, bottom sheets
- `AppColors.surface3` → Hover/pressed states
- `AppColors.textPrimary` → Primary text
- `AppColors.textSecondary` → Secondary text
- `AppColors.textTertiary` → Tertiary text
- `AppColors.primary` → Primary buttons, selected states
- `AppColors.accent` → LIVE indicators, critical CTAs (use sparingly)

### Button Styles
- **Primary Button**: `AppColors.primary` background, `AppColors.textInverse` text
- **Secondary Button**: `AppColors.surface2` background, `AppColors.textPrimary` text
- **Outlined Button**: Transparent background, `AppColors.border` border, `AppColors.textPrimary` text
- **Disabled**: 40% opacity with maintained readability

### Component Specifications

#### Cards
- Border radius: `AppRadius.card` (18px)
- Border: 1px `AppColors.border`
- Background: `AppColors.surface1`
- Shadow: Soft (dark mode friendly)

#### KPI Tiles
- Background: `AppColors.surface2`
- Label: `AppColors.textTertiary`, small, uppercase
- Value: `AppColors.textPrimary`, larger
- Highlighted: Add `AppColors.primarySoft` background or `AppColors.primary` left border

#### Navigation
- Selected: `AppColors.primary`
- Unselected: `AppColors.textTertiary`
- Badge/LIVE: `AppColors.accent` + icon + label (not color-only)

## Accessibility

### Contrast Ratios (WCAG AA Compliant)
- Normal text: ≥ 4.5:1 contrast ratio
- Large text: ≥ 3:1 contrast ratio
- UI components: ≥ 3:1 contrast ratio

All color combinations in the theme meet these requirements.

### Non-Color Cues
- Selected states: Icon + thicker border + label weight
- Error states: Icon + red border + message text
- Success states: Check icon + green tint
- Never rely on color alone for meaning

## Domain-Specific Usage (Sailing)

- **Speed (knots)**: Use `AppColors.primary` (teal)
- **Heart rate**: Use `AppColors.danger` (red) with numeric label + icon
- **Wind/heading/course**: Use `AppColors.info` (blue-cyan) or softened `AppColors.primary`
- **LIVE session state**: `AppColors.accent` (orange) pill + dot icon + label
- **Selected athlete/focus**: `AppColors.primary` outline + slightly brighter surface

## Implementation Details

### Theme Structure
The color system is implemented in `lib/theme/app_theme.dart`:

1. **AppColors**: Static color constants with semantic names
2. **AppSpacing**: Spacing tokens (4px base unit)
3. **AppRadius**: Border radius tokens
4. **AppTheme**: ThemeData configuration with Material 3 support
5. **AppTextStyles**: Text style tokens

### Compatibility Layer
For backward compatibility, the old color names are aliased:
- `AppTheme.backgroundPrimary` → `AppColors.background`
- `AppTheme.surface` → `AppColors.surface1`
- `AppTheme.surfaceElevated` → `AppColors.surface2`
- `AppTheme.accentTeal` → `AppColors.primary`
- etc.

### Migration Path
Existing widgets using `AppTheme.*` will continue to work, but new code should use `AppColors.*` directly for clarity and consistency.

## Example Usage

```dart
// ✅ Good - Using semantic tokens
Container(
  color: AppColors.surface1,
  child: Text(
    'Hello',
    style: TextStyle(color: AppColors.textPrimary),
  ),
)

// ✅ Good - Using theme colors
Container(
  color: Theme.of(context).colorScheme.surface,
  child: Text(
    'Hello',
    style: Theme.of(context).textTheme.bodyLarge,
  ),
)

// ❌ Avoid - Hard-coded colors
Container(
  color: Color(0xFF0E1420),
  child: Text(
    'Hello',
    style: TextStyle(color: Color(0xFFF2F5FA)),
  ),
)
```

## Future Enhancements

### Light Mode
The theme structure supports light mode, which can be implemented later by:
1. Defining light mode color variants in `AppColors`
2. Creating `AppTheme.lightTheme` with light mode colors
3. Maintaining the same semantic token structure for easy switching

### Dynamic Theming
The system is designed to support dynamic theming (e.g., user-selected accent colors) by:
- Using semantic tokens throughout
- Keeping theme configuration centralized
- Leveraging Material 3's theming capabilities

