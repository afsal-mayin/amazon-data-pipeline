import pandas as pd
import snowflake.connector
import streamlit as st

TABLE = "AMAZON_LOCAL_DB.CLEAN.AMAZON_SALES_CLEAN"
LATEST = f"snapshot_month = (SELECT MAX(snapshot_month) FROM {TABLE})"

st.set_page_config(page_title="Amazon Products Dashboard", layout="wide")
st.title("Amazon Products Dashboard")
st.caption("Source: Snowflake, latest monthly snapshot of the cleaned data")


@st.cache_resource
def get_connection():
    # the login details come from .streamlit/secrets.toml
    return snowflake.connector.connect(**st.secrets["snowflake"])


@st.cache_data(ttl=600)
def run_query(sql):
    cur = get_connection().cursor()
    try:
        cur.execute(sql)
        rows = cur.fetchall()
        columns = [c[0].lower() for c in cur.description]
    finally:
        cur.close()
    df = pd.DataFrame(rows, columns=columns)
    for col in df.columns:          # turn number-like columns into real numbers
        try:
            df[col] = pd.to_numeric(df[col])
        except (ValueError, TypeError):
            pass
    return df


# Summary numbers
summary = run_query(
    f"SELECT COUNT(*) AS products, ROUND(AVG(rating), 2) AS avg_rating, "
    f"ROUND(AVG(discount_pct), 1) AS avg_discount FROM {TABLE} WHERE {LATEST}"
)
c1, c2, c3 = st.columns(3)
c1.metric("Products", int(summary["products"][0]))
c2.metric("Average rating", float(summary["avg_rating"][0]))
c3.metric("Average discount %", float(summary["avg_discount"][0]))

left, right = st.columns(2)

with left:
    st.subheader("Products per category")
    cat = run_query(
        f"SELECT main_category, COUNT(*) AS products FROM {TABLE} "
        f"WHERE {LATEST} GROUP BY 1 ORDER BY 2 DESC"
    )
    st.bar_chart(cat.set_index("main_category"))

with right:
    st.subheader("Average discount % per category")
    disc = run_query(
        f"SELECT main_category, ROUND(AVG(discount_pct), 1) AS avg_discount "
        f"FROM {TABLE} WHERE {LATEST} GROUP BY 1 HAVING COUNT(*) >= 10 ORDER BY 2 DESC"
    )
    st.bar_chart(disc.set_index("main_category"))
    st.caption("Only categories with at least 10 products are shown.")

st.subheader("Does a bigger discount mean a better rating?")
band = run_query(
    f"SELECT CASE WHEN discount_pct < 25 THEN '1. under 25%' "
    f"WHEN discount_pct < 50 THEN '2. 25-49%' ELSE '3. 50% and above' END AS discount_band, "
    f"COUNT(*) AS products, ROUND(AVG(rating), 2) AS avg_rating "
    f"FROM {TABLE} WHERE {LATEST} GROUP BY 1 ORDER BY 1"
)
st.dataframe(band, use_container_width=True, hide_index=True)

st.subheader("Top 10 most reviewed products")
top = run_query(
    f"SELECT product_name, rating_count, rating FROM {TABLE} "
    f"WHERE {LATEST} ORDER BY rating_count DESC NULLS LAST LIMIT 10"
)
st.dataframe(top, use_container_width=True, hide_index=True)