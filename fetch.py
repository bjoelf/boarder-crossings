import requests
from bs4 import BeautifulSoup
from datetime import datetime

# URL for the eCherha workload page (Trucks/Poland as example)
URL = "https://echerha.gov.ua/en/workload/1/1"

def fetch_wait_times():
    try:
        # Set a user-agent to avoid being blocked as a basic bot
        headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'}
        response = requests.get(URL, headers=headers)
        response.raise_for_status()
        
        soup = BeautifulSoup(response.text, 'html.parser')
        
        # Locate the specific border crossing entries
        # Note: The site structure uses specific divs for 'Estimated waiting time for entry'
        entries = soup.find_all('div', class_='workload-item') # Update selector based on live inspect
        
        with open("border_wait_times.txt", "a", encoding="utf-8") as f:
            timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
            
            for item in entries:
                # Extract crossing name and waiting time text
                name = item.find('span', class_='name').get_text(strip=True)
                wait_time = item.find('span', string="Estimated waiting time for entry").find_next_sibling().get_text(strip=True)
                
                log_entry = f"[{timestamp}] {name}: {wait_time}\n"
                print(log_entry.strip())
                f.write(log_entry)
                
    except Exception as e:
        print(f"Error fetching data: {e}")

if __name__ == "__main__":
    fetch_wait_times()