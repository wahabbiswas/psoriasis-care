#!/usr/bin/env python3
"""Rotate the next unused curated Bengali psoriasis tip into public/tips.json.

Guarantees:
- Manual / author tips (`source` in {"manual", "author"} or missing) are kept
  untouched and preserved at the top in their original order.
- Auto tips carry `source: "auto"` and `date: "<YYYY-MM-DD>"` (Asia/Dhaka).
- Duplicate IDs and normalized titles are avoided.
- Once every tip in the pool has been published, the oldest auto tip from the
  pool is rotated forward with the new date so the feed stays fresh.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
from pathlib import Path
from typing import Any

DHAKA_TZ = dt.timezone(dt.timedelta(hours=6))


def normalize_title(title: str) -> str:
    return " ".join(title.strip().lower().split())


def is_manual_tip(tip: dict[str, Any]) -> bool:
    source = str(tip.get("source", "")).strip().lower()
    return source != "auto"


def rotate_tips(
    tips_doc: dict[str, Any],
    pool_doc: dict[str, Any],
    today_iso: str,
    max_auto: int = 30,
) -> tuple[dict[str, Any], dict[str, Any] | None]:
    existing_tips = [t for t in tips_doc.get("tips", []) if isinstance(t, dict)]
    pool_tips = [t for t in pool_doc.get("tips", []) if isinstance(t, dict)]

    if not pool_tips:
        return tips_doc, None

    manual_tips = [dict(t) for t in existing_tips if is_manual_tip(t)]
    auto_tips = [dict(t) for t in existing_tips if not is_manual_tip(t)]

    # If an auto tip was already published today, keep idempotent.
    if any(str(t.get("date", "")).strip() == today_iso for t in auto_tips):
        return tips_doc, None

    used_ids = {
        str(t.get("id", "")).strip()
        for t in existing_tips
        if str(t.get("id", "")).strip()
    }
    used_titles = {
        normalize_title(str(t.get("title", "")))
        for t in existing_tips
        if str(t.get("title", "")).strip()
    }

    selected_pool_tip: dict[str, Any] | None = None
    for candidate in pool_tips:
        cid = str(candidate.get("id", "")).strip()
        ctitle = normalize_title(str(candidate.get("title", "")))
        if (cid and cid in used_ids) or (ctitle and ctitle in used_titles):
            continue
        selected_pool_tip = candidate
        break

    if selected_pool_tip is not None:
        new_tip = {
            "id": str(selected_pool_tip.get("id", "")).strip(),
            "category": str(selected_pool_tip.get("category", "ত্বকের যত্ন")).strip(),
            "title": str(selected_pool_tip.get("title", "")).strip(),
            "content": str(selected_pool_tip.get("content", "")).strip(),
            "author": str(
                selected_pool_tip.get("author", "সোরিয়াসিস সহায়িকা টিম")
            ).strip(),
            "source": "auto",
            "date": today_iso,
        }
        updated_auto = [new_tip, *auto_tips]
    else:
        # All pool tips are already present; rotate the oldest auto tip forward
        # (never touching manual tips).
        manual_ids = {
            str(t.get("id", "")).strip()
            for t in manual_tips
            if str(t.get("id", "")).strip()
        }
        rotatable = [
            t
            for t in auto_tips
            if str(t.get("id", "")).strip() not in manual_ids
        ]
        if not rotatable:
            return tips_doc, None

        oldest = min(rotatable, key=lambda t: str(t.get("date", "")))
        oldest_id = str(oldest.get("id", "")).strip()
        new_tip = dict(oldest)
        new_tip["source"] = "auto"
        new_tip["date"] = today_iso
        updated_auto = [
            new_tip,
            *[t for t in auto_tips if str(t.get("id", "")).strip() != oldest_id],
        ]

    # Sort auto tips newest-first while keeping manual tips untouched on top.
    updated_auto.sort(key=lambda t: str(t.get("date", "")), reverse=True)
    if max_auto > 0:
        updated_auto = updated_auto[:max_auto]

    updated_doc = dict(tips_doc)
    updated_doc["version"] = int(tips_doc.get("version", 1))
    updated_doc["updated_at"] = today_iso
    combined = [*updated_auto, *manual_tips]
    combined.sort(key=lambda t: str(t.get("date", "")), reverse=True)
    updated_doc["tips"] = combined
    return updated_doc, new_tip


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Append/rotate the next unused daily Bengali tip into public/tips.json."
    )
    parser.add_argument("--tips", default="public/tips.json", help="Path to public/tips.json")
    parser.add_argument(
        "--pool", default="public/tips_pool.json", help="Path to public/tips_pool.json"
    )
    parser.add_argument(
        "--today",
        default=dt.datetime.now(DHAKA_TZ).strftime("%Y-%m-%d"),
        help="ISO date override (YYYY-MM-DD, defaults to Asia/Dhaka today)",
    )
    parser.add_argument(
        "--max-auto",
        type=int,
        default=30,
        help="Maximum number of auto-published tips retained in public/tips.json",
    )
    args = parser.parse_args()

    tips_path = Path(args.tips)
    pool_path = Path(args.pool)

    tips_doc = json.loads(tips_path.read_text(encoding="utf-8"))
    pool_doc = json.loads(pool_path.read_text(encoding="utf-8"))

    updated_doc, added = rotate_tips(
        tips_doc=tips_doc,
        pool_doc=pool_doc,
        today_iso=args.today,
        max_auto=args.max_auto,
    )

    if added is None:
        print(f"No tip rotation needed for {args.today}.")
        return 0

    tips_path.write_text(
        json.dumps(updated_doc, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"Published daily tip '{added['id']}' ({added['title']}) for {args.today}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
