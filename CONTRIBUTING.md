# Contributing

Thank you for your interest in CSV Healer. Issue reports, reproducible anonymized CSV fixtures, accessibility feedback, and security reports are welcome.

Code contributions are not accepted yet. The project may later be offered under commercial terms, so a contributor agreement and a clear rights process must be established first. Please do not submit pull requests containing code until that process is documented.

Never attach customer data, bank exports, credentials, or identifying file contents. Reduce CSV examples to the smallest synthetic reproduction.

For permitted local development, run:

```sh
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
(cd packages/csv_healer_core && dart test)
```
