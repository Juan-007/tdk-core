##########################################################################
# If not stated otherwise in this file or this component's Licenses.txt
# file the following copyright and licenses apply:
#
# Copyright 2026 RDK Management
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
# http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#########################################################################
#!/usr/bin/env python3
"""Convert firebolt-native streamed test output into a per-module XLSX report."""

import argparse
from collections import defaultdict
from pathlib import Path
import re
import sys

try:
    from openpyxl import Workbook
    from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
except ImportError:
    print(
        "openpyxl is required. Install it with "
        "`python3 -m pip install -r scripts/requirements-report.txt`.",
        file=sys.stderr,
    )
    raise SystemExit(2)


ANSI_RE = re.compile(
    r"\x1B(?:\[[0-?]*[ -/]*[@-~]|\][^\x07]*(?:\x07|\x1B\\))"
)
TEST_ROW_RE = re.compile(
    r"^\s*\[\s*\d+\s*/\s*\d+\]\s+\[(?P<status>PASS|FAIL|SKIP)\]\s+"
    r"(?P<api>\S+)(?:\s+\(event\))?\s{2,}"
)
SUITE_RE = re.compile(r"✓\s*Suite\s+(?P<module>.+?)\s*[│]?\s*$")
TREE_RE = re.compile(r"^\s*[├└]")

STATUS_NAMES = {
    "PASS": "SUCCESS",
    "FAIL": "FAILURE",
    "SKIP": "N/A",
}


def clean_line(line):
    return ANSI_RE.sub("", line).replace("\r", "")


def is_rule(line):
    text = line.strip()
    return len(text) >= 8 and all(char in "─━-_" for char in text)


def parse_log(text, default_module=None):
    """Return {module: [(api, status, check-log), ...]} from captured output."""
    modules = defaultdict(list)
    module = default_module or "Unknown"
    current = None

    def finish_test():
        nonlocal current
        if current is not None:
            modules[current["module"]].append(
                (current["api"], STATUS_NAMES[current["status"]],
                 "\n".join(current["details"]))
            )
            current = None

    for raw_line in text.splitlines():
        line = clean_line(raw_line)

        suite = SUITE_RE.search(line)
        if suite:
            finish_test()
            module = suite.group("module").strip()
            continue

        row = TEST_ROW_RE.match(line)
        if row:
            finish_test()
            current = {
                "module": module,
                "api": row.group("api"),
                "status": row.group("status"),
                "details": [],
            }
            continue

        if current is None:
            continue
        if is_rule(line):
            finish_test()
        elif TREE_RE.match(line):
            # Drop the tree glyph (├ / └) so lines start at the [STATUS] tag.
            current["details"].append(line.strip().lstrip("├└").strip())

    finish_test()
    return dict(modules)


ILLEGAL_XML_CHARS_RE = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]")
# Excel's hard per-cell limit is 32,767 characters; longer text corrupts the file.
EXCEL_CELL_CHAR_LIMIT = 32767
TRUNCATION_NOTE = "\n\n... [TRUNCATED - exceeded Excel's 32,767 char/cell limit] ...\n\n"


def strip_unstorable(text):
    """Remove ANSI codes and control characters Excel cannot store."""
    return ILLEGAL_XML_CHARS_RE.sub("", ANSI_RE.sub("", text or ""))


def clip_to_excel_limit(text):
    """Keep the head and tail of an over-long cell so the file still opens."""
    if len(text) <= EXCEL_CELL_CHAR_LIMIT:
        return text
    budget = EXCEL_CELL_CHAR_LIMIT - len(TRUNCATION_NOTE)
    head = budget * 2 // 3
    return text[:head] + TRUNCATION_NOTE + text[-(budget - head):]


def safe_excel_text(value):
    text = str(value)
    if text.startswith(("=", "+", "-", "@")):
        return "'" + text
    return text


