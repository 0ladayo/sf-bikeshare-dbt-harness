import sqlglot
from sqlglot import exp

def validate_sql(sql: str, allowed_datasets: set[str]) -> dict:
    try:
        raw_statements = sqlglot.parse(sql, read="bigquery")
    except sqlglot.errors.ParseError as e:
        return {"ok": False, "error": f"SQL parse error: {e}"}
    
    statements = [s for s in raw_statements if s is not None]

    if len(statements) != 1:
        return {
            "ok": False,
            "error": f"Expected exactly 1 SQL statement, got {len(statements)}",
        }

    stmt = statements[0]

    if not isinstance(stmt, (exp.Select, exp.Union)):
        return {
            "ok": False,
            "error": f"Only SELECT queries are allowed, got {type(stmt).__name__}",
        }
    
    cte_names = {cte.alias.lower() for cte in stmt.find_all(exp.CTE)}

    tables: list[str] = []
    for table in stmt.find_all(exp.Table):
        if not table.catalog and not table.db and table.name.lower() in cte_names:
            continue

        if not table.catalog or not table.db:
            return {
                "ok": False,
                "error": f"Table '{table.name}' must be fully qualified (project.dataset.table)",
            }

        dataset = f"{table.catalog}.{table.db}"
        if dataset not in allowed_datasets:
            return {
                "ok": False,
                "error": f"Dataset '{dataset}' is not in allowed_datasets",
            }

        full_table = f"{dataset}.{table.name}"
        if full_table not in tables:
            tables.append(full_table)

    return {"ok": True, "tables": tables}

if __name__ == "__main__":
    allowed = {"bigquery-public-data.san_francisco_bikeshare"}

    test_cases = [
        ("valid_select", "SELECT region_id, name FROM bigquery-public-data.san_francisco_bikeshare.bikeshare_regions;"),
        ("valid_cte", "WITH r AS (SELECT * FROM bigquery-public-data.san_francisco_bikeshare.bikeshare_regions) SELECT * FROM r"),
        ("drop_table", "DROP TABLE bigquery-public-data.san_francisco_bikeshare.bikeshare_regions"),
        ("multi_stmt", "SELECT 1; DROP TABLE bigquery-public-data.san_francisco_bikeshare.bikeshare_regions"),
        ("wrong_dataset", "SELECT * FROM other-proj.secret.users LIMIT 5"),
        ("broken_sql", "SELECT * FROM ("),
        ('info_schema', "SELECT * FROM bigquery-public-data.san_francisco_bikeshare.INFORMATION_SCHEMA.TABLES"),
    ]

    for label, query in test_cases:
        print(f"{label} -> {validate_sql(query, allowed)}")