#!/usr/bin/env python3
"""
Flask web server to display border crossing wait times
Serves an interactive dashboard showing current and historical data
"""

from flask import Flask, render_template, jsonify
import pandas as pd
import os
from datetime import datetime, timedelta

app = Flask(__name__)

CSV_FILE = "border_crossings_data.csv"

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
    
    # Get the most recent entry
    latest = df.iloc[-1]
    
    # Convert to dictionary, excluding timestamp
    wait_times = {}
    for col in df.columns:
        if col != 'timestamp':
            value = latest[col]
            wait_times[col] = int(value) if pd.notna(value) else None
    
    return {
        'timestamp': latest['timestamp'].strftime("%Y-%m-%d %H:%M:%S"),
        'crossings': wait_times
    }

def get_weekly_data():
    """Get data for the past week, grouped by hour of week"""
    df = load_data()
    if df is None or df.empty:
        return {}
    
    # Get data from the last 7 days
    week_ago = datetime.now() - timedelta(days=7)
    df_week = df[df['timestamp'] >= week_ago].copy()
    
    if df_week.empty:
        return {}
    
    # Add day of week and hour columns
    df_week['day_of_week'] = df_week['timestamp'].dt.day_name()
    df_week['hour'] = df_week['timestamp'].dt.hour
    df_week['day_hour'] = df_week['timestamp'].dt.strftime('%A %H:00')
    
    # Prepare data for each crossing
    weekly_data = {}
    for col in df.columns:
        if col != 'timestamp':
            # Get average wait time by hour
            hourly_avg = df_week.groupby('day_hour')[col].mean()
            
            weekly_data[col] = {
                'labels': hourly_avg.index.tolist(),
                'values': [round(v, 1) if pd.notna(v) else None for v in hourly_avg.values]
            }
    
    return weekly_data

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
    
    # Order days properly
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
    """Main dashboard page"""
    stats = get_statistics()
    return render_template('dashboard.html', stats=stats)

@app.route('/api/current')
def api_current():
    """API endpoint for current wait times"""
    return jsonify(get_current_wait_times())

@app.route('/api/weekly')
def api_weekly():
    """API endpoint for weekly data"""
    return jsonify(get_weekly_data())

@app.route('/api/daily')
def api_daily():
    """API endpoint for daily patterns"""
    return jsonify(get_daily_patterns())

@app.route('/api/stats')
def api_stats():
    """API endpoint for statistics"""
    return jsonify(get_statistics())

if __name__ == '__main__':
    # Run on all interfaces (0.0.0.0) so it's accessible on the network
    # Use port 5000
    app.run(host='0.0.0.0', port=5000, debug=False)
