FROM python:3.12-slim
WORKDIR /srv
COPY backend/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt && useradd -m nabta
COPY backend/*.py backend/*.json ./backend/
USER nabta
CMD ["uvicorn","backend.main:app","--host","0.0.0.0","--port","8137","--no-access-log"]
