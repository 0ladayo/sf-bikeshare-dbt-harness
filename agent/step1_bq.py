from google.cloud import bigquery


def run_guarded_query(sql: str, max_bytes: int):
    client = bigquery.Client()
    job_config = bigquery.QueryJobConfig(
        dry_run=True, use_query_cache=False, maximum_bytes_billed=max_bytes
    )
    dry_run_job = client.query(
        sql,
        job_config=job_config,
    )
    total_bytes = dry_run_job.total_bytes_processed
    print(total_bytes)

    if total_bytes > max_bytes:
        return {
            "ok": False,
            "bytes_processed": total_bytes,
            "error": f"blocked: {total_bytes} greater than {max_bytes}",
        }
    else:
        rows = client.query_and_wait(sql, max_results=5, wait_timeout=30)
        return {
            "ok": True,
            "bytes_processed": total_bytes,
            "rows": [dict(row) for row in rows],
        }


if __name__ == "__main__":
    result = run_guarded_query(
        "SELECT region_id, name FROM bigquery-public-data.san_francisco_bikeshare.bikeshare_regions ",
        max_bytes=50 * 1024 * 1024,
    )
    print(result)
