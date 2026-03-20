# 📊 SmartSpend AI: Predictive Finance Tracker

A Full-Stack Data Science application that tracks spending through Natural Language Processing (NLP) and provides future spending forecasts using Weighted Linear Regression.

## 🚀 Features
- **Voice-to-Text Logging**: Use the Web Speech API to log expenses hands-free.
- **AI-Powered Parsing**: Integrated with Groq AI (Llama 3) to extract amounts and categories from raw text.
- **Predictive Analytics**: Uses a Weighted Linear Regression model (Scikit-learn) to forecast the next day's spending based on historical trends.
- **Data Visualization**: Dynamic Line Charts for trends and Pie Charts for category allocation using `fl_chart`.
- **Export to Excel**: Download your entire spending history for offline Numerical Analysis.

## 🛠️ Tech Stack
- **Frontend**: Flutter (Web)
- **Backend**: FastAPI (Python)
- **Database**: SQLite
- **ML/DS**: Scikit-learn, Numpy, Pandas
- **AI**: Groq Cloud API

## 📋 Prerequisites
- Flu   tter SDK (3.x+)
- Python 3.10+
- Groq API Key

## ⚙️ Installation & Setup

### 1. Backend Setup
```bash
cd server
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
pip install fastapi uvicorn scikit-learn pandas openpyxl groq python-dotenv
GROQ_API_KEY=your_key_here
cd mobile
flutter pub get
uvicorn app.main:app --reload
flutter run -d chrome
The prediction model utilizes Ordinary Least Squares (OLS) with a temporal weight decay. This ensures that more recent spending habits have a higher mathematical influence on the forecast than older data points.