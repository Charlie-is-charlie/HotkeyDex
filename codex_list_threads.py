import os
import sqlite3
import sys


def main() -> None:
    if len(sys.argv) < 2:
        return
    out_path = sys.argv[1]
    limit = int(sys.argv[2]) if len(sys.argv) >= 3 and sys.argv[2].isdigit() else 15
    codex_home = os.environ.get("CODEX_HOME") or os.path.join(os.environ["USERPROFILE"], ".codex")
    db_path = os.path.join(codex_home, "state_5.sqlite")

    names = []
    if os.path.exists(db_path):
        try:
            conn = sqlite3.connect(f"file:{db_path.replace(os.sep, '/')}?mode=ro", uri=True, timeout=1.0)
            cur = conn.cursor()
            cur.execute(
                """
                SELECT COALESCE(NULLIF(TRIM(name), ''), NULLIF(TRIM(title), '')) AS display_name
                FROM threads
                WHERE archived = 0
                  AND source NOT LIKE '%subagent%'
                  AND source != 'exec'
                ORDER BY COALESCE(recency_at_ms, updated_at_ms, updated_at) DESC
                LIMIT ?
                """,
                (limit + 5,),
            )
            seen = set()
            for (dn,) in cur.fetchall():
                if not dn:
                    continue
                dn = " ".join(dn.splitlines()).strip()
                if dn and dn != "Guardian review" and dn not in seen:
                    seen.add(dn)
                    names.append(dn)
                    if len(names) >= limit:
                        break
            conn.close()
        except Exception:
            pass

    with open(out_path, "w", encoding="utf-8") as f:
        for n in names:
            f.write(n + "\n")


if __name__ == "__main__":
    main()
