# Trace HUD

**Approved visual design · Dead Signal · Component 01**

![Trace at 70 of 100 with a striped forecast to 78](trace.png)

## Reading the meter

Place a pixel crosshair, TRACE and the current value over a thin continuous meter in square brackets. Use Chakra Petch SemiBold at display resolution. Emphasize the current value in white and set /100 smaller in pale slate. Keep the glow local to the fill.

Solid red shows accumulated Trace. Diagonal stripes extend it to the projected value for the selected Run. Keep the numeric readout at the current value. Omit forecast text. With no preview, hide the stripes.

At 70 with a projected gain of 8, fill 70% solid, stripe the next 8% and leave 22% empty. Use these proportions when implementing the illustrated reference.

## ENDESGA 32

| Element | Color |
| --- | --- |
| Background | #181425 |
| Crosshair and solid fill | #E43B44 |
| Forecast stripes | #F6757A |
| Under stripes | #A22633 |
| Critical accent | #FF0044 |
| Empty track | #3A4466 |
| Label, value and brackets | #FFFFFF |
| Maximum | #C0CBDC |

## Feedback

- Below 75, keep the red steady.
- When current or projected Trace reaches 75, increase the glow and pulse gently.
- When the forecast reaches 100, intensify the stripes and flash the brackets. Keep the existing confirmation before committing a lethal action.

Use the [gameplay forecast](../../src/ui/screens/gameplay_screen.gd) and [Trace rules](../../src/core/rules/rig_rules.gd) for values. Cap the displayed endpoint at 100. This reference covers the Trace component only. The PNG illustrates the typography and colors. Use the specified font and palette for implementation.
