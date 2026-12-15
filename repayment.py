"""Monthly fixed-rate simulations with payments rounded to paise."""
from decimal import Decimal, ROUND_HALF_UP, localcontext

from pydantic import BaseModel, ConfigDict, Field


class Terms(BaseModel):
    model_config = ConfigDict(extra="forbid", allow_inf_nan=False)
    loan_amount: float = Field(ge=1, le=100_000_000)
    annual_rate: float = Field(ge=0, le=60)
    tenure_months: int = Field(ge=1, le=360)


class Scenario(Terms):
    extra_monthly: float = Field(default=0, ge=0, le=100_000_000)
    lump_sum: float = Field(default=0, ge=0, le=100_000_000)
    lump_month: int = Field(default=1, ge=1, le=360)


def paise(value):
    return int((Decimal(str(value)) * 100).to_integral_value(rounding=ROUND_HALF_UP))


def rounded(value):
    return int(value.to_integral_value(rounding=ROUND_HALF_UP))


def installment(balance, rate, months):
    if not rate:
        return rounded(Decimal(balance) / months)
    discount = (1 + rate) ** -months
    return rounded(balance * rate / (1 - discount))


def schedule(terms: Scenario):
    """Post interest first, then scheduled payment, then optional principal."""
    with localcontext() as context:
        context.prec = 40
        balance = paise(terms.loan_amount)
        original = balance
        rate = Decimal(str(terms.annual_rate)) / 1200
        if rate < Decimal("1e-25"):
            rate = Decimal(0)
        regular = installment(balance, rate, terms.tenure_months)
        recurring = paise(terms.extra_monthly)
        lump = paise(terms.lump_sum)
        rows = []
        total_interest = 0
        total_extra = 0
        for month in range(1, terms.tenure_months + 1):
            opening = balance
            interest = rounded(balance * rate)
            total_interest += interest
            due = max(0, regular - interest)
            if month == terms.tenure_months:
                due = balance
            scheduled = min(balance, due)
            requested = recurring
            if month == terms.lump_month:
                requested += lump
            extra = min(balance - scheduled, requested)
            total_extra += extra
            principal = scheduled + extra
            balance -= principal
            rows.append({
                "month": month,
                "opening": opening,
                "payment": principal + interest,
                "principal": principal,
                "interest": interest,
                "extra": extra,
                "balance": balance,
            })
            if balance == 0:
                break
        return {
            "unit": "paise",
            "months": len(rows),
            "installment": regular,
            "interest": total_interest,
            "repaid": original + total_interest,
            "extra": total_extra,
            "rows": rows,
        }


def compare(terms: Scenario):
    baseline = schedule(terms.model_copy(update={"extra_monthly": 0, "lump_sum": 0}))
    revised = schedule(terms)
    return {
        "baseline": baseline,
        "revised": revised,
        "months_saved": baseline["months"] - revised["months"],
        "interest_saved": baseline["interest"] - revised["interest"],
    }
