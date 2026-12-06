import pandas as pd
from sqlalchemy import create_engine
from urllib.parse import quote_plus

# Database connection configuration (replace with your password)
DB_USER = "root"
DB_PASSWORD = quote_plus("##########")
DB_HOST = "127.0.0.1"
DB_PORT = "3306"
DB_NAME = "olist"

engine = create_engine(
    f"mysql+pymysql://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{DB_NAME}?charset=utf8mb4"
)

# CSV filename → target table name mapping
files = {
    "olist_orders_dataset.csv": "orders",
    "olist_order_items_dataset.csv": "order_items",
    "olist_customers_dataset.csv": "customers",
    "olist_products_dataset.csv": "products",
    "olist_order_payments_dataset.csv": "order_payments",
    "olist_order_reviews_dataset.csv": "order_reviews",
    "olist_sellers_dataset.csv": "sellers",
    "olist_geolocation_dataset.csv": "geolocation",
    "product_category_name_translation.csv": "category_translation",
}

for csv_file, table_name in files.items():
    path = f"data/raw/{csv_file}"
    print(f"Importing {csv_file} → {table_name} ...")
    # Chunked reading, 50,000 rows per batch
    for chunk in pd.read_csv(path, chunksize=50000):
        chunk.to_sql(
            name=table_name,
            con=engine,
            if_exists="append", 
            index=False,
            method="multi"
        )
    print(f"  {table_name} import completed")