def make_sheet_name(module, used_names):
    name = re.sub(r"[\[\]:*?/\\]", "_", module).strip("'") or "Unknown"
    name = name[:31]
    candidate = name
    index = 2
    while candidate.casefold() in used_names:
        suffix = f"_{index}"
        candidate = name[: 31 - len(suffix)] + suffix
        index += 1
    used_names.add(candidate.casefold())
    return candidate


def write_workbook(modules, output_path, version=None, device_ip=None, execution_time=None):
    if not modules:
        raise ValueError("No API result rows were found in the log.")

    workbook = Workbook()
    summary = workbook.active
    summary.title = "Summary"
    used_names = {"summary"}
    header_fill = PatternFill("solid", fgColor="1F4E78")
    header_font = Font(bold=True, color="FFFFFF")
    status_fills = {
        "SUCCESS": PatternFill("solid", fgColor="E2F0D9"),
        "FAILURE": PatternFill("solid", fgColor="FCE4D6"),
        "N/A": PatternFill("solid", fgColor="FFF2CC"),
    }

    def style_header(sheet, row=1):
        for cell in sheet[row]:
            if cell.value is not None:
                cell.font = header_font
                cell.fill = header_fill

    # Info box (A2:G5): version, pass %, device IP and execution time.
    side = Side(style="thin")
    box_fill = PatternFill("solid", fgColor="DDEBF7")
    image_name = ""
    for line in (version or "").splitlines():
        line = strip_unstorable(line).strip()
        if line.lower().startswith("imagename"):
            image_name = line.split(":", 1)[-1].split("=", 1)[-1].strip()
            break
    if not image_name:
        image_name = next(
            (strip_unstorable(l).strip() for l in (version or "").splitlines() if l.strip()),
            "unknown",
        )
    info_rows = [
        ("Version", safe_excel_text(image_name)),
        ("Pass %", None),
        ("Device IP", safe_excel_text(device_ip or "unknown")),
        ("Execution Time", safe_excel_text(execution_time or "unknown")),
    ]
    for offset, (label, value) in enumerate(info_rows):
        row = 2 + offset
        summary[f"A{row}"] = label
        summary[f"A{row}"].font = header_font
        summary[f"A{row}"].fill = header_fill
        summary[f"A{row}"].border = Border(top=side, bottom=side, left=side, right=side)
        summary[f"B{row}"] = value
        summary.merge_cells(f"B{row}:G{row}")
        for column in "BCDEFG":
            summary[f"{column}{row}"].fill = box_fill
            summary[f"{column}{row}"].border = Border(
                top=side, bottom=side,
                left=side if column == "B" else None,
                right=side if column == "G" else None,
            )
        summary[f"B{row}"].alignment = Alignment(horizontal="left")

    header_row = 7
    for column, title in zip(
        "BCDEFGH",
        ["S.No.", "Module", "Total", "SUCCESS", "FAILURE", "N/A", "RDK Issue"],
    ):
        summary[f"{column}{header_row}"] = title
    style_header(summary, header_row)
    first_row = header_row + 1

    for index, (module, rows) in enumerate(modules.items(), start=1):
        sheet_name = make_sheet_name(module, used_names)
        sheet = workbook.create_sheet(sheet_name)
        sheet.append(["S.No.", "API", "Status", "Log Data", "Jira", "Issue Type", "Remarks"])
        style_header(sheet)
        for number, (api, status, log_data) in enumerate(rows, start=1):
            log_data = clip_to_excel_limit(strip_unstorable(log_data))
            sheet.append([number, safe_excel_text(api), status, safe_excel_text(log_data)])
            row_number = sheet.max_row
            sheet.cell(row_number, 3).fill = status_fills[status]
            # Wrap + fixed one-line height clips the cell at its border instead
            # of overflowing into the empty Jira/Issue Type columns.
            sheet.cell(row_number, 4).alignment = Alignment(vertical="top", wrap_text=True)
            sheet.row_dimensions[row_number].height = 15

        sheet.freeze_panes = "A2"
        sheet.auto_filter.ref = sheet.dimensions
        for column, width in zip("ABCDEFG", (8, 32, 14, 60, 16, 16, 40)):
            sheet.column_dimensions[column].width = width
        # A thin blocker column after Remarks stops viewers that ignore the
        # no-wrap setting from spilling text into the empty space to the right.
        sheet.column_dimensions["H"].width = 3
        for row_number in range(2, sheet.max_row + 1):
            sheet.cell(row_number, 8, " ")

        ref = "'" + sheet_name.replace("'", "''") + "'!"
        row = summary.max_row + 1
        summary.append([
            None,
            index,
            module,
            f"=SUM(E{row}:G{row})",
            f'=COUNTIF({ref}C:C,"SUCCESS")',
            f'=COUNTIF({ref}C:C,"FAILURE")',
            f'=COUNTIF({ref}C:C,"N/A")',
            f'=COUNTIF({ref}F:F,"RDK Issue")',
        ])
        for column in "BCDEFGH":
            summary[f"{column}{row}"].border = Border(
                left=side if column == "B" else None,
                right=side if column == "H" else None,
                bottom=side if index == len(modules) else None,
            )

    last = summary.max_row
    total_row = last + 1
    summary.append(
        [None, None, "Total"] + [f"=SUM({c}{first_row}:{c}{last})" for c in "DEFGH"]
    )
    total_fills = {
        "D": "DDEBF7", "E": "E2F0D9", "F": "FCE4D6", "G": "E4DFEC", "H": "FFD5B0",
    }
    summary[f"C{total_row}"].font = Font(bold=True)
    summary[f"C{total_row}"].border = Border(top=side, bottom=side, left=side, right=side)
    for column, color in total_fills.items():
        cell = summary[f"{column}{total_row}"]
        cell.font = Font(bold=True)
        cell.fill = PatternFill("solid", fgColor=color)
        cell.border = Border(
            top=side, bottom=side, right=side if column == "H" else None
        )
    # Pass % excludes N/A tests: SUCCESS / (SUCCESS + FAILURE).
    summary["B3"] = (
        f"=IFERROR(ROUND(E{total_row}/(E{total_row}+F{total_row})*100,1),0)"
    )
    summary["B3"].number_format = "0.0"
    summary.freeze_panes = None
    summary.column_dimensions["A"].width = 18
    for column, width in zip("BCDEFGH", (8, 28, 12, 12, 12, 12, 12)):
        summary.column_dimensions[column].width = width

    output_path.parent.mkdir(parents=True, exist_ok=True)
    workbook.save(output_path)


def main():
    parser = argparse.ArgumentParser(
        description="Create an Excel workbook with one worksheet per test module."
    )
    parser.add_argument("log", type=Path, help="Captured firebolt-native output log")
    parser.add_argument(
        "-o",
        "--output",
        type=Path,
        help="Workbook path (default: same as log, with .xlsx extension)",
    )
    parser.add_argument(
        "--module",
        help="Module name to use if the log does not contain a 'Suite' label",
    )
    parser.add_argument(
        "--version-file",
        type=Path,
        help="Text file (a copy of the device's /version.txt) shown on the Summary sheet",
    )
    args = parser.parse_args()

    try:
        text = args.log.read_text(encoding="utf-8", errors="replace")
        modules = parse_log(text, args.module)
        output_path = args.output or args.log.with_suffix(".xlsx")
        version = (
            args.version_file.read_text(encoding="utf-8", errors="replace")
            if args.version_file
            else None
        )
        write_workbook(modules, output_path, version)
    except (OSError, ValueError) as exc:
        print(f"Report error: {exc}", file=sys.stderr)
        return 2

    total = sum(len(rows) for rows in modules.values())
    print(
        f"Wrote {total} test row(s) across {len(modules)} module sheet(s) "
        f"to {output_path}."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
