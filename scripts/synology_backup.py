#!/usr/bin/env python3
"""
Device QR Tracker - nightly TEXT backup for Synology (works on DS218, no Docker needed)

Creates a dated folder of plain-text files you can open in Notepad / TextEdit / Excel:
  full-backup.sql   readable INSERT statements for every table (can also restore the database)
  ALL-DEVICES.csv   all branches in one sheet (open in Excel)
  <branch>.csv      one CSV per branch table (mkg_hq.csv, mfg.csv, ...)
  all-devices.json  same data as JSON
  backup.log        what happened

Only uses Python's standard library. Run daily from DSM > Control Panel > Task Scheduler.
"""
import csv, json, os, shutil, sys, time, urllib.request, urllib.error
from datetime import datetime

# ------------------------- SETTINGS (edit these) -------------------------
SUPABASE_URL = "https://YOUR-PROJECT.supabase.co"
# Best: the SECRET key (Supabase > Project Settings > API Keys > Secret keys, starts with sb_secret_)
# so backups keep working after you lock the database down. Keep this file private on the NAS.
SUPABASE_KEY = "PUT-YOUR-sb_secret_-KEY-HERE"
BACKUP_ROOT = "/volume1/backups/mw-device-qr"   # Synology shared-folder path
KEEP_DAYS = 30                                    # delete backup folders older than this
TABLES = ["branches", "mkg_hq", "mfg", "nilam_makmur", "aristone",
          "rawang", "customize_klang", "balakong", "ipoh"]
ORDER = {"branches": "sort"}                      # default order column is "id"
# -------------------------------------------------------------------------

# Allow overriding settings with environment variables (handy for testing)
SUPABASE_URL = os.environ.get("SUPABASE_URL", SUPABASE_URL).rstrip("/")
SUPABASE_KEY = os.environ.get("SUPABASE_KEY", SUPABASE_KEY)
BACKUP_ROOT = os.environ.get("BACKUP_ROOT", BACKUP_ROOT)

STAMP = datetime.now().strftime("%Y-%m-%d_%H%M")
OUT = os.path.join(BACKUP_ROOT, STAMP)
os.makedirs(OUT, exist_ok=True)
LOG = open(os.path.join(OUT, "backup.log"), "a", encoding="utf-8")


def log(msg):
    line = f"[{datetime.now():%Y-%m-%d %H:%M:%S}] {msg}"
    print(line)
    LOG.write(line + "\n")
    LOG.flush()


def fetch(path):
    """GET a Supabase REST endpoint and return parsed JSON, with paging and retries."""
    headers = {"apikey": SUPABASE_KEY, "Accept": "application/json"}
    if SUPABASE_KEY.startswith("eyJ"):  # legacy JWT keys also need this header
        headers["Authorization"] = "Bearer " + SUPABASE_KEY
    rows, start, page = [], 0, 1000
    while True:
        req = urllib.request.Request(f"{SUPABASE_URL}/rest/v1/{path}", headers={
            **headers, "Range-Unit": "items", "Range": f"{start}-{start + page - 1}"})
        for attempt in range(3):
            try:
                with urllib.request.urlopen(req, timeout=60) as r:
                    chunk = json.loads(r.read().decode("utf-8"))
                break
            except urllib.error.HTTPError as e:
                body = e.read().decode("utf-8", "replace")[:300]
                raise RuntimeError(f"HTTP {e.code}: {body}")
            except Exception as e:  # network hiccup: wait and retry
                if attempt == 2:
                    raise
                time.sleep(5)
        rows += chunk
        if len(chunk) < page:
            return rows
        start += page


def sql_value(v):
    if v is None:
        return "NULL"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(v)
    if isinstance(v, (dict, list)):
        return "'" + json.dumps(v, ensure_ascii=False).replace("'", "''") + "'::jsonb"
    return "'" + str(v).replace("'", "''") + "'"


def csv_value(v):
    if isinstance(v, (dict, list)):
        return json.dumps(v, ensure_ascii=False)
    return "" if v is None else v


def write_csv(path, rows, cols=None):
    cols = cols or (list(rows[0].keys()) if rows else [])
    # utf-8-sig so Excel shows names with special characters correctly
    with open(path, "w", newline="", encoding="utf-8-sig") as f:
        w = csv.writer(f)
        w.writerow(cols)
        for r in rows:
            w.writerow([csv_value(r.get(c)) for c in cols])


def main():
    log(f"Backup started -> {OUT}")
    if "PUT-YOUR" in SUPABASE_KEY:
        log("ERR  Please set SUPABASE_KEY at the top of this script")
        return 1
    ok, data = True, {}

    for t in TABLES:
        try:
            data[t] = fetch(f"{t}?select=*&order={ORDER.get(t, 'id')}.asc")
            write_csv(os.path.join(OUT, f"{t}.csv"), data[t])
            log(f"OK   {t}.csv ({len(data[t])} rows)")
        except Exception as e:
            ok = False
            log(f"ERR  {t}: {e}")

    # Readable SQL dump (also a restore file)
    try:
        with open(os.path.join(OUT, "full-backup.sql"), "w", encoding="utf-8") as f:
            f.write(f"-- Device QR Tracker backup {datetime.now():%Y-%m-%d %H:%M}\n")
            f.write("-- To restore: create the tables first (supabase/schema.sql), then run this file\n")
            f.write("-- in Supabase > SQL Editor. It REPLACES the rows in each table below.\n\nBEGIN;\n")
            for t, rows in data.items():
                f.write(f"\n-- ===== {t}: {len(rows)} rows =====\nDELETE FROM public.{t};\n")
                for r in rows:
                    cols = ", ".join(r.keys())
                    vals = ", ".join(sql_value(v) for v in r.values())
                    f.write(f"INSERT INTO public.{t} ({cols}) VALUES ({vals});\n")
            f.write("\nCOMMIT;\n")
        log("OK   full-backup.sql")
    except Exception as e:
        ok = False
        log(f"ERR  full-backup.sql: {e}")

    # Everything in one sheet + JSON
    try:
        devices = fetch("all_devices?select=*&order=branch_table.asc,id.asc")
        cols = ["branch", "id", "type", "assigned_user", "department", "license_status",
                "license_score", "last_audit", "audited_by", "notes", "software", "updated_at"]
        write_csv(os.path.join(OUT, "ALL-DEVICES.csv"), devices, cols)
        with open(os.path.join(OUT, "all-devices.json"), "w", encoding="utf-8") as f:
            json.dump(devices, f, ensure_ascii=False, indent=2)
        log(f"OK   ALL-DEVICES.csv + all-devices.json ({len(devices)} devices)")
    except Exception as e:
        ok = False
        log(f"ERR  ALL-DEVICES: {e}")

    # Remove old dated folders
    cutoff = time.time() - KEEP_DAYS * 86400
    for name in os.listdir(BACKUP_ROOT):
        p = os.path.join(BACKUP_ROOT, name)
        if name[:2] == "20" and os.path.isdir(p) and os.path.getmtime(p) < cutoff:
            shutil.rmtree(p, ignore_errors=True)
            log(f"Removed old backup {name}")

    log("Backup finished OK" if ok else "Backup finished WITH ERRORS - see lines marked ERR")

    # "latest" shortcut folder (copy of this run)
    latest = os.path.join(BACKUP_ROOT, "latest")
    shutil.rmtree(latest, ignore_errors=True)
    shutil.copytree(OUT, latest)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
