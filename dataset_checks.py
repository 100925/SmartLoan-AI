"""Validate the synthetic training CSV before model fitting."""
import csv
import math
from pathlib import Path

BOUNDS = {
    "monthly_income": (1, 100_000_000),
    "monthly_expenses": (0, 100_000_000),
    "existing_emi": (0, 100_000_000),
    "loan_amount": (1, 100_000_000),
    "tenure_months": (1, 360),
    "annual_rate": (0, 60),
    "demo_approval": (0, 1),
}


def validate(path):
    counts = [0, 0]
    seen = {}
    duplicates = 0
    with Path(path).open(encoding="utf-8-sig", newline="") as source:
        reader = csv.DictReader(source)
        header = reader.fieldnames or []
        if len(header) != len(BOUNDS) or set(header) != set(BOUNDS):
            raise ValueError("Expected unique columns: " + ", ".join(BOUNDS))
        for row in reader:
            if None in row:
                raise ValueError(f"Line {reader.line_num}: extra columns")
            numbers = {}
            for key, (low, high) in BOUNDS.items():
                try:
                    number = float(row[key])
                except (TypeError, ValueError):
                    raise ValueError(f"Line {reader.line_num}: invalid {key}") from None
                if not math.isfinite(number) or not low <= number <= high:
                    raise ValueError(f"Line {reader.line_num}: out of range {key}")
                if key in ("tenure_months", "demo_approval") and not number.is_integer():
                    raise ValueError(f"Line {reader.line_num}: expected integer {key}")
                numbers[key] = number
            label = int(numbers.pop("demo_approval"))
            signature = tuple(numbers.values())
            if signature in seen:
                if seen[signature] != label:
                    raise ValueError(f"Line {reader.line_num}: conflicting labels")
                duplicates += 1
            seen[signature] = label
            counts[label] += 1
    if min(counts) < 2 or sum(counts) < 5:
        raise ValueError("Insufficient samples for stratified splitting")
    return {"rows": sum(counts), "classes": counts, "duplicates": duplicates}


if __name__ == "__main__":
    print(validate(Path(__file__).parent / "data" / "demo_loans.csv"))
