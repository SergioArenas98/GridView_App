# Flutter standings visual refinement

| Dark viewport | A · Soft Diagonal | B · Focal Glow |
| --- | --- | --- |
| Drivers with artwork | [Capture](softDiagonal/drivers-390x844-dark.png) | [Capture](focalGlow/drivers-390x844-dark.png) |
| Drivers without artwork | [Capture](softDiagonal/drivers-390x844-dark-no-art.png) | [Capture](focalGlow/drivers-390x844-dark-no-art.png) |
| Constructors with artwork | [Capture](softDiagonal/constructors-390x844-dark.png) | [Capture](focalGlow/constructors-390x844-dark.png) |
| Constructors without artwork | [Capture](softDiagonal/constructors-390x844-dark-no-art.png) | [Capture](focalGlow/constructors-390x844-dark-no-art.png) |

**Recommendation · Variant B.** The glow puts the strongest team color behind the portrait or car and lets it fall away toward the text and card corners. That separation holds when artwork is missing. Variant A makes the diagonal sweep more visible across the full card, especially in the no-art list. Focal Glow is the current worktree default, and the review harness can render either treatment.

**CTA and selector · Candidates for approval.** The tinted chevron stays legible over bright and muted team colors, and the whole card remains the details target. The recessed selector uses an inset, shaded steel-blue cut and a short selection marker. The option layout, keyboard behavior and touch targets carry through from Primer V2.

All eight captures use the real Flutter screen at 390 × 844 logical pixels with simulated Android insets. The review asserts matching featured and compact dimensions across both backgrounds and artwork states. The nine previous pilot PNGs matched their prior SHA-256 checksums.

```powershell
flutter test --no-pub tool/primer_review/capture_drivers_v1_test.dart tool/primer_review/capture_constructors_v1_test.dart
```
