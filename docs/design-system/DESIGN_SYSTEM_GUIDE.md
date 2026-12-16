# Home Tutorly Design System Guide

Package: `packages/hometutorly_design_system`

## Brand Identity

- **Primary**: Raspberry Pink `#E30B5D` (`AppColors.primary`)
- **Secondary**: Blue `#1E64D8` (`AppColors.secondary`)
- **Supporting**: `#F48FB1` (`AppColors.supporting`)
- **Surface**: `#FFF0F5` (`AppColors.surface`)
- **Accent**: `#FFB300` (`AppColors.accent`)

## Typography

- Official primary font family: **Plus Jakarta Sans** (`Regular 400`, `Medium 500`, `SemiBold 600`, `Bold 700`, `ExtraBold 800`), bundled under `packages/hometutorly_design_system/assets/fonts/` and declared in `pubspec.yaml`.
- Complete Material 3 scale defined in `AppTypography`: `displayLarge/Medium/Small`, `headlineLarge/Medium/Small`, `titleLarge/Medium/Small`, `bodyLarge/Medium/Small`, and `labelLarge/Medium/Small`.

## Tokens

- `AppColors`, `AppSemanticColors`
- `AppTypography`
- `AppSpacing`, `AppRadius`, `AppElevation`, `AppDimensions`
- `AppShadows`, `AppBreakpoints`

## Reusable Components

- `PrimaryButton`, `SecondaryButton`
- `AppTextField`, `AppDropdown`
- `AppCard`
- `AppDialog`, `AppBottomSheet`
- `AppBadge`, `AppLoader`
- `AppEmptyState`, `AppErrorState`
- `ResponsiveContainer`
- `AppDataTable`

Both apps also expose `/design-system` to open `DesignSystemPlaygroundScreen`.
