import sqlite3
from datetime import datetime, timedelta

conn = sqlite3.connect('data/expenses.db')
cursor = conn.cursor()

# Insert 3 days of fake data
for i in range(3, 0, -1):
    fake_date = (datetime.now() - timedelta(days=i)).strftime('%Y-%m-%d %H:%M:%S')
    cursor.execute(
        "INSERT INTO expenses (amount, category, description, raw_text, date) VALUES (?,?,?,?,?)",
        (200 + (i * 50), "Food", "Test Data", "lunch", fake_date)
    )

conn.commit()
conn.close()
print("Success! You now have enough history for a forecast.")