"""
Exports the star schema from MySQL to CSV files in 'powerbi_data/' for Power BI.
Run (Anaconda Prompt), from the project folder:
    set DB_URL=mysql+pymysql://root:YOUR_PASSWORD@localhost:3306/olist_dw
    python 05_export_for_powerbi.py
"""
import os
import pandas as pd
from sqlalchemy import create_engine

engine = create_engine(os.environ.get("DB_URL", "mysql+pymysql://root:YOUR_PASSWORD@localhost:3306/olist_dw"))
os.makedirs("powerbi_data", exist_ok=True)

TABLES = ["dim_date", "dim_customer", "dim_seller", "dim_product", "fact_orders", "fact_order_items"]
for t in TABLES:
    df = pd.read_sql(f"SELECT * FROM {t}", engine)
    df.to_csv(os.path.join("powerbi_data", t + ".csv"), index=False)
    print(f"{t}.csv  ->  {len(df)} rows")
print("Done. Files are in the 'powerbi_data' folder.")
