#!/usr/bin/env python3
"""Add edition-level metadata columns to the Bibliography worksheet.

The workbook is edited at the OOXML package level so comments, drawings,
styles, and unrelated worksheet parts are preserved byte-for-byte.
"""
from __future__ import annotations

import os
import re
import tempfile
import zipfile
import xml.etree.ElementTree as ET

WORKBOOK = "Aminbookhouse_Bibliographical_Import.xlsx"
MAIN_NS = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
DOC_REL_NS = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
PKG_REL_NS = "http://schemas.openxmlformats.org/package/2006/relationships"
NS = {"m": MAIN_NS, "r": DOC_REL_NS, "p": PKG_REL_NS}
ET.register_namespace("", MAIN_NS)
ET.register_namespace("r", DOC_REL_NS)

def norm(value: str) -> str:
    return re.sub(r"[\s_\-./\\()،,:;؛؟]+", "", value.strip().lower().replace("ي", "ی").replace("ك", "ک"))

def col_number(reference: str) -> int:
    letters = re.match(r"[A-Z]+", reference).group(0)
    result = 0
    for char in letters:
        result = result * 26 + ord(char) - 64
    return result

def col_letters(number: int) -> str:
    result = ""
    while number:
        number, remainder = divmod(number - 1, 26)
        result = chr(65 + remainder) + result
    return result

def cell_text(cell, shared_strings):
    kind = cell.attrib.get("t")
    if kind == "inlineStr" or cell.find("m:is", NS) is not None:
        return "".join(node.text or "" for node in cell.findall(".//m:t", NS))
    value = cell.find("m:v", NS)
    if value is None or value.text is None:
        return ""
    if kind == "s":
        try:
            return shared_strings[int(value.text)]
        except (ValueError, IndexError):
            return ""
    return value.text

def update_dimension(root, max_column):
    dimension = root.find("m:dimension", NS)
    if dimension is None:
        return
    ref = dimension.attrib.get("ref", "")
    match = re.fullmatch(r"([A-Z]+\d+):([A-Z]+)(\d+)", ref)
    if not match:
        return
    dimension.set("ref", f"{match.group(1)}:{col_letters(max_column)}{match.group(3)}")

def update_autofilter(root, max_column):
    auto_filter = root.find("m:autoFilter", NS)
    if auto_filter is None:
        return
    ref = auto_filter.attrib.get("ref", "")
    match = re.fullmatch(r"([A-Z]+\d+):([A-Z]+)(\d+)", ref)
    if not match:
        return
    auto_filter.set("ref", f"{match.group(1)}:{col_letters(max_column)}{match.group(3)}")

