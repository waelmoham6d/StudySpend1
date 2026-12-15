"""Exercise the shipped SQLite DDL on a disposable desktop database only."""
from pathlib import Path
import re
import sqlite3
import tempfile
from contextlib import closing


def verify(db):
    sql = """SELECT COUNT(*),SUM(CASE type WHEN 'income' THEN amount_cents ELSE 0 END),
              SUM(CASE type WHEN 'expense' THEN amount_cents ELSE 0 END)
              FROM transactions"""
    return db.execute(sql).fetchone()


def require(condition, description):
    if not condition:
        raise AssertionError(description)
    print("PASS", description)


def main():
    print("Desktop SQLite", sqlite3.sqlite_version, "via Python. No Dart or Android.")
    root = Path(__file__).resolve().parents[3]
    code = (root / "lib/data/app_database.dart").read_text(encoding="utf-8")
    for key, value in re.findall(r"static const String (\w+Table) = '(\w+)';", code):
        code = code.replace("$" + key, value)
    tables = re.findall(r"db\.execute\('''(.*?)'''\);", code, re.S)
    indexes = re.findall(r"'(CREATE INDEX [^']+)'", code)
    require(len(tables) == len(indexes) == 2, "extracted two tables and two indexes")
    insert = """INSERT INTO transactions
        (amount_cents,type,category,date,description,created_at) VALUES (?,?,?,?,?,?)"""
    rows = [
        (500000, 'income', 'salary', '2026-10-01', 'Monthly salary', 1),
        (20000, 'expense', 'food', '2026-10-05', 'Lunch with friends', 2),
        (10000, 'expense', 'transport', '2026-10-05', 'Transportation', 2),
    ]
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / 'isolated.db'
        with closing(sqlite3.connect(path)) as db:
            for statement in tables + indexes:
                db.execute(statement)
            db.executemany(insert, rows)
            db.commit()
            require(verify(db) == (3, 500000, 30000), 'initial count and cents (3, 500000, 30000)')
            db.execute("BEGIN IMMEDIATE")
            with closing(sqlite3.connect(path, timeout=0)) as other:
                try:
                    other.execute('DELETE FROM transactions WHERE id=3')
                except sqlite3.OperationalError as error:
                    require(error.sqlite_errorcode == sqlite3.SQLITE_BUSY, 'second writer blocked by SQLite lock')
                else:
                    raise AssertionError("contention test did not block")
            db.rollback()
            require(verify(db) == (3, 500000, 30000), 'rejected delete left rows intact')
            try:
                with db:
                    db.execute("UPDATE transactions SET amount_cents=25000 WHERE id=2")
                    db.execute("UPDATE transactions SET amount_cents=0 WHERE id=3")
            except sqlite3.IntegrityError as error:
                require(error.sqlite_errorcode == sqlite3.SQLITE_CONSTRAINT_CHECK, 'zero cents rejected')
            else:
                raise AssertionError("CHECK not enforced")
            require(verify(db) == (3, 500000, 30000), 'transaction rollback restored earlier change')
            db.execute("UPDATE transactions SET amount_cents=25000 WHERE id=2")
            require(verify(db) == (3, 500000, 35000), 'edited count and cents (3, 500000, 35000)')
            require(db.execute('DELETE FROM transactions WHERE id=3').rowcount == 1, 'one deleted row')
            require(db.execute('DELETE FROM transactions WHERE id=3').rowcount == 0, 'repeated delete affects zero rows')
            require(db.execute('UPDATE transactions SET amount_cents=1 WHERE id=3').rowcount == 0, 'stale update affects zero rows')
            db.commit()
        with closing(sqlite3.connect(path)) as db:
            require(verify(db) == (2, 500000, 25000), 'reopened count and cents (2, 500000, 25000)')
            require(db.execute('SELECT created_at,amount_cents FROM transactions WHERE id=2').fetchone() == (2, 25000), 'edit kept ID and created_at')
            record = (2**63 - 1, 'غداء')
            db.execute("UPDATE transactions SET amount_cents=?,description=? WHERE id=2", record)
            require(db.execute("SELECT amount_cents,description FROM transactions WHERE id=2").fetchone() == record, 'Arabic and int64 maximum round trip')
            db.rollback()
            require(db.execute("PRAGMA integrity_check").fetchone() == ('ok',), 'integrity_check')


if __name__ == "__main__":
    main()
