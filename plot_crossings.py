#!/usr/bin/env python3
"""
Plot border crossing wait times from CSV data.
Usage: python plot_crossings.py [--hours 24] [--crossing "Crossing Name"]
"""

import pandas as pd
import matplotlib.pyplot as plt
from datetime import datetime, timedelta
import sys
import argparse

def plot_wait_times(csv_file="border_crossings_data.csv", hours=24, crossing_filter=None, vehicle_type=None):
    """Plot wait times for border crossings."""
    
    try:
        # Read CSV
        df = pd.read_csv(csv_file)
        df['timestamp'] = pd.to_datetime(df['timestamp'])
        
        # Filter by time range
        cutoff_time = datetime.now() - timedelta(hours=hours)
        df = df[df['timestamp'] >= cutoff_time]
        
        if df.empty:
            print("No data to plot for the specified criteria.")
            return
        
        # Get all crossing columns (everything except timestamp)
        crossing_columns = [col for col in df.columns if col != 'timestamp']
        
        # Filter by specific crossing if specified
        if crossing_filter:
            crossing_columns = [col for col in crossing_columns if crossing_filter.lower() in col.lower()]
        
        if not crossing_columns:
            print("No matching crossings found.")
            return
        
        # Create plot
        plt.figure(figsize=(16, 10))
        
        # Get colormap for distinct colors
        from matplotlib import colormaps
        cmap = colormaps.get_cmap('tab10')
        colors = [cmap(i) for i in range(10)]
        
        for idx, crossing in enumerate(crossing_columns):
            # Filter out None/NaN values for plotting
            plot_data = df[['timestamp', crossing]].dropna()
            if not plot_data.empty:
                plt.plot(plot_data['timestamp'], 
                        plot_data[crossing], 
                        marker='o', 
                        label=crossing,
                        linewidth=2,
                        markersize=4,
                        color=colors[idx % 10])
        
        plt.xlabel('Time', fontsize=12)
        plt.ylabel('Wait Time (minutes)', fontsize=12)
        
        title = f'Border Crossing Wait Times (Trucks) - Last {hours} Hours'
        if crossing_filter:
            title += f' (Crossing: {crossing_filter})'
        
        plt.title(title, fontsize=14, fontweight='bold')
        plt.legend(bbox_to_anchor=(1.05, 1), loc='upper left', fontsize=9)
        plt.grid(True, alpha=0.3)
        plt.xticks(rotation=45)
        plt.tight_layout()
        
        # Save plot
        output_file = f'border_wait_times_plot_{datetime.now().strftime("%Y%m%d_%H%M")}.png'
        plt.savefig(output_file, dpi=150, bbox_inches='tight')
        print(f"✓ Plot saved to {output_file}")
        
        # Also show interactively if possible
        plt.show()
        
    except FileNotFoundError:
        print(f"Error: {csv_file} not found. Run fetch_polish.py first to collect data.")
    except Exception as e:
        print(f"Error creating plot: {e}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description='Plot border crossing wait times')
    parser.add_argument('--hours', type=int, default=24, 
                       help='Number of hours of data to plot (default: 24)')
    parser.add_argument('--crossing', type=str, default=None,
                       help='Filter for specific crossing name')
    parser.add_argument('--vehicle', type=str, default=None,
                       help='Filter for specific vehicle type (TRUCKS, BUSES, CARS)')
    
    args = parser.parse_args()
    
    plot_wait_times(hours=args.hours, crossing_filter=args.crossing, vehicle_type=args.vehicle)
