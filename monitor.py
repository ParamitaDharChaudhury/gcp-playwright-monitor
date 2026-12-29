import json
import os
from datetime import datetime, timezone
from playwright.sync_api import sync_playwright

TARGET_URL = os.environ.get("TARGET_URL", "https://" + "books.toscrape.com")


def run_check():
    timestamp = datetime.now(timezone.utc).isoformat()
    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        page = browser.new_page()
        try:
            response = page.goto(TARGET_URL, timeout=30000, wait_until="domcontentloaded")
            status_code = response.status if response else 0
            
            # Extract the first product's title and price
            first_book = page.locator("article.product_pod").first
            book_title = first_book.locator("h3 a").get_attribute("title")
            book_price = first_book.locator("p.price_color").inner_text()

            log_entry = {
                "severity": "INFO",
                "timestamp": timestamp,
                "url": TARGET_URL,
                "status_code": status_code,
                "item": book_title,
                "price": book_price,
                "result": "SUCCESS"
            }
            print(json.dumps(log_entry))
        except Exception as e:
            error_entry = {
                "severity": "ERROR",
                "timestamp": timestamp,
                "url": TARGET_URL,
                "error": str(e),
                "result": "FAILED"
            }
            print(json.dumps(error_entry))
            raise
        finally:
            browser.close()

if __name__ == "__main__":
    run_check()
