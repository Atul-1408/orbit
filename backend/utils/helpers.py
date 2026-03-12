"""Helper utilities for the Orbit backend."""

from datetime import datetime
from datetime import timedelta
from typing import Any
from typing import Dict
from typing import List


def calculate_date_range(period: str) -> tuple[datetime, datetime]:
    """
    Calculate start and end dates based on period string.
    
    Args:
        period: One of 'today', 'week', 'month', 'year', 'all'
    
    Returns:
        Tuple of (start_date, end_date)
    """
    end_date = datetime.now()
    normalized_period = period.lower().strip()

    if normalized_period in {"today", "daily", "day"}:
        start_date = end_date.replace(hour=0, minute=0, second=0, microsecond=0)
    elif normalized_period in {"week", "weekly"}:
        start_date = end_date - timedelta(days=end_date.weekday())
        start_date = start_date.replace(hour=0, minute=0, second=0, microsecond=0)
    elif normalized_period in {"month", "monthly"}:
        start_date = end_date.replace(day=1, hour=0, minute=0, second=0, microsecond=0)
    elif normalized_period in {"year", "yearly", "annual"}:
        start_date = end_date.replace(month=1, day=1, hour=0, minute=0, second=0, microsecond=0)
    else:  # 'all'
        start_date = datetime(2000, 1, 1)
    
    return start_date, end_date


def format_currency(amount: float, currency: str = "USD") -> str:
    """Format amount as currency string."""
    symbols = {
        "USD": "$",
        "EUR": "€",
        "GBP": "£",
        "INR": "₹",
    }
    symbol = symbols.get(currency, "$")
    return f"{symbol}{amount:,.2f}"


def calculate_percentage_change(old_value: float, new_value: float) -> float:
    """Calculate percentage change between two values."""
    if old_value == 0:
        return 0.0 if new_value == 0 else 100.0
    
    return ((new_value - old_value) / abs(old_value)) * 100


def get_trend_direction(values: List[float]) -> str:
    """
    Determine trend direction from a list of values.
    
    Returns:
        'increasing', 'decreasing', or 'stable'
    """
    if len(values) < 2:
        return "stable"
    
    # Calculate average of first and last third of values
    third = max(1, len(values) // 3)
    first_avg = sum(values[:third]) / third
    last_avg = sum(values[-third:]) / third
    
    # Determine direction with 5% threshold
    if first_avg == 0:
        return "stable"
    
    change = ((last_avg - first_avg) / abs(first_avg)) * 100
    
    if change > 5:
        return "increasing"
    elif change < -5:
        return "decreasing"
    else:
        return "stable"


def chunk_list(lst: List[Any], chunk_size: int) -> List[List[Any]]:
    """Split a list into chunks of specified size."""
    return [lst[i:i + chunk_size] for i in range(0, len(lst), chunk_size)]


def safe_divide(numerator: float, denominator: float, default: float = 0.0) -> float:
    """Safely divide two numbers, returning default if denominator is zero."""
    if denominator == 0:
        return default
    return numerator / denominator


def merge_dicts(dict1: Dict, dict2: Dict, overwrite: bool = True) -> Dict:
    """
    Merge two dictionaries.
    
    Args:
        dict1: Base dictionary
        dict2: Dictionary to merge
        overwrite: If True, dict2 values overwrite dict1 values
    
    Returns:
        Merged dictionary
    """
    result = dict1.copy()
    
    for key, value in dict2.items():
        if key not in result or overwrite:
            result[key] = value
    
    return result


def flatten_nested_dict(d: Dict, parent_key: str = "", sep: str = ".") -> Dict:
    """
    Flatten a nested dictionary.
    
    Example:
        {'a': {'b': 1}} -> {'a.b': 1}
    """
    items = []
    for k, v in d.items():
        new_key = f"{parent_key}{sep}{k}" if parent_key else k
        if isinstance(v, dict):
            items.extend(flatten_nested_dict(v, new_key, sep).items())
        else:
            items.append((new_key, v))
    return dict(items)


def round_to_decimal(value: float, decimals: int = 2) -> float:
    """Round value to specified decimal places."""
    return round(value, decimals)


def generate_summary_stats(values: List[float]) -> Dict[str, float]:
    """
    Generate summary statistics for a list of values.
    
    Returns dict with:
        - count, sum, average, min, max, median
    """
    if not values:
        return {
            "count": 0,
            "sum": 0.0,
            "average": 0.0,
            "min": 0.0,
            "max": 0.0,
            "median": 0.0,
        }
    
    sorted_values = sorted(values)
    count = len(sorted_values)
    total = sum(sorted_values)
    
    # Calculate median
    mid = count // 2
    if count % 2 == 0:
        median = (sorted_values[mid - 1] + sorted_values[mid]) / 2
    else:
        median = sorted_values[mid]
    
    return {
        "count": count,
        "sum": total,
        "average": total / count,
        "min": min(sorted_values),
        "max": max(sorted_values),
        "median": median,
    }
