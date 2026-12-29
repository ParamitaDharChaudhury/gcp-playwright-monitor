FROM mcr.microsoft.com/playwright/python:v1.58.0-noble

WORKDIR /app

COPY monitor.py .

CMD ["python", "monitor.py"]