def main():
    if not os.path.isfile(WORKBOOK):
        raise SystemExit(f"Workbook not found: {WORKBOOK}")

    with zipfile.ZipFile(WORKBOOK, "r") as source:
        names = set(source.namelist())
        workbook = ET.fromstring(source.read("xl/workbook.xml"))
        rels = ET.fromstring(source.read("xl/_rels/workbook.xml.rels"))
        targets = {item.attrib["Id"]: item.attrib["Target"] for item in rels.findall("p:Relationship", NS)}

        target_path = None
        for sheet in workbook.findall("m:sheets/m:sheet", NS):
            if sheet.attrib.get("name") == "Bibliography":
                rel_id = sheet.attrib.get(f"{{{DOC_REL_NS}}}id")
                target = targets.get(rel_id)
                if target:
                    target_path = target.lstrip("/")
                    if not target_path.startswith("xl/"):
                        target_path = "xl/" + target_path
                break
        if not target_path or target_path not in names:
            raise SystemExit("Bibliography worksheet could not be located.")

        shared_strings = []
        if "xl/sharedStrings.xml" in names:
            strings_root = ET.fromstring(source.read("xl/sharedStrings.xml"))
            shared_strings = [
                "".join(node.text or "" for node in item.findall(".//m:t", NS))
                for item in strings_root.findall("m:si", NS)
            ]

        worksheet = ET.fromstring(source.read(target_path))
        sheet_data = worksheet.find("m:sheetData", NS)
        if sheet_data is None:
            raise SystemExit("Bibliography worksheet has no sheetData.")

        header_row = None
        book_id_cell = None
        for row in sheet_data.findall("m:row", NS):
            for cell in row.findall("m:c", NS):
                value = norm(cell_text(cell, shared_strings))
                if value in {"bookid", "شناسهکتاب", "کدکتاب"}:
                    header_row = row
                    book_id_cell = cell
                    break
            if header_row is not None:
                break
        if header_row is None:
            raise SystemExit("Could not find the Bibliography header row (Book ID).")

        wanted = [
            ("edition", "Edition"),
            ("printingnumber", "Printing Number"),
            ("series", "Series"),
            ("volumenumber", "Volume Number"),
        ]
        wanted_headers = {
            norm(value)
            for pair in wanted
            for value in pair
        }

        # Recognize valid and earlier malformed inline-string cells. Keep the
        # first occurrence of each metadata column and remove duplicate columns.
        existing = set()
        duplicate_columns = set()
        repaired_inline_strings = 0
        for cell in header_row.findall("m:c", NS):
            if cell.find("m:is", NS) is not None and cell.attrib.get("t") != "inlineStr":
                cell.set("t", "inlineStr")
                repaired_inline_strings += 1
            header = norm(cell_text(cell, shared_strings))
            if header not in wanted_headers:
                continue
            column = col_number(cell.attrib["r"])
            if header in existing:
                duplicate_columns.add(column)
            else:
                existing.add(header)

        if duplicate_columns:
            for row in sheet_data.findall("m:row", NS):
                for cell in list(row.findall("m:c", NS)):
                    if col_number(cell.attrib["r"]) in duplicate_columns:
                        row.remove(cell)

        next_column = max(
            (col_number(cell.attrib["r"]) for cell in header_row.findall("m:c", NS)),
            default=0,
        ) + 1
        style = book_id_cell.attrib.get("s")

        added = 0
        for key, label in wanted:
            if norm(label) in existing:
                continue
            attrs = {
                "r": f"{col_letters(next_column)}{header_row.attrib['r']}",
                "t": "inlineStr",
            }
            if style is not None:
                attrs["s"] = style
            cell = ET.Element(f"{{{MAIN_NS}}}c", attrs)
            inline = ET.SubElement(cell, f"{{{MAIN_NS}}}is")
            text_node = ET.SubElement(inline, f"{{{MAIN_NS}}}t")
            text_node.text = label
            header_row.append(cell)
            existing.add(norm(label))
            next_column += 1
            added += 1

        if not added and not duplicate_columns and not repaired_inline_strings:
            print("Workbook already contains all four edition metadata columns.")
            return

        cells = header_row.findall("m:c", NS)
        cells.sort(key=lambda item: col_number(item.attrib["r"]))
        for cell in list(header_row.findall("m:c", NS)):
            header_row.remove(cell)
        for cell in cells:
            header_row.append(cell)

        max_column = max(
            (
                col_number(cell.attrib["r"])
                for row in sheet_data.findall("m:row", NS)
                for cell in row.findall("m:c", NS)
            ),
            default=0,
        )
        update_dimension(worksheet, max_column)
        update_autofilter(worksheet, max_column)
        worksheet_bytes = ET.tostring(worksheet, encoding="utf-8", xml_declaration=True)

        fd, temp_path = tempfile.mkstemp(suffix=".xlsx")
        os.close(fd)
        try:
            with zipfile.ZipFile(temp_path, "w", zipfile.ZIP_DEFLATED) as output:
                for item in source.infolist():
                    data = worksheet_bytes if item.filename == target_path else source.read(item.filename)
                    output.writestr(item, data)
            os.replace(temp_path, WORKBOOK)
        finally:
            if os.path.exists(temp_path):
                os.remove(temp_path)

        print(f"Added {added} metadata columns, removed {len(duplicate_columns)} duplicate columns, and repaired {repaired_inline_strings} header cells in {WORKBOOK}.")

if __name__ == "__main__":
    main()
