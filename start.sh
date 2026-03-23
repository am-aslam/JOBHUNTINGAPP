#!/usr/bin/env bash
# start.sh - Start the JobHunter backend server

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/backend"

# Check .env exists
if [ ! -f ".env" ]; then
    echo "⚠️  .env file not found. Creating from .env.example..."
    cp .env.example .env
    echo "✏️  Please edit backend/.env with your Gmail credentials, then re-run this script."
    exit 1
fi

# Check/create venv
if [ ! -d "venv" ]; then
    echo "🐍 Creating Python virtual environment..."
    python3 -m venv venv
fi

# Activate venv
source venv/bin/activate

# Install requirements
echo "📦 Installing Python dependencies..."
pip install -q -r requirements.txt

# Start server
echo ""
echo "✅ JobHunter Backend starting..."
echo "   API:  http://localhost:8000"
echo "   Docs: http://localhost:8000/docs"
echo ""

uvicorn main:app --host 0.0.0.0 --port 8000 --reload
