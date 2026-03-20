import sqlite3
import polars as pl

def analyze_expenses():
    # 1. Connect to your SQLite database
    conn = sqlite3.connect('data/expenses.db')
    
    # 2. Load data into a Polars DataFrame
    # This is where your data science skills kick in!
    query = "SELECT amount, category, date FROM expenses"
    df = pl.read_database(query, conn)
    
    if df.is_empty():
        print("No data found! Go add some expenses in your Flutter app first.")
        return

    # 3. Data Cleaning: Convert date string to datetime objects
    df = df.with_columns(pl.col("date").str.to_datetime())

    # 4. Analysis: Total spending by Category
    summary = df.group_by("category").agg(
        pl.col("amount").sum().alias("total_spent"),
        pl.col("amount").count().alias("transaction_count")
    )

    print("--- Spending Summary ---")
    print(summary)

    # 5. Simple Insight: Average daily spend
    daily_spend = df.group_by_dynamic("date", every="1d").agg(pl.col("amount").sum())
    print("\n--- Daily Spending Trend ---")
    print(daily_spend)

if __name__ == "__main__":
    analyze_expenses()