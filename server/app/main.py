import os
import json
import sqlite3
import numpy as np
import pandas as pd
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from pydantic import BaseModel
from groq import Groq
from dotenv import load_dotenv
from sklearn.linear_model import LinearRegression

load_dotenv()
GROQ_MODEL = "llama-3.1-8b-instant" 
client = Groq(api_key=os.getenv("GROQ_API_KEY"))

app = FastAPI(title="SmartSpend AI")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

DB_PATH = 'data/expenses.db'
os.makedirs('data', exist_ok=True)

def init_db():
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            amount REAL,
            category TEXT,
            description TEXT,
            raw_text TEXT,
            date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    conn.commit()
    conn.close()

init_db()

class ExpenseRequest(BaseModel):
    text: str

@app.post("/parse-expense")
async def parse_expense(request: ExpenseRequest):
    try:
        chat_completion = client.chat.completions.create(
            messages=[
                {"role": "system", "content": "Return ONLY JSON: {amount: int, category: str, description: str}. Categories: Food, Transport, Rent, Shopping, Entertainment, Health, Other."},
                {"role": "user", "content": request.text}
            ],
            model=GROQ_MODEL,
            response_format={"type": "json_object"}
        )
        data = json.loads(chat_completion.choices[0].message.content)
        conn = sqlite3.connect(DB_PATH)
        cursor = conn.cursor()
        cursor.execute(
            "INSERT INTO expenses (amount, category, description, raw_text) VALUES (?, ?, ?, ?)",
            (data.get('amount', 0), data.get('category', 'Other'), data.get('description', ''), request.text)
        )
        conn.commit()
        conn.close()
        return data
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/expenses")
async def get_expenses():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM expenses ORDER BY date ASC")
    rows = cursor.fetchall()
    conn.close()
    return [dict(row) for row in rows]

@app.get("/predict")
async def predict_spending():
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute("SELECT date(date) as day, SUM(amount) FROM expenses GROUP BY day ORDER BY day ASC")
    data = cursor.fetchall()
    conn.close()

    if len(data) < 3:
        return {"prediction": 0, "status": "Insufficient data"}

    y = np.array([row[1] for row in data])
    X = np.array(range(len(y))).reshape(-1, 1)
    weights = np.linspace(1, 5, len(y))
    
    model = LinearRegression().fit(X, y, sample_weight=weights)
    prediction = model.predict(np.array([[len(y)]]))
    return {"prediction": max(0, round(float(prediction[0]), 2))}

@app.get("/export")
async def export_excel():
    conn = sqlite3.connect(DB_PATH)
    df = pd.read_sql_query("SELECT * FROM expenses", conn)
    conn.close()
    export_path = "data/spending_analysis.xlsx"
    df.to_excel(export_path, index=False)
    return FileResponse(export_path, filename="My_Spending.xlsx")

@app.get("/clear-data")
async def clear_data():
    conn = sqlite3.connect(DB_PATH)
    conn.execute("DELETE FROM expenses")
    conn.commit()
    conn.close()
    return {"status": "cleared"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)