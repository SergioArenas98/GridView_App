# Drivers Standings V1 Flutter pilot

- [Dark viewport with portraits](drivers-flutter-390x844-dark.png)
- [Dark full classification](drivers-flutter-full-scroll-dark.png)
- [Dark viewport with artwork unavailable](drivers-flutter-390x844-dark-no-art.png)

The 390 × 844dp viewport captures use the real Flutter screen and shell at 2× with simulated Android insets. The full classification uses a taller Flutter viewport at the same width. Its fictional standings fixture ties Hamilton and Alonso for third, so the same table shows all four review portraits, compact rows and an unranked entry.

The cards follow the Drivers V1 rank, team, name and points arrangement. The Flutter layout wraps the complete display name and contains the bust in a protected trailing slot, making portraits smaller and lower than in the concept. The provisional ranking rule puts both third-place entries in large cards, with the existing compact rows below them. Two full cards and part of the third fit in the 390 × 844dp viewport. The bottom bar uses Primer V2 styling. [Drivers V1 reference](../../concepts/drivers-v1/drivers-v1-390x844-dark.png)

The review harness loads portraits from the existing local files, including the temporary transparent Alonso derivative. It selects them by driver ID, constructor ID and season. The normal app uses team-color or neutral livery planes while production artwork is pending. Missing, pending and failed artwork preserve the card tier, dimensions and details action.

Formatting, scoped analysis and 102 targeted tests passed. The Light check covered a long name at 320dp and 200% text in Spanish. Both Constructors captures matched the prior PNGs byte for byte. Native Android chrome and TalkBack still need device validation.

Run from the worktree root.

```powershell
flutter test --no-pub tool/primer_review/capture_drivers_v1_test.dart
```
