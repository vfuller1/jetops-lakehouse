"""Create dbo.MaintenanceLogs if needed and load maintenance_logs_sample_data.sql.

SQL has no public access, so run this from inside the cluster:
    kubectl exec -n aviator-core deploy/aviator-dashboard -- python load_sample_data.py
"""
import os
from pathlib import Path

import pyodbc

SCHEMA_SQL = """
IF OBJECT_ID('dbo.MaintenanceLogs', 'U') IS NULL
CREATE TABLE dbo.MaintenanceLogs (
    LogID          INT           NOT NULL PRIMARY KEY,
    TailNumber     NVARCHAR(20)  NOT NULL,
    Status         NVARCHAR(30)  NOT NULL,
    Component      NVARCHAR(100) NOT NULL,
    PartHours      INT           NULL,
    Details        NVARCHAR(500) NULL,
    InspectionDate DATE          NULL
);
"""


def main():
    conn_str = os.environ["JETOPS_SQL_CONNECTION_STRING"]
    data_sql = (Path(__file__).parent / "maintenance_logs_sample_data.sql").read_text(encoding="utf-8")

    with pyodbc.connect(conn_str, autocommit=False) as conn:
        cursor = conn.cursor()
        cursor.execute(SCHEMA_SQL)
        # NOCOUNT plus draining result sets ensures every statement in the batch runs before commit.
        cursor.execute("SET NOCOUNT ON;\n" + data_sql)
        while cursor.nextset():
            pass
        conn.commit()
        count = cursor.execute("SELECT COUNT(*) FROM dbo.MaintenanceLogs").fetchone()[0]

    print(f"Loaded dbo.MaintenanceLogs: {count} rows")


if __name__ == "__main__":
    main()
