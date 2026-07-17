# Manuelles CSV-Testpaket

Alle Namen, Nummern und Kontodaten sind frei erfunden. Öffne die Dateien direkt in CSV Healer. Die Nummerierung folgt einem empfohlenen Testdurchlauf.

| Datei | Erwartung |
| --- | --- |
| `01_excel_de_utf8_bom.csv` | Semikolon, UTF-8 mit BOM, Kopfzeile, Dezimal-Komma in `Betrag` |
| `02_international_comma.csv` | Komma, UTF-8, Dezimal-Punkt in `Amount` |
| `03_bank_tab.csv` | Tab, UTF-8; Konto und Datum bleiben geschützt |
| `04_datev_windows1252.csv` | Semikolon, Windows-1252; Umlaute und Eurozeichen werden korrekt angezeigt |
| `05_shop_products.csv` | SKU, Artikelnummer, EAN und PLZ sind geschützt; nur `Preis` ist umwandelbar |
| `06_bank_transactions.csv` | IBAN und Datum sind geschützt; Semikolon im Verwendungszweck bleibt ein Feld |
| `07_quoted_special_fields.csv` | Semikolon, escaped Quotes und eingebetteter Zeilenumbruch werden korrekt geparst |
| `08_unclosed_quote.csv` | Warnung wegen nicht geschlossenem Anführungszeichen |
| `09_inconsistent_columns.csv` | Warnung wegen unterschiedlicher Spaltenzahlen |
| `10_empty_duplicate_headers.csv` | Warnungen wegen leerer und doppelter Überschrift |
| `11_without_header.csv` | Keine Kopfzeile erkannt; Umschalter kann manuell aktiviert werden |
| `12_large_650_rows.csv` | 650 Datenzeilen erkannt, aber nur die ersten 500 angezeigt |

## Empfohlener Exporttest

1. Wähle in Datei 01 zuerst „International“. Aktiviere danach unter „Geplante Anpassungen“ `Betrag` und prüfe die Vorschau `1234,50 → 1234.50`.
2. Wähle in Datei 02 zuerst „Excel Deutschland“. Aktiviere danach `Amount` und prüfe Semikolon, Dezimal-Komma und BOM im Export.
3. Wähle in Datei 05 „International“. Nur `Preis` wird zur Umwandlung angeboten; SKU, Artikelnummer, EAN und PLZ erscheinen nicht als auswählbare Zahlenformate.
4. Wähle beim Speichern testweise die Originaldatei. CSV Healer muss vor dem Überschreiben ausdrücklich nachfragen; brich den Dialog anschließend ab.

Die Dateien werden reproduzierbar mit `dart run tool/generate_manual_fixtures.dart` erzeugt.
