#!/usr/bin/env python3
"""
Fetch border crossing wait times from Polish border guard website
and log them to CSV for tracking and plotting.
"""

import requests
from bs4 import BeautifulSoup
from datetime import datetime
import csv
import os

# URL for Polish border crossings
URL = "https://granica.gov.pl/index_wait.php?p=u&v=en&k=w"
CSV_FILE = "border_crossings_data.csv"

def fetch_wait_times():
    try:
        # Use comprehensive headers to avoid being blocked
        headers = {
            'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
            'Accept-Language': 'en-US,en;q=0.5',
            'Connection': 'keep-alive',
        }
        response = requests.get(URL, headers=headers, timeout=30)
        response.raise_for_status()
        
        soup = BeautifulSoup(response.text, 'html.parser')
        timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        
        # Check if CSV file exists, if not create with headers
        file_exists = os.path.isfile(CSV_FILE)
        
        # Find the main table with border crossings - try different selectors
        main_table = soup.find('table', {'border': '1px'})
        if not main_table:
            # Try alternative selector
            main_table = soup.find('table', {'border': '1'})
        
        if not main_table:
            raise Exception("Could not find main table on page")
        
        # Extract border crossing names from <th> tags
        crossing_headers = main_table.find_all('th', {'scope': 'col'})
        crossing_names = [th.get_text(strip=True) for th in crossing_headers]
        
        if not crossing_names:
            raise Exception("Could not extract border crossing names")
        
        print(f"Found {len(crossing_names)} border crossings: {', '.join(crossing_names)}")
        
        # Prepare data dictionary for this timestamp
        from typing import Dict, Union
        data_dict: Dict[str, Union[str, int, None]] = {'timestamp': timestamp}
        
        # Find data rows - ONLY TRUCKS (first row)
        data_row_elements = main_table.find_all('tr')
        
        for row in data_row_elements:
            # Look for rows with TRUCKS only
            img = row.find('img', alt=True)
            if img:
                alt_text = img.get('alt', '')
                if isinstance(alt_text, str) and 'TRUCKS' in alt_text:
                    cells = row.find_all('td')
                    
                    # Skip first two cells (image and description)
                    wait_time_cells = cells[2:]
                    
                    # Match wait times with crossing names
                    for i, crossing_name in enumerate(crossing_names):
                        if i < len(wait_time_cells):
                            cell = wait_time_cells[i]
                            wait_time_text = cell.get_text(strip=True)
                            
                            # Skip cells with no data (gray background) - use None
                            if cell.get('bgcolor') == '#CCCCCC' or not wait_time_text:
                                data_dict[crossing_name] = None
                            else:
                                wait_minutes = parse_wait_time(wait_time_text)
                                data_dict[crossing_name] = wait_minutes
                                print(f"  {crossing_name}: {wait_minutes} min")
                    
                    # Break after processing trucks row - skip buses and cars
                    break
        
        # Write to CSV
        if len(data_dict) > 1:  # More than just timestamp
            with open(CSV_FILE, 'a', newline='', encoding='utf-8') as f:
                # Use crossing names as column headers
                fieldnames = ['timestamp'] + crossing_names
                writer = csv.DictWriter(f, fieldnames=fieldnames)
                
                if not file_exists:
                    writer.writeheader()
                
                writer.writerow(data_dict)
                print(f"✓ Logged 1 row with {len(crossing_names)} crossings to {CSV_FILE}")
        else:
            print(f"⚠ No data found. Page structure may have changed.")
            # Save raw HTML for debugging
            with open('debug_page.html', 'w', encoding='utf-8') as f:
                f.write(response.text)
            print("Saved page content to debug_page.html for inspection")
                
    except Exception as e:
        error_msg = f"[{datetime.now().strftime('%Y-%m-%d %H:%M:%S')}] Error: {e}\n"
        print(error_msg.strip())
        
        # Log errors to separate file
        with open("fetch_errors.log", "a", encoding="utf-8") as f:
            f.write(error_msg)
        
        # Also save HTML for debugging
        try:
            if 'response' in locals():
                with open('debug_page.html', 'w', encoding='utf-8') as f:
                    f.write(response.text)
        except:
            pass

def parse_wait_time(wait_time_str):
    """
    Parse wait time from various formats into minutes.
    Handles: "17:00", "2:30", "0:00", ">7,5T DMC17:00", "≤7,5T DMC*1:00"
    Format is [hours]:[minutes]
    Returns integer minutes or None if unable to parse.
    """
    try:
        import re
        wait_time_str = wait_time_str.strip()
        
        # Extract time pattern H:MM or HH:MM from anywhere in the string
        time_match = re.search(r'(\d+):(\d+)', wait_time_str)
        if time_match:
            hours = int(time_match.group(1))
            mins = int(time_match.group(2))
            return hours * 60 + mins
        
        # Handle standalone numbers (just assume minutes or hours)
        # Single digit or two digits likely means hours
        num_match = re.search(r'\b(\d+)\b', wait_time_str)
        if num_match:
            num = int(num_match.group(1))
            # If it's a small number, it might be hours
            if num < 24:
                return num * 60
            return num
        
        return None
    except:
        return None

if __name__ == "__main__":
    fetch_wait_times()
