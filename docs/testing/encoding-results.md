# Encoding results (M1)

| | |
|---|---|
| **Status** | Evidence for review. The owner accepted the recommendation on 2026-12-28: [ADR-0012](../adr/0012-value-encoding-in-triggers.md), decision D-17. |
| **Date** | 2026-12-24 |
| **Plan** | [Milestone M1](../plans/milestone-m1.md), experiment E5 |
| **Raw results** | [`experiments/m1-device-probe/results/e5/`](../../experiments/m1-device-probe/results/e5/) (runs, jobs and SHA-256 in [`PROVENANCE.md`](../../experiments/m1-device-probe/results/e5/PROVENANCE.md)) |
| **Code** | [`suite_encoding.dart`](../../experiments/m1-device-probe/lib/src/suite_encoding.dart) |

Environments: Android API 24, 28, 30, 33, 34, 35 and 36 `google_apis`
x86_64 emulators (SQLite 3.9.2 to 3.44.3), iOS 18.5 and 26.5 simulators on
Apple silicon (SQLite 3.43.2 and 3.51.0), and the Linux host through
`sqflite_common_ffi` (SQLite 3.55.0); Flutter 3.50.4 and `sqflite` 2.4.8
in GitHub Actions. Columns "API 24 to 33" hold for each of API 24, 28, 30
and 33.

The question is which encoding should capture triggers use for keys and row
images ([ADR-0012](../adr/0012-value-encoding-in-triggers.md))?
Decoders are experiment code with unit tests
([`codecs.dart`](../../experiments/m1-device-probe/lib/src/codecs.dart)).

## 1. Probes

| Probe | What it measures |
|---|---|
| V01 | Each value of a 37-value corpus (every storage class; int64 limits; `-0.0`; subnormals; infinities; JSON special characters; Bengali text and emoji; NUL in text; 64 KiB TEXT and BLOB) through `quote()`, typed JSON, untyped JSON and `printf('%!.17g')` |
| V02 | 2,000 pseudo-random finite doubles from random bit patterns, through the same encodings |
| V03 | Bytes per event and write time of row images: `quote()`, `json_object`, `json_array`, a native shadow row, a typed row per column |
| V04 | The real pipeline: the application writes the corpus and 2,000 random doubles; triggers record each encoding; each image is compared with what the application reads back |

## 2. Results

**REAL values out of 2,000 random doubles that decode exactly (V02):**

| Encoding | API 24 to 33 | API 34 | API 35, 36 | iOS 18.5 | iOS 26.5 | Linux |
|---|---|---|---|---|---|---|
| `quote()` text | 2,000 | 1,999 | 2,000 | 1,575 | 1,575 | 2,000 |
| typed JSON | not available | 122 | 122 | 122 | 122 | 2,000 |
| `printf('%!.17g')` | 1,995 | 1,995 | 2,000 | 1,601 | 1,601 | 2,000 |

**Through capture triggers, out of 2,037 values written (V04):**

| Image | API 24 to 33 | API 34 | API 35, 36 | iOS 18.5 | iOS 26.5 | Linux |
|---|---|---|---|---|---|---|
| `quote()` text | 2,035 | 2,035 | 2,035 | 1,612 | 1,612 | 2,035 |
| typed JSON | not available | 155 | 157 | 157 | 157 | 2,036 |
| native shadow row | **2,037** | **2,037** | **2,037** | **2,037** | **2,037** | **2,037** |

The two values `quote()` misses everywhere are `-0.0` (printed as `0.0`)
and TEXT with an embedded NUL (cut at the NUL). On iOS, `sqflite` itself
already returns the NUL-containing text cut short to the application (V01).

## 3. Answer

**No text encoding is exact on every target; native values are.**
JSON is missing on Android API 24 to 33 and prints REAL values with 15
significant digits up to at least SQLite 3.51. `quote()` text is exact on
Android emulators and the Linux host but not on the iOS simulators, where
SQLite's own REAL-to-text conversion loses precision. A typeless shadow
row copies the value itself and was exact on every environment. Size and
time are compared in [ADR-0012](../adr/0012-value-encoding-in-triggers.md),
which records the decision (D-17, accepted 2026-12-28).

## 4. Gaps

- Physical ARM Android devices were not measured. The emulators are
  x86_64; SQLite's REAL-to-text conversion may behave differently on ARM,
  as the iOS results show for Apple silicon.
- V03 write times come from debug builds on the devices and vary more
  between runs than between candidates; the benchmark experiment E6
  compares cost properly.
