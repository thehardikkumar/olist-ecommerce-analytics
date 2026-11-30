"""
Step 1 of the pipeline: read the Olist CSVs, run data quality checks, clean types, load into MySQL staging tables (stg_*).

Install once:   pip install pandas sqlalchemy pymysql
Run (Anaconda Prompt), from the folder that holds the CSV files:
    set DB_URL=mysql+pymysql://root:YOUR_PASSWORD@localhost:3306/olist_dw
    python 02_etl_load_staging.py
Optional: set OLIST_DIR=<folder with CSVs>  (default: current folder)
Run 01_schema.sql in MySQL Workbench BEFORE this script (it creates the olist_dw database).
"""
import os
import pandas as pd

FILES = {
    "stg_customers": "olist_customers_dataset.csv",
    "stg_orders": "olist_orders_dataset.csv",
    "stg_order_items": "olist_order_items_dataset.csv",
    "stg_order_payments": "olist_order_payments_dataset.csv",
    "stg_order_reviews": "olist_order_reviews_dataset.csv",
    "stg_products": "olist_products_dataset.csv",
    "stg_sellers": "olist_sellers_dataset.csv",
    "stg_category_translation": "product_category_name_translation.csv",
}
DATE_COLS = {
    "stg_orders": ["order_purchase_timestamp", "order_approved_at", "order_delivered_carrier_date",
                   "order_delivered_customer_date", "order_estimated_delivery_date"],
    "stg_order_items": ["shipping_limit_date"],
    "stg_order_reviews": ["review_creation_date", "review_answer_timestamp"],
}
INDEXES = {
    "stg_customers": ["customer_id"],
    "stg_orders": ["order_id", "customer_id"],
    "stg_order_items": ["order_id", "product_id", "seller_id"],
    "stg_order_payments": ["order_id"],
    "stg_order_reviews": ["order_id"],
    "stg_products": ["product_id", "product_category_name"],
    "stg_sellers": ["seller_id"],
    "stg_category_translation": ["product_category_name"],
}


def prepare_frames(data_dir):
    """Read CSVs and apply light, safe cleaning. Returns (frames, row_counts_in_csv)."""
    frames, csv_rows = {}, {}
    for table, fname in FILES.items():
        df = pd.read_csv(os.path.join(data_dir, fname), low_memory=False)
        csv_rows[table] = len(df)
        for c in DATE_COLS.get(table, []):
            df[c] = pd.to_datetime(df[c], errors="coerce")
        if table == "stg_products":  # fix the dataset's misspelled column names
            df = df.rename(columns={"product_name_lenght": "product_name_length",
                                    "product_description_lenght": "product_description_length"})
        if table == "stg_order_reviews":  # free-text Portuguese comments are not needed for this project
            df = df.drop(columns=["review_comment_title", "review_comment_message"])
        frames[table] = df
    return frames, csv_rows


def dq_report(f):
    """Data quality checks on the raw data. Returns a list of (check, count)."""
    o, i, p, s, r = f["stg_orders"], f["stg_order_items"], f["stg_products"], f["stg_sellers"], f["stg_order_reviews"]
    delivered = o[o["order_status"] == "delivered"]
    rev_per_order = r.groupby("order_id").size()
    return [
        ("orders: duplicate order_id", int(o["order_id"].duplicated().sum())),
        ("orders: delivered but no delivered date", int(delivered["order_delivered_customer_date"].isna().sum())),
        ("orders: delivered date before purchase date",
         int((o["order_delivered_customer_date"] < o["order_purchase_timestamp"]).sum())),
        ("orders: not delivered but have a delivered date",
         int(((o["order_status"] != "delivered") & o["order_delivered_customer_date"].notna()).sum())),
        ("order_items: product_id not in products", int((~i["product_id"].isin(p["product_id"])).sum())),
        ("order_items: seller_id not in sellers", int((~i["seller_id"].isin(s["seller_id"])).sum())),
        ("order_items: order_id not in orders", int((~i["order_id"].isin(o["order_id"])).sum())),
        ("products: missing category", int(p["product_category_name"].isna().sum())),
        ("reviews: orders with more than one review", int((rev_per_order > 1).sum())),
        ("orders: no review at all", int((~o["order_id"].isin(r["order_id"])).sum())),
    ]


def sql_types(df):
    from sqlalchemy.types import String, DateTime
    types = {}
    for c in df.columns:
        if pd.api.types.is_datetime64_any_dtype(df[c]):
            types[c] = DateTime()
        elif pd.api.types.is_string_dtype(df[c]) or df[c].dtype == object:
            types[c] = String(32) if c.endswith("_id") else String(100)
    return types


def main():
    from sqlalchemy import create_engine, text
    data_dir = os.environ.get("OLIST_DIR", ".")
    engine = create_engine(os.environ.get("DB_URL", "mysql+pymysql://root:YOUR_PASSWORD@localhost:3306/olist_dw"))

    frames, csv_rows = prepare_frames(data_dir)

    print("\n=== DATA QUALITY REPORT (raw data) ===")
    lines = []
    for name, n in dq_report(frames):
        print(f"  {n:>7}  {name}")
        lines.append(f"{n}\t{name}")
    open("dq_report.txt", "w", encoding="utf-8").write("\n".join(lines))

    print("\n=== LOADING STAGING TABLES ===")
    for table, df in frames.items():
        df.to_sql(table, engine, if_exists="replace", index=False, chunksize=5000, dtype=sql_types(df))
        with engine.begin() as conn:
            for col in INDEXES[table]:
                conn.execute(text(f"CREATE INDEX idx_{table}_{col} ON {table} ({col}(32))"
                                  if col.endswith("_id") else f"CREATE INDEX idx_{table}_{col} ON {table} ({col}(60))"))
            n = conn.execute(text(f"SELECT COUNT(*) FROM {table}")).scalar()
        status = "OK" if n == csv_rows[table] else "MISMATCH"
        print(f"  {table:<28} csv={csv_rows[table]:>7}  mysql={n:>7}  {status}")
    print("\nDone. Next: run 03_transform.sql in MySQL Workbench. DQ report saved to dq_report.txt")


if __name__ == "__main__":
    main()
