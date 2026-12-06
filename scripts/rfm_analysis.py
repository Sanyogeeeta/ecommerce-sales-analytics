import pandas as pd
from sqlalchemy import create_engine
from urllib.parse import quote_plus
import matplotlib.pyplot as plt

# Database connection configuration (replace with your password)
DB_USER = "root"
DB_PASSWORD = quote_plus("PASSWORD") 
DB_HOST = "127.0.0.1"
DB_PORT = "3306"
DB_NAME = "olist"

engine = create_engine(
    f"mysql+pymysql://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{DB_NAME}?charset=utf8mb4"
)
df = pd.read_sql("SELECT * FROM rfm", engine)

df = df.rename(columns={
    'total_spent': 'monetary',
    'orders': 'frequency'
})

df['recent_purchase_at'] = pd.to_datetime(df['recent_purchase_at'])
dataset_max = df['recent_purchase_at'].max()
df['recency_days'] = (dataset_max - df['recent_purchase_at']).dt.days

df['R'] = pd.qcut(df['recency_days'], 5, labels=[5,4,3,2,1]).astype(int)
df['M'] = pd.qcut(df['monetary'], 5, labels=[1,2,3,4,5]).astype(int)
df['is_repeat'] = df['frequency'] > 1
def segment(row):
    if row['is_repeat'] and row['R'] >= 4: return 'Repeat - Active'
    if row['is_repeat'] and row['R'] <= 2: return 'Repeat - Lapsed'
    if row['is_repeat']:                    return 'Repeat - Other'   # ← add this
    if row['R'] >= 4 and row['M'] >= 4:     return 'One-time - High Value Recent'
    if row['R'] >= 4:                       return 'One-time - Recent'
    if row['R'] <= 2 and row['M'] >= 4:     return 'One-time - High Value Lapsed'
    return 'One-time - Lapsed'

df['segment'] = df.apply(segment, axis=1)

summary = df.groupby('segment').agg(
    customers=('customer_unique_id', 'count'),
    revenue=('monetary', 'sum'),
).reset_index()

summary['pct_customers'] = (summary['customers'] / summary['customers'].sum() * 100).round(2)
summary['pct_revenue'] = (summary['revenue'] / summary['revenue'].sum() * 100).round(2)
summary['avg_monetary'] = (summary['revenue'] / summary['customers']).round(2)
summary = summary.sort_values('revenue', ascending=False)

print(summary.to_string(index=False))
print("Total customers:", summary['customers'].sum())
print("Repeat customers:", summary[summary['segment'].str.startswith('Repeat')]['customers'].sum())

summary.to_csv('data/processed/rfm_segments.csv', index=False)
df.to_csv('data/processed/rfm_customers.csv', index=False)

fig, ax = plt.subplots(figsize=(10, 5))
ax.barh(summary['segment'], summary['pct_revenue'], color='steelblue')
ax.set_xlabel('% of total revenue')
ax.set_title('Revenue share by RFM segment')
ax.invert_yaxis()  # largest at top
for i, v in enumerate(summary['pct_revenue']):
    ax.text(v + 0.3, i, f'{v:.1f}%', va='center')
plt.tight_layout()
plt.savefig('dashboards/rfm_segments.png', dpi=150)
print("Saved dashboards/rfm_segments.png")