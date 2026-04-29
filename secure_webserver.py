#!/usr/bin/env python3
"""
Production-ready Flask webserver with security enhancements
"""

from flask import Flask, render_template, jsonify, request, abort
from functools import wraps
import pandas as pd
import os
from datetime import datetime, timedelta
import secrets

app = Flask(__name__)

# Configuration
CSV_FILE = "border_crossings_data.csv"
API_KEY = os.environ.get('API_KEY', secrets.token_urlsafe(32))  # Set this in environment!

# Rate limiting (simple in-memory, use Redis for production)
from collections import defaultdict
import time

request_counts = defaultdict(list)
RATE_LIMIT = 60  # requests per minute

def rate_limit():
    """Simple rate limiting"""
    ip = request.remote_addr
    now = time.time()
    # Clean old requests
    request_counts[ip] = [req_time for req_time in request_counts[ip] if now - req_time < 60]
    
    if len(request_counts[ip]) >= RATE_LIMIT:
        abort(429)  # Too Many Requests
    
    request_counts[ip].append(now)

def require_api_key(f):
    """Decorator for API key authentication"""
    @wraps(f)
    def decorated_function(*args, **kwargs):
        api_key = request.headers.get('X-API-Key') or request.args.get('api_key')
        if api_key != API_KEY:
            abort(401)  # Unauthorized
        return f(*args, **kwargs)
    return decorated_function

@app.before_request
def before_request():
    """Apply rate limiting to all requests"""
    rate_limit()

# Import all the data loading functions from webserver.py
def load_data():
    """Load border crossing data from CSV file"""
    if not os.path.exists(CSV_FILE):
        return None
    
    try:
        df = pd.read_csv(CSV_FILE)
        df['timestamp'] = pd.to_datetime(df['timestamp'])
        return df
    except Exception as e:
        print(f"Error loading data: {e}")
        return None

def get_current_wait_times():
    """Get the most recent wait times for all crossings"""
    df = load_data()
    if df is None or df.empty:
        return {}
    
    latest = df.iloc[-1]
    wait_times = {}
    for col in df.columns:
        if col != 'timestamp':
            value = latest[col]
            wait_times[col] = int(value) if pd.notna(value) else None
    
    return {
        'timestamp': latest['timestamp'].strftime("%Y-%m-%d %H:%M:%S"),
        'crossings': wait_times
    }

def get_statistics():
    """Get statistics for all crossings"""
    df = load_data()
    if df is None or df.empty:
        return {}
    
    stats = {}
    for col in df.columns:
        if col != 'timestamp':
            values = df[col].dropna()
            if len(values) > 0:
                stats[col] = {
                    'current': int(df[col].iloc[-1]) if pd.notna(df[col].iloc[-1]) else None,
                    'avg': round(values.mean(), 1),
                    'max': int(values.max()),
                    'min': int(values.min()),
                    'samples': len(df)
                }
            else:
                stats[col] = None
    
    return stats

def get_daily_patterns():
    """Get average wait times by day of week"""
    df = load_data()
    if df is None or df.empty:
        return {}
    
    df['day_of_week'] = df['timestamp'].dt.day_name()
    df['day_num'] = df['timestamp'].dt.dayofweek
    
    day_order = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday']
    
    daily_patterns = {}
    for col in df.columns:
        if col != 'timestamp' and col not in ['day_of_week', 'day_num']:
            daily_avg = df.groupby('day_of_week')[col].mean().reindex(day_order)
            daily_patterns[col] = {
                'labels': day_order,
                'values': [round(v, 1) if pd.notna(v) else 0 for v in daily_avg.values]
            }
    
    return daily_patterns

@app.route('/')
def index():
    """Main dashboard page - public access"""
    stats = get_statistics()
    return render_template('dashboard.html', stats=stats)

@app.route('/api/current')
def api_current():
    """API endpoint for current wait times - requires API key for programmatic access"""
    # Allow browser access without key, require key for API clients
    if request.headers.get('User-Agent', '').startswith('Mozilla'):
        return jsonify(get_current_wait_times())
    else:
        return require_api_key(lambda: jsonify(get_current_wait_times()))()

@app.route('/api/daily')
def api_daily():
    """API endpoint for daily patterns"""
    if request.headers.get('User-Agent', '').startswith('Mozilla'):
        return jsonify(get_daily_patterns())
    else:
        return require_api_key(lambda: jsonify(get_daily_patterns()))()

@app.route('/api/stats')
def api_stats():
    """API endpoint for statistics"""
    if request.headers.get('User-Agent', '').startswith('Mozilla'):
        return jsonify(get_statistics())
    else:
        return require_api_key(lambda: jsonify(get_statistics()))()

@app.errorhandler(429)
def ratelimit_handler(e):
    return jsonify(error="Rate limit exceeded"), 429

@app.errorhandler(401)
def unauthorized_handler(e):
    return jsonify(error="Unauthorized - API key required"), 401

if __name__ == '__main__':
    print(f"API Key: {API_KEY}")
    print("Set API_KEY environment variable for production!")
    app.run(host='0.0.0.0', port=5000, debug=False)
