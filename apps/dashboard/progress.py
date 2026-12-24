"""Numbers behind the progress graph on the admin overview."""

from datetime import timedelta
from decimal import Decimal

from django.db.models import Count, Sum
from django.db.models.functions import TruncDate
from django.utils import timezone

from apps.accounts.models import User
from apps.billing.models import Commission
from apps.jobs.models import Booking, ServiceRequest

PERIODS = ("7d", "30d", "12m")


def _add_months(first_of_month, months):
    index = first_of_month.year * 12 + first_of_month.month - 1 + months
    return first_of_month.replace(year=index // 12, month=index % 12 + 1)


def _year_before(day):
    try:
        return day.replace(year=day.year - 1)
    except ValueError:  # 29 February
        return day.replace(year=day.year - 1, day=28)


def _metrics():
    """name -> (rows, the date each row counts on, what to add up)."""
    users = User.objects.all()
    return {
        "jobs_posted": (ServiceRequest.objects.all(), "created_at", Count("id")),
        "bookings": (Booking.objects.all(), "created_at", Count("id")),
        "completed_jobs": (Booking.objects.filter(status=Booking.Status.COMPLETED), "completed_at", Count("id")),
        "commission": (Commission.objects.all(), "created_at", Sum("commission_amount")),
        "new_customers": (users.filter(role=User.Role.CUSTOMER), "date_joined", Count("id")),
        "new_workers": (users.filter(role=User.Role.WORKER), "date_joined", Count("id")),
    }


def _out(name, value):
    return str(Decimal(value).quantize(Decimal("0.01"))) if name == "commission" else int(value)


def progress(period, today=None):
    """Every day (or month) of the period, empty ones included, and totals for it and the one before."""
    today = today or timezone.localdate()
    if period == "12m":
        starts = [_add_months(today.replace(day=1), i) for i in range(-11, 1)]
        before = (_add_months(starts[0], -12), _year_before(today))
        by_month = True
    else:
        days = int(period[:-1])
        starts = [today - timedelta(days=i) for i in range(days - 1, -1, -1)]
        before = (starts[0] - timedelta(days=days), starts[0] - timedelta(days=1))
        by_month = False

    points = {start: {} for start in starts}
    totals, previous = {}, {}
    for name, (rows, field, value) in _metrics().items():
        sums = dict.fromkeys(starts, 0)
        earlier = 0
        by_day = (
            rows.filter(**{f"{field}__date__gte": before[0], f"{field}__date__lte": today})
            .annotate(day=TruncDate(field)).order_by("day").values("day").annotate(n=value)
        )
        for row in by_day:
            if row["day"] >= starts[0]:
                sums[row["day"].replace(day=1) if by_month else row["day"]] += row["n"] or 0
            elif row["day"] <= before[1]:
                earlier += row["n"] or 0
        for start in starts:
            points[start][name] = _out(name, sums[start])
        totals[name] = _out(name, sum(sums.values()))
        previous[name] = _out(name, earlier)
    return {
        "period": period,
        "unit": "month" if period == "12m" else "day",
        "points": [{"start": start.isoformat(), **values} for start, values in points.items()],
        "totals": totals,
        "previous": previous,
        "previous_start": before[0].isoformat(),
        "previous_end": before[1].isoformat(),
    }
