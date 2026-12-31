"""Read only positive ID/level/price facts from the public OctoWow DB snapshot.
Missing fields remain unknown. The file is a build input, not a game dependency.
"""
import csv
from pathlib import Path


def read_items():
    seen = set()
    with Path(__file__).with_suffix('.csv').open(encoding='utf-8-sig', newline='') as f:
        rows = csv.reader(f)
        assert next(rows) == ['id', 'level', 'sell_copper']
        for key, level, price in rows:
            item = int(key)
            assert item > 0 and item not in seen
            seen.add(item)
            assert not level or 0 < int(level) <= 255
            assert not price or int(price) > 0
            yield item, int(level) if level else None, int(price) if price else None
