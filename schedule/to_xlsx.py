"""Turn the CSVs from build.py into one formatted workbook for import."""
import csv, os
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment

HERE = os.path.dirname(os.path.abspath(__file__))
CSV = os.path.join(HERE, "csv")

def load(name):
    with open(os.path.join(CSV, name)) as f:
        rows = list(csv.reader(f))
    return rows[0], rows[1:]

def num(v):
    return int(v) if v.isdigit() and len(v) <= 3 else v

ORDER = [10, 20, 30, 40, 50, 60, 70, 80, 98, 99]
def sort_devices(rows):
    return sorted(rows, key=lambda r: (ORDER.index(int(r[1])), [int(x) for x in r[3].split(".")]))

SHEETS = [
    # (title, csv, column widths, wrap columns, numeric columns)
    ("Westwick", "westwick.csv", [11, 6, 12, 13, 24, 36, 16, 18, 17, 13, 9, 60], [11], [1]),
    ("Poppycott", "poppycott.csv", [11, 6, 12, 13, 14, 32, 12, 18, 13, 10, 9, 50], [11], [1]),
    ("VLANs", "vlans.csv", [6, 12, 16, 16, 8, 11, 60], [6], [0]),
    ("Published services", "published.csv", [44, 9, 22, 15, 44, 8, 50], [0, 4, 6], []),
    ("Tunnels", "tunnels.csv", [22, 15, 20, 50], [3], []),
    ("Retired", "retired.csv", [34, 15, 18, 60], [3], []),
]

wb = Workbook()
wb.remove(wb.active)
fill = PatternFill("solid", fgColor="F3F3F3")
for title, name, widths, wrap, numeric in SHEETS:
    hdr, rows = load(name)
    if name in ("westwick.csv", "poppycott.csv"):
        rows = sort_devices(rows)
    ws = wb.create_sheet(title)
    ws.append(hdr)
    for r in rows:
        ws.append([num(v) if i in numeric else (v if v != "" else None) for i, v in enumerate(r)])
    for c in ws[1]:
        c.font = Font(bold=True); c.fill = fill
    for i, w in enumerate(widths):
        ws.column_dimensions[chr(65 + i)].width = w
    for row in ws.iter_rows(min_row=2):
        for i, c in enumerate(row):
            c.alignment = Alignment(wrap_text=i in wrap, vertical="top")
    ws.freeze_panes = "A2"

out = os.path.join(HERE, "ip-schedule.xlsx")
wb.save(out)
print(out, [ (ws.title, ws.max_row, ws.max_column) for ws in wb ])
