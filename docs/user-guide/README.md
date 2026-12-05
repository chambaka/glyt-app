# GoLyt Officer App User Guide

Combined KIA + ZNZ field guide for the Flutter officer app (BRD V3).

Covers desk walk-in quotes, intake top-up for extra bags / overweight ($4/kg excess), Finance shipment handoff, ZNZ receive/storage, and DRIVER assign with geofenced hotel POD.

## Deliverables

- `GoLyt-Officer-App-User-Guide.pdf` — branded PDF (primary)
- `golyt-app-user-guide.html` — source HTML used to print the PDF
- `golyt-kia-officer-user-guide.html` — optional KIA-only appendix
- `golyt-znz-officer-user-guide.html` — optional ZNZ-only appendix
- `logo.png` — cover logo
- `screenshots/app/` — captured UI screenshots

## Regenerate PDF

```bash
cd docs/user-guide
google-chrome --headless --no-sandbox --disable-gpu --no-pdf-header-footer \
  --print-to-pdf=GoLyt-Officer-App-User-Guide.pdf \
  "file://$PWD/golyt-app-user-guide.html"
```
