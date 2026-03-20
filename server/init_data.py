import sqlite3
from datetime import datetime, timedelta
import random

def seed_data():
    conn = sqlite3.connect('data/expenses.db')
    cursor = conn.cursor()
    # Sample categories and base amounts
    data = []
    for i in range(10, 0, -1): # Last 10 days
        date = (datetime.now() - timedelta(days=i)).strftime('%Y-%m-%d %H:%M:%S')
        # Simulate a slight upward trend in spending
        amount = 400 + (10 - i) * 50 + random.randint(-100, 100)
        data.append((amount, "Food", "Seeded Data", "lunch", date))
    
    cursor.executemany("INSERT INTO expenses (amount, category, description, raw_text, date) VALUES (?,?,?,?,?)", data)
    conn.commit()
    print("Database seeded with 10 days of spending history!")
    conn.close()

if __name__ == "__main__":
    seed_data()