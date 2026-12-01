# Standings card hierarchy

- [Drivers · 390 × 844 Dark](drivers-flutter-390x844-dark.png)
- [Constructors · 390 × 844 Dark](constructors-flutter-390x844-dark.png)
- [Drivers · full-scroll Dark](drivers-flutter-full-scroll-dark.png)
- [Drivers · 390 × 844 Dark without artwork](drivers-flutter-390x844-dark-no-art.png)

The first delivered entry keeps the featured composition in both tables. The rest use the same 92dp compact layout, which grows for longer copy or larger text. Portraits crop at the bottom of their dedicated trailing slot. Cars fit fully inside their slot. Missing artwork leaves the same livery planes, text and details action.

The Flutter test engine renders the real Standings screen and four-tab shell at 2× with simulated Android insets. The full-scroll image uses a taller viewport at the same 390dp width. The harnesses use the existing fictional fixtures, including the tie for third in Drivers, and load only the matching local review illustrations. Prior captures are in the [Drivers pilot](../drivers-v1/) and [Constructors pilot](../constructors-v1/).

Formatting, scoped Dart analysis and 101 focused tests passed. Checks covered delivered order, ties, artwork fallback, details navigation, scroll restoration and the 320dp Light layout at 200% text.

```powershell
flutter test --no-pub tool/primer_review/capture_drivers_v1_test.dart tool/primer_review/capture_constructors_v1_test.dart
```
