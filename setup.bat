@echo off
echo ================================================
echo  Edinova AI - Project Setup
echo ================================================
echo.

echo [1/4] Setting up Python virtual environment...
cd backend
python -m venv venv
call venv\Scripts\activate

echo [2/4] Installing Python dependencies...
pip install -r requirements.txt

echo [3/4] Downloading NLTK data...
python -c "import nltk; nltk.download('punkt'); nltk.download('stopwords')"

echo [4/4] Installing Flutter dependencies...
cd ..\frontend\edinova_app
flutter pub get

echo.
echo ================================================
echo  Setup complete!
echo.
echo  To START the backend:
echo    cd backend
echo    venv\Scripts\activate
echo    python app.py
echo.
echo  To START the Flutter app:
echo    cd frontend\edinova_app
echo    flutter run -d chrome    (for web)
echo    flutter run              (for connected device)
echo ================================================
pause
